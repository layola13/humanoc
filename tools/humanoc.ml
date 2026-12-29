(* humanoc driver: OCaml 4.14.1 process/file glue (AGENTS.md helper
   language). Rattle std has no subprocess API, so this script spawns
   bob and hb_cli; every semantic decision (spec topics, project
   parsing, .pipe generation, Verify) stays in Rattle behind hb_cli's
   internal stdin protocol:

     doctor-check  stdin: bob version + "#hb-spec-all" + bob spec all
     spec-argv     stdout: bob argv, one element per line
     build-pipe    stdin: .humanoc project; stdout: manifest + .pipe
     verify-check  stdin: manifest + "#hb-bob-json" + bob eval --json

   No shell anywhere: children are fork+exec with an argv array.
   Unknown commands/flags, missing files and non-zero children fail
   loudly and propagate the exit code; nothing is faked.

   Usage:
     ocaml tools/humanoc.ml <doctor|spec|build|selftest|mcp>
       [--bob PATH] [--hb-cli PATH] [--project X.humanoc]
       [--out DIR] [spec-topic]
   Defaults: bob = $BOB, else ~/workspace/slabob/build-daxiong/bob if
   it exists, else "bob" on PATH. hb_cli = $HB_CLI, else
   <repo>/build/hb_cli (repo from this script's path, then cwd).
   build --out defaults to build/human. *)
#load "unix.cma";;

let usage =
  "usage: ocaml tools/humanoc.ml <doctor|spec|build|selftest|mcp> \
   [--bob PATH] [--hb-cli PATH] [--project X.humanoc] [--out DIR] \
   [spec-topic]"

let fail code fmt =
  Printf.ksprintf
    (fun msg -> prerr_endline ("humanoc: " ^ msg); exit code)
    fmt

(* ---------- small file helpers ---------- *)

let file_exists p = try Sys.file_exists p with _ -> false
let is_dir p = try Sys.is_directory p with _ -> false

let read_file p =
  let ic = open_in_bin p in
  let buf = Buffer.create 4096 in
  (try
     while true do Buffer.add_channel buf ic 4096 done
   with End_of_file -> ());
  close_in ic;
  Buffer.contents buf

let write_file p text =
  let oc = open_out_bin p in
  output_string oc text;
  close_out oc

let copy_file src dst =
  let ic = open_in_bin src in
  let oc = open_out_bin dst in
  let chunk = Bytes.create 8192 in
  let rec loop () =
    let n = input ic chunk 0 (Bytes.length chunk) in
    if n > 0 then begin output oc chunk 0 n; loop () end
  in
  loop ();
  close_in ic;
  close_out oc

let rec mkdir_p p =
  if p <> "" && p <> "." && not (is_dir p) then begin
    mkdir_p (Filename.dirname p);
    try Unix.mkdir p 0o755
    with Unix.Unix_error (Unix.EEXIST, _, _) -> ()
  end

(* Only ever called on <out>/.staging, which this driver owns. *)
let rec rm_rf p =
  if is_dir p then begin
    Array.iter (fun name -> rm_rf (Filename.concat p name)) (Sys.readdir p);
    Unix.rmdir p
  end else if file_exists p then
    Sys.remove p

let remove_if_exists p = if file_exists p then Sys.remove p

let move_file src dst =
  try Unix.rename src dst
  with Unix.Unix_error _ -> copy_file src dst; Sys.remove src

let split_lines text =
  let lines = String.split_on_char '\n' text in
  match List.rev lines with
  | "" :: rest -> List.rev rest
  | _ -> lines

let starts_with s prefix =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let ensure_newline s =
  if s = "" || s.[String.length s - 1] = '\n' then s else s ^ "\n"

(* ---------- process spawning (fork + exec, argv array) ---------- *)

(* Run argv, optionally in [cwd], feeding [stdin_text] (None = inherit
   stdin) and capturing stdout/stderr to temp files (no pipe deadlock
   on large spec output). Returns (exit_code, stdout, stderr);
   captured text is "" when inheriting. *)
let run ?cwd ?stdin_text ~capture argv =
  let prog = List.hd argv in
  let tmp_in = Filename.temp_file "humanoc" ".in" in
  let tmp_out = Filename.temp_file "humanoc" ".out" in
  let tmp_err = Filename.temp_file "humanoc" ".err" in
  (match stdin_text with
   | Some text -> write_file tmp_in text
   | None -> ());
  let fd_in =
    match stdin_text with
    | Some _ -> Unix.openfile tmp_in [ Unix.O_RDONLY ] 0
    | None -> Unix.stdin
  in
  let fd_out =
    if capture then Unix.openfile tmp_out [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600
    else Unix.stdout
  in
  let fd_err =
    if capture then Unix.openfile tmp_err [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600
    else Unix.stderr
  in
  flush stdout;
  flush stderr;
  let pid = Unix.fork () in
  if pid = 0 then begin
    (try
       (match cwd with Some dir -> Unix.chdir dir | None -> ());
       if fd_in <> Unix.stdin then Unix.dup2 fd_in Unix.stdin;
       if fd_out <> Unix.stdout then Unix.dup2 fd_out Unix.stdout;
       if fd_err <> Unix.stderr then Unix.dup2 fd_err Unix.stderr;
       let args = Array.of_list argv in
       if String.contains prog '/' then Unix.execv prog args
       else Unix.execvp prog args
     with Unix.Unix_error (err, _, _) ->
       prerr_endline
         ("humanoc: cannot exec " ^ prog ^ ": " ^ Unix.error_message err));
    Unix._exit 127
  end;
  let close fd =
    if fd <> Unix.stdin && fd <> Unix.stdout && fd <> Unix.stderr then
      Unix.close fd
  in
  close fd_in; close fd_out; close fd_err;
  let _, status = Unix.waitpid [] pid in
  let code =
    match status with
    | Unix.WEXITED n -> n
    | Unix.WSIGNALED s -> 128 + s
    | Unix.WSTOPPED s -> 128 + s
  in
  let out = if capture then read_file tmp_out else "" in
  let err = if capture then read_file tmp_err else "" in
  remove_if_exists tmp_in;
  remove_if_exists tmp_out;
  remove_if_exists tmp_err;
  (code, out, err)

let run_capture ?cwd ?stdin_text argv = run ?cwd ?stdin_text ~capture:true argv
let run_inherit argv = let code, _, _ = run ~capture:false argv in code

(* Captured child failed: show everything it said, propagate code. *)
let die_child what code out err =
  if out <> "" then prerr_string (ensure_newline out);
  if err <> "" then prerr_string (ensure_newline err);
  fail (if code = 0 then 1 else code) "%s failed (exit %d)" what code

(* ---------- locating bob and hb_cli ---------- *)

let getenv_nonempty k =
  try let v = Sys.getenv k in if v = "" then None else Some v
  with Not_found -> None

let resolve_bob flag =
  match flag with
  | Some p -> p
  | None ->
      (match getenv_nonempty "BOB" with
       | Some p -> p
       | None ->
           let home = try Sys.getenv "HOME" with Not_found -> "" in
           let slabob = home ^ "/workspace/slabob/build-daxiong/bob" in
           if home <> "" && file_exists slabob then slabob else "bob")

let resolve_hb_cli flag =
  match flag with
  | Some p -> p
  | None ->
      (match getenv_nonempty "HB_CLI" with
       | Some p -> p
       | None ->
           let script_dir =
             let a0 = Sys.argv.(0) in
             let dir = Filename.dirname a0 in
             if Filename.is_relative dir then
               Filename.concat (Sys.getcwd ()) dir
             else dir
           in
           let from_script =
             Filename.concat (Filename.dirname script_dir) "build/hb_cli"
           in
           let from_cwd = Filename.concat (Sys.getcwd ()) "build/hb_cli" in
           if file_exists from_script then from_script
           else if file_exists from_cwd then from_cwd
           else from_script)

let require_program what path hint =
  if String.contains path '/' && not (file_exists path) then
    fail 1 "%s not found: %s (%s)" what path hint

(* ---------- commands ---------- *)

let cmd_doctor bob hb_cli =
  require_program "bob" bob "pass --bob PATH or set $BOB";
  require_program "hb_cli" hb_cli "build it: ocaml tools/build.ml";
  let code, version, err = run_capture [ bob; "version" ] in
  if code <> 0 then die_child "bob version" code version err;
  let code, spec, err = run_capture [ bob; "spec"; "all" ] in
  if code <> 0 then die_child "bob spec all" code spec err;
  let stdin_text =
    ensure_newline version ^ "#hb-spec-all\n" ^ ensure_newline spec
  in
  let code, out, err =
    run_capture ~stdin_text [ hb_cli; "doctor-check" ]
  in
  if code <> 0 then die_child "hb_cli doctor-check" code out err;
  print_string (ensure_newline out);
  flush stdout

let cmd_spec bob hb_cli topic =
  require_program "bob" bob "pass --bob PATH or set $BOB";
  require_program "hb_cli" hb_cli "build it: ocaml tools/build.ml";
  let ask = [ hb_cli; "spec-argv"; "--bob"; bob ]
            @ (match topic with Some t -> [ t ] | None -> [])
  in
  let code, out, err = run_capture ask in
  if code <> 0 then die_child "hb_cli spec-argv" code out err;
  let argv = List.filter (fun l -> l <> "") (split_lines out) in
  (match argv with
   | [] -> fail 1 "hb_cli spec-argv printed no argv"
   | first :: _ ->
       if first <> bob then
         fail 1 "hb_cli spec-argv argv[0]=%s, expected bob=%s" first bob);
  exit (run_inherit argv)

(* Manifest lines from build-pipe output: "#hb-part <name> <file>".
   The project parser already rejected spaces in names/files. *)
let parse_manifest pipe_text =
  let parts =
    List.fold_left
      (fun acc line ->
         if starts_with line "#hb-part " then begin
           let rest = String.sub line 9 (String.length line - 9) in
           match String.split_on_char ' ' rest with
           | [ name; file ] when name <> "" && file <> "" ->
               (name, file) :: acc
           | _ -> fail 1 "bad manifest line from hb_cli build-pipe: %s" line
         end else acc)
      [] (split_lines pipe_text)
  in
  let parts = List.rev parts in
  if parts = [] then fail 1 "hb_cli build-pipe printed no #hb-part manifest";
  let rec dup = function
    | [] -> ()
    | (name, _) :: rest ->
        if List.exists (fun (n, _) -> n = name) rest then
          fail 1 "duplicate part in manifest: %s" name;
        dup rest
  in
  dup parts;
  parts

let cmd_build bob hb_cli project out_dir =
  require_program "bob" bob "pass --bob PATH or set $BOB";
  require_program "hb_cli" hb_cli "build it: ocaml tools/build.ml";
  if not (file_exists project) then
    fail 1 "project file not found: %s" project;
  if not (Filename.check_suffix project ".humanoc") then
    fail 1 "--project must name a .humanoc file: %s" project;
  let project_text = read_file project in
  let project_dir = Filename.dirname project in
  (* A failed build must not leave yesterday's finals looking fresh. *)
  mkdir_p out_dir;
  remove_if_exists (Filename.concat out_dir "human.glb");
  remove_if_exists (Filename.concat out_dir "mount.pipe");
  let code, pipe_text, err =
    run_capture ~stdin_text:project_text [ hb_cli; "build-pipe" ]
  in
  if code <> 0 then die_child "hb_cli build-pipe" code pipe_text err;
  let parts = parse_manifest pipe_text in
  let staging = Filename.concat out_dir ".staging" in
  rm_rf staging;
  mkdir_p staging;
  write_file (Filename.concat staging "mount.pipe") pipe_text;
  List.iter
    (fun (name, file) ->
       let src = Filename.concat project_dir file in
       if not (file_exists src) then
         fail 1 "part %s: source file not found: %s" name src;
       let dst = Filename.concat staging file in
       mkdir_p (Filename.dirname dst);
       copy_file src dst)
    parts;
  let code, bob_json, err =
    run_capture ~cwd:staging
      [ bob; "eval"; "--json"; "--strict"; "--scene";
        "--out"; "human.glb"; "mount.pipe" ]
  in
  if code <> 0 then die_child "bob eval" code bob_json err;
  let manifest =
    String.concat ""
      (List.map (fun (name, file) -> "#hb-part " ^ name ^ " " ^ file ^ "\n")
         parts)
  in
  let code, out, err =
    run_capture
      ~stdin_text:(manifest ^ "#hb-bob-json\n" ^ ensure_newline bob_json)
      [ hb_cli; "verify-check" ]
  in
  if code <> 0 then begin
    prerr_string (ensure_newline bob_json);
    die_child "hb_cli verify-check" code out err
  end;
  let staged_glb = Filename.concat staging "human.glb" in
  if not (file_exists staged_glb) then
    fail 1 "bob eval reported ok but wrote no human.glb in staging";
  if (Unix.stat staged_glb).Unix.st_size = 0 then
    fail 1 "bob eval wrote an empty human.glb";
  move_file staged_glb (Filename.concat out_dir "human.glb");
  move_file (Filename.concat staging "mount.pipe")
    (Filename.concat out_dir "mount.pipe");
  print_string (ensure_newline bob_json);
  print_string (ensure_newline out);
  Printf.printf "build ok: %s\n"
    (Filename.concat out_dir "human.glb");
  flush stdout

(* ---------- argument parsing ---------- *)

let () =
  let args = List.tl (Array.to_list Sys.argv) in
  let command, rest =
    match args with
    | [] -> fail 2 "%s" usage
    | c :: rest -> (c, rest)
  in
  if not (List.mem command [ "doctor"; "spec"; "build"; "selftest"; "mcp" ])
  then fail 2 "unknown command: %s\n%s" command usage;
  let bob_flag = ref None in
  let hb_flag = ref None in
  let project = ref None in
  let out_dir = ref None in
  let topic = ref None in
  let set_once what slot value =
    match !slot with
    | Some _ -> fail 2 "duplicate flag: %s" what
    | None -> slot := Some value
  in
  let rec parse = function
    | [] -> ()
    | "--bob" :: v :: rest -> set_once "--bob" bob_flag v; parse rest
    | "--hb-cli" :: v :: rest -> set_once "--hb-cli" hb_flag v; parse rest
    | "--project" :: v :: rest -> set_once "--project" project v; parse rest
    | "--out" :: v :: rest -> set_once "--out" out_dir v; parse rest
    | [ ("--bob" | "--hb-cli" | "--project" | "--out") as f ] ->
        fail 2 "flag needs a value: %s" f
    | arg :: rest ->
        if starts_with arg "-" then fail 2 "unknown flag: %s" arg;
        (match !topic with
         | Some _ -> fail 2 "unexpected extra argument: %s" arg
         | None -> topic := Some arg);
        parse rest
  in
  parse rest;
  (* bob eval runs with cwd=staging, so relative program paths must
     be absolutised against the driver's cwd first. *)
  let absolutize p =
    if String.contains p '/' && Filename.is_relative p then
      Filename.concat (Sys.getcwd ()) p
    else p
  in
  let bob = absolutize (resolve_bob !bob_flag) in
  let hb_cli = absolutize (resolve_hb_cli !hb_flag) in
  (match command, !topic with
   | "spec", _ -> ()
   | _, Some t -> fail 2 "spec topic only applies to spec: %s" t
   | _, None -> ());
  (match command, !project, !out_dir with
   | "build", _, _ -> ()
   | _, Some _, _ -> fail 2 "--project only applies to build"
   | _, _, Some _ -> fail 2 "--out only applies to build"
   | _ -> ());
  match command with
  | "doctor" -> cmd_doctor bob hb_cli
  | "spec" -> cmd_spec bob hb_cli !topic
  | "build" ->
      let project =
        match !project with
        | Some p -> p
        | None -> fail 2 "build needs --project FILE.humanoc"
      in
      let out = match !out_dir with Some d -> d | None -> "build/human" in
      cmd_build bob hb_cli project out
  | "selftest" ->
      require_program "hb_cli" hb_cli "build it: ocaml tools/build.ml";
      exit (run_inherit [ hb_cli; "selftest" ])
  | "mcp" ->
      require_program "hb_cli" hb_cli "build it: ocaml tools/build.ml";
      exit (run_inherit [ hb_cli; "mcp" ])
  | _ -> fail 2 "%s" usage
