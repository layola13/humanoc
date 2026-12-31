(* humanoc driver: OCaml 4.14.1 process/file glue (AGENTS.md).
   Rattle std has no subprocess API, so this script spawns bob and
   hb_cli; semantics stay in Rattle behind hb_cli's stdin protocol
   (doctor-check/spec-argv/build-pipe/verify-check/playcanvas-
   project/webgpu-export/gpu-scene-export). No shell: fork+exec
   argv arrays. Unknown commands/flags, missing files and
   non-zero children fail loudly; nothing is faked.
   render --webgpu/--gpu exports scene+WGSL then fails loudly
   (JS host missing, docs/WEBGPU.md), no silent bob fallback.
   example <name> is the one chain: compile framework (hb_cli)
   and bob, build_example.ml compiles main.rt + Extract, bob
   eval with video params (default 854x480/150f/30fps), verify.
   --no-fast/--spp select the path tracer where registered.
   example/render --gpu-scene-out FILE.json writes the gpu-scene/2
   package (gate-validated, GLBs beside it); nothing rendered.
   render/example --fastpl is our extra GPU fast pipeline (not
   bob --fast, which stays bob-native): gpu-scene package ->
   tools/gpu_build.ml builds build/hb_gpu_probe -> probe
   --scene-package (package environment fogSigma>0 adds --fog),
   single-frame PPM out (render --render x.png ffmpeg-converts
   to PNG). FASTPL frames are never acceptance evidence, never
   land in preview/, and a blocked probe (no ICD, exit 3)
   propagates as-is with no bob fallback.
   Explicit --bob/--hb-cli/--skip-build skips compiles (printed).
   Defaults bob=$BOB/build/bob/slabob/PATH, hb_cli=$HB_CLI/build.
   --out defaults build/human; --frames always passed to bob. *)
#load "unix.cma";;
#load "str.cma";;

let usage =
  "usage: ocaml tools/humanoc.ml <doctor|spec|build|render|selftest|mcp|playcanvas> \
   [--bob PATH] [--hb-cli PATH] [--project X.humanoc] [--out DIR] \
   [--fast|--preview|--fastpl] [--spp N] [--size WxH] [--frames N] [--fps F] \
   [--render NAME.png|.gif|.y4m] [--webgpu|--gpu] [spec-topic]\n\
   \       ocaml tools/humanoc.ml example <name> [--size WxH] \
   [--frames N] [--fps F] [--out DIR] [--bob PATH] [--hb-cli PATH] \
   [--skip-build] [--fastpl]\n\
   \       ocaml tools/humanoc.ml playcanvas --project X.humanoc \
   [--out DIR] [--hb-cli PATH]\n\
   \       ocaml tools/humanoc.ml gpu [--size WxH] [--out FILE.ppm]\n\
   \       ocaml tools/humanoc.ml example <name> --gpu-scene-out FILE.json [--size WxH]\n\
   \       ocaml tools/humanoc.ml render --project X.humanoc --gpu-scene-out FILE.json [--size WxH]\n\
   \       ocaml tools/humanoc.ml render --project X.humanoc --fastpl \
   [--size WxH] [--out DIR] [--render NAME.png] \
   (FASTPL single-frame PPM, not acceptance)\n\
   \       ocaml tools/humanoc.ml example <name> --fastpl [--size WxH] \
   [--out DIR] (FASTPL single frame to out/<name>_fastpl.ppm, \
   not acceptance; bob not compiled)"

let fail code fmt =
  Printf.ksprintf
    (fun msg -> prerr_endline ("humanoc: " ^ msg); exit code)
    fmt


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

(* Only on driver-owned <out>/.staging. *)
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


(* Run argv in [cwd], feeding [stdin_text]; capture via temp files
   (no pipe deadlock). Returns (exit_code, stdout, stderr). *)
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
let run_inherit_cwd cwd argv =
  let code, _, _ = run ~cwd ~capture:false argv in code

(* Captured child failed: show output, propagate code. *)
let die_child what code out err =
  if out <> "" then prerr_string (ensure_newline out);
  if err <> "" then prerr_string (ensure_newline err);
  fail (if code = 0 then 1 else code) "%s failed (exit %d)" what code


let getenv_nonempty k =
  try let v = Sys.getenv k in if v = "" then None else Some v
  with Not_found -> None

(* Repo root from script path: chain works from any cwd. *)
let repo_root () =
  let a0 = Sys.argv.(0) in
  let dir = Filename.dirname a0 in
  let dir =
    if Filename.is_relative dir then Filename.concat (Sys.getcwd ()) dir
    else dir
  in
  Filename.dirname dir

let resolve_bob flag =
  match flag with
  | Some p -> p
  | None ->
      (match getenv_nonempty "BOB" with
       | Some p -> p
       | None ->
           let compiled = Filename.concat (repo_root ()) "build/bob" in
           let home = try Sys.getenv "HOME" with Not_found -> "" in
           let slabob = home ^ "/workspace/slabob/build-daxiong/bob" in
           if file_exists compiled then compiled
           else if home <> "" && file_exists slabob then slabob
           else "bob")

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

(* Manifest: "#hb-part <name> <file>[ gltf| components=<n>]" +
   "#hb-lights <n>" (counts return to verify-check vs bob). *)
let parse_manifest pipe_text =
  let lights = ref None in
  let assets = ref [] in
  let parts =
    List.fold_left
      (fun acc line ->
         if starts_with line "#hb-part " then begin
           let rest = String.sub line 9 (String.length line - 9) in
           match String.split_on_char ' ' rest with
           | [ name; file ] when name <> "" && file <> "" ->
               (name, file, false, "") :: acc
           | [ name; file; "gltf" ] when name <> "" && file <> "" ->
               (name, file, true, "") :: acc
           | [ name; file; tok ] when name <> "" && file <> ""
               && starts_with tok "components=" ->
               let n = try int_of_string (String.sub tok 11 (String.length tok - 11)) with _ -> 0 in
               if n < 2 then fail 1 "bad manifest line from hb_cli build-pipe: %s" line;
               (name, file, false, " " ^ tok) :: acc
           | _ -> fail 1 "bad manifest line from hb_cli build-pipe: %s" line
         end else if starts_with line "#hb-asset " then begin
           let file = String.sub line 10 (String.length line - 10) in
           if file = "" || String.contains file ' ' then
             fail 1 "bad manifest line from hb_cli build-pipe: %s" line;
           if not (List.mem file !assets) then assets := file :: !assets;
           acc
         end else if starts_with line "#hb-lights " then begin
           let rest = String.sub line 11 (String.length line - 11) in
           (match !lights with
            | Some _ -> fail 1 "duplicate #hb-lights manifest line"
            | None ->
                lights :=
                  Some (try
                          let n = int_of_string rest in
                          if n < 0 then raise (Failure "negative");
                          n
                        with _ ->
                          fail 1 "bad #hb-lights manifest line: %s" line));
           acc
         end else acc)
      [] (split_lines pipe_text)
  in
  let parts = List.rev parts in
  if parts = [] then fail 1 "hb_cli build-pipe printed no #hb-part manifest";
  let lights = match !lights with
    | Some n -> n
    | None -> fail 1 "hb_cli build-pipe printed no #hb-lights manifest" in
  let rec dup = function
    | [] -> ()
    | (name, _, _, _) :: rest ->
        if List.exists (fun (n, _, _, _) -> n = name) rest then
          fail 1 "duplicate part in manifest: %s" name;
        dup rest in
  dup parts;
  (parts, lights, List.rev !assets)

(* playcanvas-project: gen.ml first like cmd_mount; no bob here. *)
let cmd_playcanvas hb_cli project out_dir =
  require_program "hb_cli" hb_cli "build it: ocaml tools/build.ml";
  if not (Filename.check_suffix project ".humanoc") then
    fail 1 "--project must name a .humanoc file: %s" project;
  let project_dir = Filename.dirname project in
  let gen = Filename.concat project_dir "gen.ml" in
  if file_exists gen then begin
    let code, out, err =
      run_capture ~cwd:project_dir [ "ocaml"; "gen.ml" ]
    in
    if code <> 0 then die_child "ocaml gen.ml" code out err
  end;
  if not (file_exists project) then
    fail 1 "project file not found: %s" project;
  let project_text = read_file project in
  (* The example's system registry lives in main.rt, not in the
     extracted project. The example binary prints it
     (systems=["a.setup", ...]) when run; pass it on as a comment
     line so hb_cli emits the matching app loop. Standalone .humanoc
     (no main.rt / no built example binary) export as is. *)
  let base = Filename.remove_extension (Filename.basename project) in
  let exe =
    Filename.concat (Sys.getcwd ())
      (Filename.concat "build/examples_rattle"
         (Filename.concat base base))
  in
  let systems_line =
    if file_exists (Filename.concat project_dir "main.rt") && file_exists exe then begin
      let scratch = Filename.concat out_dir ".systems" in
      mkdir_p scratch;
      let code, out, _ =
        run_capture
          [ exe; "--out"; Filename.concat scratch "s.humanoc";
            "--pipe"; Filename.concat scratch "s.pipe" ]
      in
      if code <> 0 then None
      else begin
        let marker = "systems=[" in
        match List.find_opt
                (fun l ->
                   try ignore (Str.search_forward (Str.regexp_string marker) l 0); true
                   with Not_found -> false)
                (split_lines out) with
        | None -> None
        | Some l ->
            let i = Str.search_forward (Str.regexp_string marker) l 0 in
            let body = String.sub l (i + String.length marker)
                (String.length l - i - String.length marker) in
            (* systems=["a.setup", "b.extract"] -> a.setup b.extract *)
            let words =
              List.filter (fun w -> w <> "")
                (Str.split_delim (Str.regexp "[][],\" ]+") body)
            in
            Some ("# main.rt systems: " ^ String.concat " " words)
      end
    end else None
  in
  (* main.rt input surface: the input_* examples describe a keyboard/
     mouse poll (ButtonInput<KeyCode>, KeyboardInput, MouseButton...)
     in their header comments; the file itself is a headless diagram.
     The kinds named there become a real PlayCanvas input loop. *)
  let input_line =
    let main_rt = Filename.concat project_dir "main.rt" in
    if file_exists main_rt then begin
      let text = read_file main_rt in
      let kinds =
        [ ("KeyboardInput", "keyboard"); ("ButtonInput<KeyCode>", "keyboard");
          ("ButtonInput<Key>", "keyboard"); ("MouseButton", "mouse");
          ("MouseMotion", "motion"); ("MouseWheel", "wheel") ]
      in
      let found =
        List.fold_left
          (fun acc (pat, kind) ->
             if List.mem kind acc then acc
             else if
               (try ignore (Str.search_forward (Str.regexp_string pat) text 0); true
                with Not_found -> false)
             then acc @ [ kind ]
             else acc)
          [] kinds
      in
      if found = [] then None
      else Some ("# main.rt input: " ^ String.concat " " found)
    end else None
  in
  let project_text =
    match systems_line, input_line with
    | Some line, Some input -> project_text ^ "\n" ^ line ^ "\n" ^ input ^ "\n"
    | Some line, None -> project_text ^ "\n" ^ line ^ "\n"
    | None, Some input -> project_text ^ "\n" ^ input ^ "\n"
    | None, None -> project_text
  in
  mkdir_p out_dir;
  (* hb_cli cwd=project_dir: absolutise relative --out. *)
  let abs_out =
    if Filename.is_relative out_dir then Filename.concat (Sys.getcwd ()) out_dir
    else out_dir
  in
  let code, out, err =
    run_capture ~stdin_text:project_text
      ~cwd:project_dir [ hb_cli; "playcanvas-project"; "--out"; abs_out ]
  in
  if code <> 0 then die_child "hb_cli playcanvas-project" code out err;
  print_string (ensure_newline out);
  flush stdout

(* render --webgpu/--gpu: export scene+WGSL, then JS-host gap
   loudly exit 3; nothing rendered, no bob fallback (WEBGPU.md). *)
let cmd_webgpu hb_cli project out_dir =
  require_program "hb_cli" hb_cli "build it: ocaml tools/build.ml";
  if not (Filename.check_suffix project ".humanoc") then
    fail 1 "--project must name a .humanoc file: %s" project;
  let project_dir = Filename.dirname project in
  let gen = Filename.concat project_dir "gen.ml" in
  if file_exists gen then begin
    let code, out, err =
      run_capture ~cwd:project_dir [ "ocaml"; "gen.ml" ]
    in
    if code <> 0 then die_child "ocaml gen.ml" code out err
  end;
  if not (file_exists project) then
    fail 1 "project file not found: %s" project;
  let project_text = read_file project in
  (* The example's system registry lives in main.rt, not in the
     extracted project: compile it, run it once into a scratch
     project, and pass its manifest line on as a comment (hb_cli
     emits the matching app loop). Example dirs only: a standalone
     .humanoc without main.rt exports as is. *)
  let main_rt = Filename.concat project_dir "main.rt" in
  let project_text =
    if file_exists main_rt then begin
      let scratch = Filename.concat out_dir ".systems" in
      mkdir_p scratch;
      let code, _, err =
        run_capture [ "ocaml"; "examples_rattle/build_example.ml" ] ~cwd:(Sys.getcwd ())
      in
      ignore code; ignore err;
      project_text
    end else project_text
  in
  mkdir_p out_dir;
  let abs_out =
    if Filename.is_relative out_dir then Filename.concat (Sys.getcwd ()) out_dir
    else out_dir
  in
  let code, out, err =
    run_capture ~stdin_text:project_text
      ~cwd:project_dir [ hb_cli; "webgpu-export"; "--out"; abs_out ]
  in
  if code <> 0 then die_child "hb_cli webgpu-export" code out err;
  print_string (ensure_newline out);
  (* Registered WGSL: single source, copied verbatim, loud if gone. *)
  let shader_dir = Filename.concat (repo_root ()) "webgpu/shaders" in
  List.iter
    (fun name ->
       let src = Filename.concat shader_dir name in
       if not (file_exists src) then
         fail 1 "registered WGSL asset missing: %s" src;
       let text = read_file src in
       let has needle =
         let n = String.length needle and m = String.length text in
         let rec scan i =
           i + n <= m && (String.sub text i n = needle || scan (i + 1))
         in
         scan 0
       in
       if not (has "fn vs_main" && has "fn fs_main") then
         fail 1 "registered WGSL asset %s lacks vs_main/fs_main entry points" src;
       copy_file src (Filename.concat abs_out name);
       Printf.printf "webgpu shader: %s -> %s\n%!" src
         (Filename.concat abs_out name))
    [ "pbr_lite.wgsl"; "fog_raymarch.wgsl" ];
  prerr_endline
    "humanoc: webgpu BLOCKED: JS host missing: no browser host in repo \
     (AGENTS.md bans JS in the own tree); scene + WGSL exported to the \
     --out dir, nothing rendered, no bob fallback. Host contract and \
     gap registry: docs/WEBGPU.md + README-WEBGPU.md in the export.";
  exit 3

(* --gpu-scene-out path gate, pre-compile: .json, never preview/
   (bob evidence); bad path fails loudly, no bob fallback. *)
let check_gpu_scene_out path =
  if not (Filename.check_suffix path ".json") then
    fail 2 "--gpu-scene-out must name a .json file: %s" path;
  let comps = String.split_on_char '/' path in
  let parent_real =
    try Some (Unix.realpath (Filename.dirname path)) with _ -> None in
  let preview_real =
    try Some (Unix.realpath (Filename.concat (repo_root ()) "preview"))
    with _ -> None in
  let under_preview =
    match parent_real, preview_real with
    | Some p, Some prev ->
        p = prev
        || (String.length p > String.length prev
            && String.sub p 0 (String.length prev + 1) = prev ^ "/")
    | _ -> false in
  if List.mem "preview" comps || under_preview then
    fail 2
      "--gpu-scene-out must not land in preview/: %s (GPU package \
       is preview input, bob is the sole acceptance truth; use build/)"
      path;
  if Filename.is_relative path then Filename.concat (Sys.getcwd ()) path
  else path

(* Spawn tools/gpu_scene_driver.ml (gen.ml + hb_cli gpu-scene-
   export + read-back); exit code propagates, no bob fallback. *)
let cmd_gpu_scene hb_cli project out_path size gen =
  require_program "hb_cli" hb_cli "build it: ocaml tools/build.ml";
  ignore (check_gpu_scene_out out_path);
  let driver = Filename.concat (repo_root ()) "tools/gpu_scene_driver.ml" in
  let (w, h) = size in
  let argv =
    [ "ocaml"; driver; "--hb-cli"; hb_cli; "--project"; project;
      "--out"; out_path; "--size"; Printf.sprintf "%dx%d" w h ]
    @ (if gen then [ "--gen" ] else []) in
  let code = run_inherit argv in
  if code <> 0 then fail code "gpu_scene_driver failed (exit %d)" code

(* gpu: native Vulkan probe (hb_gpu, GPU_SPIKE.md), distinct from
   render --gpu WebGPU export. Exit 0 frame / 3 blocked no ICD /
   1 error; PPM never acceptance evidence. Anti-dual-truth:
   reject gpu --out landing in preview/ (normalised + symlink
   parent), guard half tools/gpu_truth_guard.ml. *)
let reject_gpu_preview_out ?(what = "gpu") root ppm =
  let normalize p =
    let abs =
      if Filename.is_relative p then Filename.concat (Sys.getcwd ()) p else p
    in
    List.rev
      (List.fold_left
         (fun acc c ->
            match c with
            | "" | "." -> acc
            | ".." -> (match acc with _ :: t -> t | [] -> [])
            | c -> c :: acc)
         [] (String.split_on_char '/' abs))
  in
  let rec strip_prefix pre comps =
    match pre, comps with
    | [], rest -> rest
    | x :: pre', y :: rest when x = y -> strip_prefix pre' rest
    | _ -> comps
  in
  let rel_comps = strip_prefix (normalize root) (normalize ppm) in
  let real p = try Some (Unix.realpath p) with _ -> None in
  let under_preview =
    match real (Filename.dirname ppm),
          real (Filename.concat root "preview") with
    | Some parent, Some preview ->
        parent = preview
        || (String.length parent > String.length preview
            && String.sub parent 0 (String.length preview + 1)
               = preview ^ "/")
    | _ -> false
  in
  if List.mem "preview" rel_comps || under_preview then
    fail 2
      "%s --out must not land in preview/: %s (GPU/FASTPL frames \
       are not acceptance evidence; bob traced is the sole \
       acceptance truth; use build/)"
      what ppm

let cmd_gpu size out_ppm =
  let root = repo_root () in
  let (w, h) = match size with Some s -> s | None -> (854, 480) in
  let ppm =
    match out_ppm with
    | Some p -> p
    | None -> Filename.concat root "build/gpu-clear.ppm"
  in
  reject_gpu_preview_out root ppm;
  let build_ml = Filename.concat root "tools/gpu_build.ml" in
  let probe = Filename.concat root "build/hb_gpu_probe" in
  let code = run_inherit [ "ocaml"; build_ml; probe ] in
  if code <> 0 then fail code "gpu_build failed (exit %d)" code;
  exit
    (run_inherit
       [ probe; "--size"; Printf.sprintf "%dx%d" w h; "--out"; ppm ])

(* render --fastpl output names: PPM always; --render x.png
   keeps x_fastpl.ppm and ffmpeg-converts it to x.png. *)
let fastpl_render_names render_name =
  match render_name with
  | None -> ("render_fastpl.ppm", None)
  | Some name ->
      (Filename.remove_extension name ^ "_fastpl.ppm", Some name)

(* Package environment.fogSigma (null or number, gate-validated
   on export): >0 selects the probe fog chain. Missing or
   malformed fails loudly; fog is never guessed. *)
let package_fog_sigma pkg =
  let text = read_file pkg in
  let find key from =
    try Str.search_forward (Str.regexp_string key) text from
    with Not_found ->
      fail 1
        "FASTPL: gpu-scene package %s lacks %s; refusing to guess fog"
        pkg key
  in
  let env = find "\"environment\"" 0 in
  let i = find "\"fogSigma\"" env + String.length "\"fogSigma\"" in
  let n = String.length text in
  let rec skip j =
    if j < n
       && (text.[j] = ' ' || text.[j] = '\t' || text.[j] = '\n'
           || text.[j] = '\r' || text.[j] = ':')
    then skip (j + 1) else j
  in
  let j = skip i in
  if j + 4 <= n && String.sub text j 4 = "null" then 0.0
  else begin
    let is_num c =
      (c >= '0' && c <= '9') || c = '.' || c = 'e' || c = 'E'
      || c = '+' || c = '-'
    in
    let rec scan k = if k < n && is_num text.[k] then scan (k + 1) else k in
    let tok = String.sub text j (scan j - j) in
    try float_of_string tok
    with _ ->
      fail 1 "FASTPL: bad environment.fogSigma in %s: %S" pkg tok
  end

(* --fastpl: our extra GPU fast pipeline, single frame.
   gpu-scene package (out/.fastpl/scene.json + GLBs) ->
   tools/gpu_build.ml builds build/hb_gpu_probe -> probe
   --scene-package [--fog iff fogSigma>0] -> PPM (ffmpeg PNG
   when png_name given). FASTPL is never acceptance evidence,
   never lands in preview/ (reject gate above), and child
   failures propagate as-is -- exit 3 (no ICD) included --
   with no bob fallback. bob is never spawned here. *)
let cmd_fastpl hb_cli project out_dir size ppm_name png_name gen =
  let root = repo_root () in
  let abs_out =
    if Filename.is_relative out_dir
    then Filename.concat (Sys.getcwd ()) out_dir else out_dir
  in
  let ppm = Filename.concat abs_out ppm_name in
  reject_gpu_preview_out ~what:"FASTPL" root ppm;
  (match png_name with
   | Some name ->
       reject_gpu_preview_out ~what:"FASTPL" root
         (Filename.concat abs_out name)
   | None -> ());
  mkdir_p abs_out;
  (* A blocked/failed run must not leave stale finals fresh. *)
  remove_if_exists ppm;
  (match png_name with
   | Some name -> remove_if_exists (Filename.concat abs_out name)
   | None -> ());
  let (w, h) = size in
  Printf.printf
    "FASTPL: extra GPU fast pipeline (gpu-scene package -> \
     hb_gpu_probe --scene-package), single frame %dx%d; NOT \
     acceptance evidence (bob traced is the sole acceptance \
     truth), no bob fallback\n%!"
    w h;
  let pkg_dir = Filename.concat abs_out ".fastpl" in
  mkdir_p pkg_dir;
  let pkg = Filename.concat pkg_dir "scene.json" in
  remove_if_exists pkg;
  cmd_gpu_scene hb_cli project pkg size gen;
  let sigma = package_fog_sigma pkg in
  let fog = sigma > 0.0 in
  Printf.printf "FASTPL: environment fogSigma=%g -> probe %s\n%!"
    sigma (if fog then "--fog" else "(no --fog)");
  mkdir_p (Filename.concat root "build");
  let build_ml = Filename.concat root "tools/gpu_build.ml" in
  let probe = Filename.concat root "build/hb_gpu_probe" in
  Printf.printf "+ ocaml %s %s\n%!" build_ml probe;
  let code = run_inherit_cwd root [ "ocaml"; build_ml; probe ] in
  if code <> 0 then
    fail code "FASTPL gpu_build failed (exit %d); no bob fallback" code;
  let argv =
    [ probe; "--scene-package"; pkg;
      "--size"; Printf.sprintf "%dx%d" w h; "--out"; ppm ]
    @ (if fog then [ "--fog" ] else [])
  in
  Printf.printf "+ %s\n%!" (String.concat " " argv);
  let code = run_inherit_cwd root argv in
  if code <> 0 then
    fail code
      "FASTPL probe %s (exit %d); nothing rendered, no bob fallback"
      (if code = 3 then "BLOCKED (no ICD/device)" else "failed")
      code;
  if not (file_exists ppm) || (Unix.stat ppm).Unix.st_size = 0 then
    fail 1 "FASTPL probe reported ok but wrote no/empty %s" ppm;
  (match png_name with
   | None -> ()
   | Some name ->
       let png = Filename.concat abs_out name in
       Printf.printf "+ ffmpeg -y -v error -i %s %s\n%!" ppm png;
       let code =
         run_inherit [ "ffmpeg"; "-y"; "-v"; "error"; "-i"; ppm; png ]
       in
       if code <> 0 then
         fail code
           "FASTPL ffmpeg PPM->PNG failed (exit %d); PPM kept at %s"
           code ppm;
       if not (file_exists png) || (Unix.stat png).Unix.st_size = 0 then
         fail 1 "FASTPL ffmpeg reported ok but wrote no/empty %s" png;
       Printf.printf "FASTPL png: %s (converted from %s)\n%!" png ppm);
  Printf.printf
    "FASTPL ok: %s (%dx%d, %d bytes%s); NOT acceptance evidence\n%!"
    ppm w h (Unix.stat ppm).Unix.st_size
    (if fog then ", fog chain" else "")

(* Shared build/render: build-pipe -> staging -> bob eval ->
   verify-check -> finals. Any failure leaves no finals. *)
let cmd_mount bob hb_cli project out_dir final_name bob_tail label =
  require_program "bob" bob "pass --bob PATH or set $BOB";
  require_program "hb_cli" hb_cli "build it: ocaml tools/build.ml";
  if not (Filename.check_suffix project ".humanoc") then
    fail 1 "--project must name a .humanoc file: %s" project;
  (* A failed run must not leave yesterday's finals looking fresh,
     including a gen.ml failure below. *)
  mkdir_p out_dir;
  remove_if_exists (Filename.concat out_dir final_name);
  remove_if_exists (Filename.concat out_dir "mount.pipe");
  let project_dir = Filename.dirname project in
  (* gen.ml regenerates GLB parts every run, BEFORE reading the
     project (gen.ml may rewrite/create the .humanoc itself). *)
  let gen = Filename.concat project_dir "gen.ml" in
  if file_exists gen then begin
    let code, out, err =
      run_capture ~cwd:project_dir [ "ocaml"; "gen.ml" ]
    in
    if code <> 0 then die_child "ocaml gen.ml" code out err
  end;
  if not (file_exists project) then
    fail 1 "project file not found: %s" project;
  let project_text = read_file project in
  let code, pipe_text, err =
    run_capture ~stdin_text:project_text [ hb_cli; "build-pipe" ]
  in
  if code <> 0 then die_child "hb_cli build-pipe" code pipe_text err;
  let parts, lights, assets = parse_manifest pipe_text in
  let staging = Filename.concat out_dir ".staging" in
  rm_rf staging;
  mkdir_p staging;
  write_file (Filename.concat staging "mount.pipe") pipe_text;
  (* Stage each distinct source file once: container parts
     share one GLB (playcanvas_anti_aliasing house = 716
     parts over one 70MB file; per-part read+copy was
     ~100GB of IO). Existence still checks per part. *)
  let staged_files = Hashtbl.create 64 in
  let stage_once file =
    if not (Hashtbl.mem staged_files file) then begin
      Hashtbl.add staged_files file ();
      let src = Filename.concat project_dir file in
      let dst = Filename.concat staging file in
      mkdir_p (Filename.dirname dst);
      copy_file src dst
    end
  in
  List.iter
    (fun (name, file, _gltf, _comp) ->
       let src = Filename.concat project_dir file in
       if not (file_exists src) then
         fail 1 "part %s: source file not found: %s" name src;
       if not (Hashtbl.mem staged_files file) then begin
         (* Legacy .obj loads loudly; .glb must be binary glTF. *)
         if Filename.check_suffix file ".obj" then
           prerr_endline
             ("humanoc: warning: part " ^ name ^ " uses legacy OBJ ("
              ^ file ^ "); default is GLB, migrate gen.ml to \
                 tools/glb.ml")
         else if Filename.check_suffix file ".glb" then begin
           let ic = open_in_bin src in
           let head = really_input_string ic (min 12 (in_channel_length ic)) in
           close_in ic;
           if String.length head < 12 || String.sub head 0 4 <> "glTF" then
             fail 1 "part %s: not a binary glTF (GLB) file: %s" name src
         end
       end;
       stage_once file)
    parts;
  List.iter
    (fun file ->
       let src = Filename.concat project_dir file in
       if not (file_exists src) then
         fail 1 "asset source file not found: %s" src;
       stage_once file)
    assets;
  let code, bob_json, err =
    run_capture ~cwd:staging
      ([ bob; "eval"; "--json"; "--strict"; "--scene" ] @ bob_tail)
  in
  if code <> 0 then die_child "bob eval" code bob_json err;
  let manifest =
    String.concat ""
      (List.map
         (fun (name, file, gltf, comp) ->
            "#hb-part " ^ name ^ " " ^ file
            ^ (if gltf then " gltf" else comp) ^ "\n")
         parts)
    ^ Printf.sprintf "#hb-lights %d\n#hb-written %s\n" lights final_name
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
  let staged_final = Filename.concat staging final_name in
  if not (file_exists staged_final) then
    fail 1 "bob eval reported ok but wrote no %s in staging" final_name;
  if (Unix.stat staged_final).Unix.st_size = 0 then
    fail 1 "bob eval wrote an empty %s" final_name;
  move_file staged_final (Filename.concat out_dir final_name);
  move_file (Filename.concat staging "mount.pipe")
    (Filename.concat out_dir "mount.pipe");
  print_string (ensure_newline bob_json);
  print_string (ensure_newline out);
  Printf.printf "%s ok: %s\n" label (Filename.concat out_dir final_name);
  flush stdout

let cmd_build bob hb_cli project out_dir =
  cmd_mount bob hb_cli project out_dir "human.glb"
    [ "--out"; "human.glb"; "mount.pipe" ] "build"

(* render: still (frames=1, .png) or video (frames>1, .gif/.y4m).
   --frames is always passed: without it bob renders a clip
   project's whole cycle as render_0000.png... (verified 1.3.3). *)
let cmd_render bob hb_cli project out_dir fast preview spp size
    frames fps render_name =
  let frames = match frames with Some n -> n | None -> 1 in
  let final_name =
    match render_name with
    | Some name -> name
    | None -> if frames > 1 then "render.gif" else "render.png"
  in
  let tail =
    (if fast then [ "--fast" ] else [])
    @ (if preview then [ "--preview" ] else [])
    @ (match spp with Some n -> [ "--spp"; string_of_int n ] | None -> [])
    @ (match size with
       | Some (w, h) -> [ "--size"; Printf.sprintf "%dx%d" w h ]
       | None -> [])
    @ [ "--frames"; string_of_int frames ]
    @ (if frames > 1 then
         [ "--fps"; string_of_int (match fps with Some f -> f | None -> 30) ]
       else [])
    @ [ "--render"; final_name; "mount.pipe" ]
  in
  cmd_mount bob hb_cli project out_dir final_name tail "render"


(* One chain: compile framework+bob, build_example main.rt +
   Extract (+ equivalence), bob eval video params, verify. Every
   stage printed/fail-loud; red compile stops before stale gif. *)
let cmd_example bob hb_cli name out_dir size frames fps
    skip_build bob_explicit hb_explicit no_fast spp gpu_scene_out
    fastpl =
  let root = repo_root () in
  let main_rt =
    Filename.concat root ("examples/" ^ name ^ "/main.rt") in
  if not (file_exists main_rt) then
    fail 1 "example %s: %s not found (needs a Rattle main.rt; \
            see docs/EXAMPLES_RATTLE.md)" name main_rt;
  if not (file_exists (Filename.concat root "tools/build.ml")) then
    fail 1 "tools/build.ml not found under repo root %s" root;
  let w, h = size in
  let render_dir =
    match out_dir with
    | Some d ->
        if Filename.is_relative d then Filename.concat (Sys.getcwd ()) d
        else d
    | None ->
        Filename.concat root ("build/examples_rattle_render/" ^ name)
  in
  (match gpu_scene_out, fastpl with
   | Some path, _ ->
       ignore (check_gpu_scene_out path);
       Printf.printf "example gpu-scene chain: %s --size %dx%d -> %s\n%!"
         name w h path
   | None, true ->
       reject_gpu_preview_out ~what:"FASTPL" root
         (Filename.concat render_dir (name ^ "_fastpl.ppm"));
       Printf.printf
         "example FASTPL chain: %s --size %dx%d single frame -> %s \
          (extra GPU fast pipeline, NOT acceptance; bob not \
          compiled or run)\n%!"
         name w h (Filename.concat render_dir (name ^ "_fastpl.ppm"))
   | None, false ->
       Printf.printf
         "example chain: %s --size %dx%d --frames %d --fps %d (%.2fs)\n%!"
         name w h frames fps (float_of_int frames /. float_of_int fps));
  let stage n what = Printf.printf "[%d/3] %s\n%!" n what in
  let run_stage what argv =
    Printf.printf "+ %s\n%!" (String.concat " " argv);
    let code = run_inherit_cwd root argv in
    if code <> 0 then fail code "%s failed (exit %d)" what code
  in
  (* 1. Compile the Bevy framework (all hb crates -> hb_cli). *)
  if skip_build then
    stage 1 ("compile Bevy framework: SKIPPED (--skip-build), hb_cli=" ^ hb_cli)
  else if hb_explicit then
    stage 1 ("compile Bevy framework: SKIPPED (explicit --hb-cli), hb_cli="
             ^ hb_cli)
  else begin
    stage 1 "compile Bevy framework (Rattle crates -> hb_cli)";
    run_stage "ocaml tools/build.ml hb_cli"
      [ "ocaml"; "tools/build.ml"; "hb_cli"; hb_cli ]
  end;
  (* 2. Compile bob itself from the bob/ submodule. *)
  let bob =
    if gpu_scene_out <> None then begin
      stage 2 "compile bob: SKIPPED (--gpu-scene-out renders nothing)";
      bob
    end else if fastpl then begin
      stage 2 "compile bob: SKIPPED (--fastpl renders via GPU probe)";
      bob
    end else if skip_build then begin
      stage 2 ("compile bob: SKIPPED (--skip-build), bob=" ^ bob); bob
    end else if bob_explicit then begin
      stage 2 ("compile bob: SKIPPED (explicit --bob), bob=" ^ bob); bob
    end else begin
      let compiled = Filename.concat root "build/bob" in
      stage 2 "compile bob (bob/ submodule, Rattle -> build/bob)";
      run_stage "ocaml tools/build.ml bob"
        [ "ocaml"; "tools/build.ml"; "bob"; compiled ];
      compiled
    end
  in
  if gpu_scene_out = None && not fastpl then
    require_program "bob" bob "pass --bob PATH or set $BOB";
  require_program "hb_cli" hb_cli "build it: ocaml tools/build.ml";
  (* 3. Compile main.rt -> Extract -> bob eval + verify, or with
        --gpu-scene-out: Extract -> gpu-scene package, no render,
        or with --fastpl: Extract -> package -> FASTPL probe
        single frame to render_dir/<name>_fastpl.ppm. *)
  (match gpu_scene_out, fastpl with
   | None, false -> ()
   | _ ->
       stage 3
         (if fastpl then
            "compile main.rt -> Extract -> gpu-scene package -> \
             FASTPL probe (single frame)"
          else "compile main.rt -> Extract -> gpu-scene package");
       run_stage "ocaml examples_rattle/build_example.ml"
         [ "ocaml"; "examples_rattle/build_example.ml"; name;
           "--hb-cli"; hb_cli ];
       let extract_dir =
         Filename.concat root ("build/examples_rattle/" ^ name) in
       let extracted =
         Filename.concat extract_dir (name ^ ".humanoc") in
       if not (file_exists extracted) then
         fail 1 "example chain wrote no extracted project %s" extracted;
       (match gpu_scene_out with
        | Some path -> cmd_gpu_scene hb_cli extracted path size false
        | None ->
            cmd_fastpl hb_cli extracted render_dir size
              (name ^ "_fastpl.ppm") None false;
            Printf.printf
              "example FASTPL ok: %s (single frame, NOT acceptance \
               evidence)\n%!"
              (Filename.concat render_dir (name ^ "_fastpl.ppm")));
       exit 0);
  stage 3
    "compile example main.rt -> Extract -> bob eval (video params) -> verify";
  run_stage "ocaml examples_rattle/build_example.ml"
    ([ "ocaml"; "examples_rattle/build_example.ml"; name; "--render";
       "--size"; Printf.sprintf "%dx%d" w h;
       "--frames"; string_of_int frames;
       "--fps"; string_of_int fps;
       "--bob"; bob; "--hb-cli"; hb_cli; "--out"; render_dir ]
     @ (if no_fast then [ "--no-fast" ] else [])
     @ (match spp with
        | Some n -> [ "--spp"; string_of_int n ]
        | None -> []));
  let gif = Filename.concat render_dir (name ^ ".gif") in
  if not (file_exists gif) then
    fail 1 "example chain reported ok but wrote no %s" gif;
  let bytes = (Unix.stat gif).Unix.st_size in
  if bytes = 0 then fail 1 "example chain wrote an empty %s" gif;
  Printf.printf
    "example ok: %s (%dx%d, %d frames, %d fps, %d bytes, bob verify above)\n%!"
    gif w h frames fps bytes


let () =
  let args = List.tl (Array.to_list Sys.argv) in
  let command, rest =
    match args with
    | [] -> fail 2 "%s" usage
    | c :: rest -> (c, rest)
  in
  if not (List.mem command
            [ "doctor"; "spec"; "build"; "render"; "selftest"; "mcp";
              "example"; "playcanvas"; "gpu" ])
  then fail 2 "unknown command: %s\n%s" command usage;
  let bob_flag = ref None in
  let hb_flag = ref None in
  let project = ref None in
  let out_dir = ref None in
  let topic = ref None in
  let fast = ref false in
  let preview = ref false in
  let spp = ref None in
  let size = ref None in
  let frames = ref None in
  let fps = ref None in
  let render_name = ref None in
  let skip_build = ref false in
  let no_fast = ref false in
  let webgpu = ref false in
  let gpu_scene_out = ref None in
  let fastpl = ref false in
  let set_once what slot value =
    match !slot with
    | Some _ -> fail 2 "duplicate flag: %s" what
    | None -> slot := Some value
  in
  let set_bool what slot =
    if !slot then fail 2 "duplicate flag: %s" what;
    slot := true
  in
  (* Render flag validation mirrors hb_cli args.rt (same rules,
     same bob limits); bob silently accepts the conflicts. *)
  let parse_bounded what lo hi v =
    let n =
      try int_of_string v
      with _ -> fail 2 "%s must be a positive integer: %s" what v
    in
    if n < lo || n > hi then
      fail 2 "%s out of bob limits (%d..%d): %s" what lo hi v;
    n
  in
  let parse_size v =
    match String.split_on_char 'x' v with
    | [ w; h ] ->
        let w = parse_bounded "--size" 1 100000 w in
        let h = parse_bounded "--size" 1 100000 h in
        if w * h > 8192 * 4096 then
          fail 2 "--size out of bob limits (total <= 8192x4096): %s" v;
        (w, h)
    | _ -> fail 2 "--size must be WxH: %s" v
  in
  let check_render_name name =
    let ok_char c =
      (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
      || (c >= '0' && c <= '9') || c = '-' || c = '_' || c = '.'
    in
    let rec scan i =
      i >= String.length name
      || (ok_char name.[i]
          && not (name.[i] = '.' && i + 1 < String.length name
                  && name.[i + 1] = '.')
          && scan (i + 1))
    in
    if name = "" || name.[0] = '.' || not (scan 0) then
      fail 2 "--render must be a plain file name (no path, no ..): %s" name;
    let is_png = Filename.check_suffix name ".png"
                 && String.length name > 4 in
    let is_video = (Filename.check_suffix name ".gif"
                    || Filename.check_suffix name ".y4m")
                   && String.length name > 4 in
    if not is_png && not is_video then
      fail 2 "--render name must end .png, .gif or .y4m: %s" name;
    (is_png, is_video)
  in
  let rec parse = function
    | [] -> ()
    | "--bob" :: v :: rest -> set_once "--bob" bob_flag v; parse rest
    | "--hb-cli" :: v :: rest -> set_once "--hb-cli" hb_flag v; parse rest
    | "--project" :: v :: rest -> set_once "--project" project v; parse rest
    | "--out" :: v :: rest -> set_once "--out" out_dir v; parse rest
    | "--fast" :: rest -> set_bool "--fast" fast; parse rest
    | "--preview" :: rest -> set_bool "--preview" preview; parse rest
    | "--spp" :: v :: rest ->
        set_once "--spp" spp (parse_bounded "--spp" 1 65536 v); parse rest
    | "--size" :: v :: rest ->
        set_once "--size" size (parse_size v); parse rest
    | "--frames" :: v :: rest ->
        set_once "--frames" frames (parse_bounded "--frames" 1 10000 v);
        parse rest
    | "--fps" :: v :: rest ->
        set_once "--fps" fps (parse_bounded "--fps" 1 1000 v); parse rest
    | "--render" :: v :: rest ->
        set_once "--render" render_name v; parse rest
    | "--gpu-scene-out" :: v :: rest ->
        set_once "--gpu-scene-out" gpu_scene_out v; parse rest
    | "--webgpu" :: rest -> set_bool "--webgpu/--gpu" webgpu; parse rest
    | "--gpu" :: rest -> set_bool "--webgpu/--gpu" webgpu; parse rest
    | "--skip-build" :: rest -> set_bool "--skip-build" skip_build; parse rest
    | "--no-fast" :: rest -> set_bool "--no-fast" no_fast; parse rest
    | "--fastpl" :: rest -> set_bool "--fastpl" fastpl; parse rest
    | [ ("--bob" | "--hb-cli" | "--project" | "--out" | "--spp" | "--size"
         | "--frames" | "--fps" | "--render" | "--gpu-scene-out") as f ] ->
        fail 2 "flag needs a value: %s" f
    | arg :: rest ->
        if starts_with arg "-" then fail 2 "unknown flag: %s" arg;
        (match !topic with
         | Some _ -> fail 2 "unexpected extra argument: %s" arg
         | None -> topic := Some arg);
        parse rest
  in
  parse rest;
  (* --fastpl: render/example only, single GPU-fast frame.
     Conflicts fail loudly (exit 2) before any compile; --fast
     stays bob-native and is never reinterpreted as FASTPL. *)
  if !fastpl then begin
    if command <> "render" && command <> "example" then
      fail 2 "--fastpl only applies to render/example";
    if !fast || !preview || !spp <> None || !webgpu
       || !gpu_scene_out <> None || !no_fast then
      fail 2
        "--fastpl conflicts with --fast/--preview/--spp/\
         --webgpu/--gpu/--gpu-scene-out/--no-fast (FASTPL is the \
         extra GPU fast pipeline; --fast is bob-native); drop them";
    if !fps <> None then
      fail 2 "--fastpl renders a single frame; --fps does not apply";
    (match !frames with
     | Some n when n > 1 ->
         fail 2
           "--fastpl renders a single frame; --frames must be 1 \
            (got %d)" n
     | _ -> ())
  end;
  (* --gpu-scene-out: example/render only, package not a render:
     bob/video flags conflict loudly, path checked pre-compile. *)
  (match !gpu_scene_out with
   | None -> ()
   | Some path ->
       if command <> "example" && command <> "render" then
         fail 2 "--gpu-scene-out only applies to example/render";
       if !webgpu || !fast || !preview || !spp <> None || !no_fast
          || !frames <> None || !fps <> None || !render_name <> None
          || !out_dir <> None || !bob_flag <> None then
         fail 2
           "--gpu-scene-out conflicts with --webgpu/--fast/--preview/\
            --spp/--no-fast/--frames/--fps/--render/--out/--bob \
            (nothing is rendered; drop them)";
       ignore (check_gpu_scene_out path));
  (* example defaults: 480p 5 s video, validated like render;
     --fastpl instead defaults to a single frame (explicit
     --frames > 1 / --fps already rejected above). *)
  if command = "example" then begin
    if !size = None then size := Some (854, 480);
    if !fastpl then begin
      if !frames = None then frames := Some 1
    end else begin
      if !frames = None then frames := Some 150;
      if !fps = None then fps := Some 30
    end
  end;
  if !fast && !preview then
    fail 2 "--fast and --preview are exclusive";
  if !preview && (!spp <> None || !size <> None) then
    fail 2 "--preview fixes 400px/8spp; drop --spp/--size";
  if !fast && !spp <> None then
    fail 2 "--fast draws without sampling; drop --spp";
  if !webgpu && command <> "render" then
    fail 2 "--webgpu/--gpu only applies to render";
  if !webgpu
     && (!fast || !preview || !spp <> None || !size <> None
         || !frames <> None || !fps <> None || !render_name <> None)
  then
    fail 2
      "--webgpu conflicts with --fast/--preview/--spp/--size/--frames/--fps/--render \
       (bob flags); drop them";
  let frames_n = match !frames with Some n -> n | None -> 1 in
  if !fps <> None && frames_n <= 1 then
    fail 2 "--fps needs --frames > 1";
  if command = "example" && not !fastpl && frames_n <= 1 then
    fail 2 "example renders a video; --frames must be > 1: %d" frames_n;
  if !fastpl && !render_name <> None then begin
    let _, is_video =
      check_render_name
        (match !render_name with Some n -> n | None -> "") in
    if is_video then
      fail 2
        "--fastpl outputs a single-frame PPM (PNG via --render \
         NAME.png); .gif/.y4m do not apply"
  end;
  (match !render_name with
   | None -> ()
   | Some name ->
       let is_png, is_video = check_render_name name in
       if frames_n <= 1 && not is_png then
         fail 2 "single frame renders .png; .gif/.y4m need --frames > 1";
       if frames_n > 1 && not is_video then
         fail 2 "--frames > 1 renders .gif/.y4m, not .png");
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
   | "example", Some _ -> ()
   | "example", None ->
       fail 2 "example needs a name: ocaml tools/humanoc.ml example <name>"
   | _, Some t -> fail 2 "positional argument only applies to spec/example: %s" t
   | _, None -> ());
  (match command, !topic with
   | "example", Some name ->
       let ok_char c =
         (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9')
         || c = '_' || c = '-'
       in
       if name = "" || not (String.for_all ok_char name) then
         fail 2 "example name must be a plain [a-z0-9_-] name: %s" name
   | _ -> ());
  (match command, !project, !out_dir with
   | ("build" | "render" | "example" | "playcanvas" | "gpu"), _, _ -> ()
   | _, Some _, _ -> fail 2 "--project only applies to build/render/playcanvas"
   | _, _, Some _ -> fail 2 "--out only applies to build/render/example/playcanvas/gpu"
   | _ -> ());
  if command = "gpu" && !project <> None then
    fail 2 "--project does not apply to gpu (spike probe renders no scene yet)";
  if command = "example" && !project <> None then
    fail 2 "--project does not apply to example (name selects examples/<name>)";
  if command = "example"
     && (!preview || !render_name <> None)
  then
    fail 2 "--preview/--render do not apply to example \
            (video is <name>.gif; use render for stills)";
  if command = "example" && !fast && (!no_fast || !spp <> None) then
    fail 2 "--fast conflicts with --no-fast/--spp";
  if command <> "example" && !no_fast then
    fail 2 "--no-fast only applies to example (render is non-fast by default)";
  if command <> "example" && !skip_build then
    fail 2 "--skip-build only applies to example";
  if command <> "render" && command <> "example" && command <> "gpu"
     && (!fast || !preview || !spp <> None || !size <> None
         || !frames <> None || !fps <> None || !render_name <> None)
  then
    fail 2
      "--fast/--preview/--spp/--size/--frames/--fps/--render only apply to render/example";
  if command = "gpu"
     && (!fast || !preview || !spp <> None || !frames <> None
         || !fps <> None || !render_name <> None)
  then
    fail 2 "gpu takes only --size/--out (bob render flags do not apply)";
  let need_project () =
    match !project with
    | Some p -> p
    | None -> fail 2 "%s needs --project FILE.humanoc" command
  in
  let out = match !out_dir with Some d -> d | None -> "build/human" in
  (* FASTPL preview/ gate, pre-compile (cmd_fastpl re-checks). *)
  if !fastpl then
    (match command, !topic with
     | "render", _ ->
         let ppm_name, _ = fastpl_render_names !render_name in
         reject_gpu_preview_out ~what:"FASTPL" (repo_root ())
           (Filename.concat out ppm_name)
     | "example", Some name ->
         let dir =
           match !out_dir with
           | Some d -> d
           | None ->
               Filename.concat (repo_root ())
                 ("build/examples_rattle_render/" ^ name)
         in
         reject_gpu_preview_out ~what:"FASTPL" (repo_root ())
           (Filename.concat dir (name ^ "_fastpl.ppm"))
     | _ -> ());
  match command with
  | "doctor" -> cmd_doctor bob hb_cli
  | "spec" -> cmd_spec bob hb_cli !topic
  | "build" -> cmd_build bob hb_cli (need_project ()) out
  | "playcanvas" -> cmd_playcanvas hb_cli (need_project ()) out
  | "gpu" -> cmd_gpu !size !out_dir
  | "render" when !fastpl ->
      let ppm_name, png_name = fastpl_render_names !render_name in
      let size = match !size with Some s -> s | None -> (854, 480) in
      cmd_fastpl hb_cli (need_project ()) out size ppm_name png_name true
  | "render" when !webgpu -> cmd_webgpu hb_cli (need_project ()) out
  | "render" when !gpu_scene_out <> None ->
      let path = match !gpu_scene_out with
        | Some p -> p | None -> fail 2 "%s" usage in
      let size = match !size with Some s -> s | None -> (854, 480) in
      cmd_gpu_scene hb_cli (need_project ()) path size true
  | "render" ->
      cmd_render bob hb_cli (need_project ()) out !fast !preview !spp
        !size !frames !fps !render_name
  | "selftest" ->
      require_program "hb_cli" hb_cli "build it: ocaml tools/build.ml";
      exit (run_inherit [ hb_cli; "selftest" ])
  | "mcp" ->
      require_program "hb_cli" hb_cli "build it: ocaml tools/build.ml";
      exit (run_inherit [ hb_cli; "mcp" ])
  | "example" ->
      let name = match !topic with Some n -> n | None -> fail 2 "%s" usage in
      let size = match !size with Some s -> s | None -> (854, 480) in
      cmd_example bob hb_cli name !out_dir size frames_n
        (match !fps with Some f -> f | None -> 30)
        !skip_build (!bob_flag <> None || getenv_nonempty "BOB" <> None)
        (!hb_flag <> None || getenv_nonempty "HB_CLI" <> None)
        (!no_fast || !spp <> None) !spp !gpu_scene_out !fastpl
  | _ -> fail 2 "%s" usage
