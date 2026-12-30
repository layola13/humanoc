(* Build + run one Rattle flagship example end to end.
   Helper language: OCaml 4.14.1 (AGENTS.md); Rattle std has no
   subprocess API, so this script is pure process/file glue and
   every semantic decision stays in Rattle (hb_example_host
   Extract, hb_plugins_bob parse/pipe_writer, hb_cli verify).

   Usage (from repo root):
     ocaml examples_rattle/build_example.ml <name> [--render] [--selftest]
       [--size WxH] [--frames N] [--fps F] [--bob PATH]
       [--hb-cli PATH] [--out DIR]
   Video parameters are validated here, before any compile, and
   passed through to tools/humanoc.ml render, which spawns bob
   eval with --size/--frames/--fps and verify-checks its output.
   Defaults: 854x480, 150 frames, 30 fps (480p 5 s). Giving any
   of --size/--frames/--fps implies --render. The unified entry
   `ocaml tools/humanoc.ml example <name> ...` compiles the Bevy
   framework (hb_cli) and bob first, then delegates here.
   <name> is an examples/<name>/ directory holding main.rt +
   gen.ml + <name>.humanoc (flagships: 3d_scene, cornell,
   bloom_3d). Steps, each fail-loud with the child's output:
     1. rattle build --unproved the example crate (deps hb_ecs,
        hb_app, hb_plugins_bob, hb_example_host) to
        build/examples_rattle/<name>/<name>
     2. run it: HumanApp Startup spawns ECS entities, Extract
        system writes build/examples_rattle/<name>/<name>.humanoc
        and mount.pipe
     3. equivalence: extracted non-comment lines must equal the
        committed examples/<name>/<name>.humanoc non-comment lines
        exactly, in order (migration proof; comment headers differ
        by design)
     4. (cd examples/<name> && ocaml gen.ml) regenerates GLB parts;
        copy them beside the extracted project (generated meshes
        stay in build/ and the gitignored example dir, never
        committed)
     5. --render: ocaml tools/humanoc.ml render the EXTRACTED
        project (not the committed one) with the validated
        --size/--frames/--fps video parameters to <name>.gif;
        the driver's verify ok line is the bob evidence.
        --selftest runs the host negative probes.
   Env: RATTLE / RATTLE_SRC as in tools/build.ml. *)

let getenv_or k d = try Sys.getenv k with Not_found -> d
let home = getenv_or "HOME" ""
let rattle = getenv_or "RATTLE" (home ^ "/workspace/rattle/rattle")
let src = getenv_or "RATTLE_SRC" (home ^ "/workspace/rattle-src/rattle")
let lib = src ^ "/library"

let fail fmt =
  Printf.ksprintf
    (fun msg -> prerr_endline ("build_example: " ^ msg); exit 1)
    fmt

let run argv =
  Printf.printf "+ %s\n%!" (String.concat " " argv);
  let code = Sys.command (String.concat " " (List.map Filename.quote argv)) in
  if code <> 0 then fail "command failed (%d): %s" code (String.concat " " argv)

let run_in dir argv =
  Printf.printf "+ (cd %s && %s)\n%!" dir (String.concat " " argv);
  let cmd =
    "cd " ^ Filename.quote dir ^ " && "
    ^ String.concat " " (List.map Filename.quote argv)
  in
  let code = Sys.command cmd in
  if code <> 0 then fail "command failed (%d) in %s" code dir

let read_lines path =
  let ic = open_in path in
  let rec loop acc =
    match input_line ic with
    | line -> loop (line :: acc)
    | exception End_of_file -> close_in ic; List.rev acc
  in
  loop []

let semantic_lines path =
  read_lines path
  |> List.map String.trim
  |> List.filter (fun l -> l <> "" && l.[0] <> '#')

let copy_file src dst =
  let ic = open_in_bin src and oc = open_out_bin dst in
  let chunk = Bytes.create 8192 in
  let rec loop () =
    let n = input ic chunk 0 (Bytes.length chunk) in
    if n > 0 then begin output oc chunk 0 n; loop () end
  in
  loop (); close_in ic; close_out oc

(* Video parameter validation mirrors tools/humanoc.ml render
   (same bob limits), but runs before compiling anything so a
   bad size/frame count fails loud and fast, never mid-render.
   An example render is a video: --frames must be > 1. *)
let parse_bounded what lo hi v =
  let n =
    try int_of_string v
    with _ -> fail "%s must be a positive integer: %s" what v
  in
  if n < lo || n > hi then
    fail "%s out of bob limits (%d..%d): %s" what lo hi v;
  n

let parse_size v =
  match String.split_on_char 'x' v with
  | [ w; h ] ->
      let w = parse_bounded "--size" 1 100000 w in
      let h = parse_bounded "--size" 1 100000 h in
      if w * h > 8192 * 4096 then
        fail "--size out of bob limits (total <= 8192x4096): %s" v;
      (w, h)
  | _ -> fail "--size must be WxH: %s" v

let () =
  let args = Array.to_list Sys.argv |> List.tl in
  let render = ref false in
  let selftest = ref false in
  let size = ref (854, 480) in
  let frames = ref 150 in
  let fps = ref 30 in
  let bob = ref None in
  let hb_cli = ref None in
  let out = ref None in
  let name = ref None in
  let set_once what slot v =
    match !slot with
    | Some _ -> fail "duplicate flag: %s" what
    | None -> slot := Some v
  in
  let rec parse = function
    | [] -> ()
    | "--render" :: rest -> render := true; parse rest
    | "--selftest" :: rest -> selftest := true; parse rest
    | "--size" :: v :: rest -> size := parse_size v; render := true; parse rest
    | "--frames" :: v :: rest ->
        frames := parse_bounded "--frames" 2 10000 v;
        render := true; parse rest
    | "--fps" :: v :: rest ->
        fps := parse_bounded "--fps" 1 1000 v; render := true; parse rest
    | "--bob" :: v :: rest -> set_once "--bob" bob v; parse rest
    | "--hb-cli" :: v :: rest -> set_once "--hb-cli" hb_cli v; parse rest
    | "--out" :: v :: rest -> set_once "--out" out v; parse rest
    | [ ("--size" | "--frames" | "--fps" | "--bob" | "--hb-cli"
         | "--out") as f ] ->
        fail "flag needs a value: %s" f
    | arg :: rest ->
        if String.length arg > 0 && arg.[0] = '-' then
          fail "unknown flag: %s" arg;
        set_once "example name" name arg; parse rest
  in
  parse args;
  let render = !render and selftest = !selftest in
  let name =
    match !name with
    | Some n -> n
    | None ->
        fail "usage: ocaml examples_rattle/build_example.ml <name>               [--render] [--selftest] [--size WxH] [--frames N]               [--fps F] [--bob PATH] [--hb-cli PATH] [--out DIR]"
  in
  (* Plain directory name only: no path traversal into the chain. *)
  let ok_char c =
    (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9')
    || c = '_' || c = '-'
  in
  if name = "" || not (String.for_all ok_char name) then
    fail "example name must be a plain [a-z0-9_-] name: %s" name;
  let example_dir = Filename.concat "examples" name in
  let main_rt = Filename.concat example_dir "main.rt" in
  let committed = Filename.concat example_dir (name ^ ".humanoc") in
  if not (Sys.file_exists main_rt) then
    fail "%s not found (run from repo root; flagship examples only)" main_rt;
  let out_dir = Filename.concat "build/examples_rattle" name in
  run [ "mkdir"; "-p"; out_dir ];
  let binary = Filename.concat out_dir name in
  (* crate names must be identifiers: 3d_scene -> ex_3d_scene *)
  let crate = "ex_" ^ name in
  (* 1. Rattle build, proofs skipped, serial = low concurrency. *)
  run
    ([ rattle; "build"; "--crate-name"; crate; "--output"; binary;
       "--unproved";
       "--library-crates"; "core,os,global,access,alloc,heap,std";
       "core=" ^ lib ^ "/core/src/lib.rt";
       "os=" ^ lib ^ "/os/src/lib.rt,core";
       "global=" ^ lib ^ "/global/src/lib.rt,core";
       "access=" ^ lib ^ "/access/src/lib.rt,core,os";
       "alloc=" ^ lib ^ "/alloc/src/lib.rt,core,global";
       "heap=" ^ lib ^ "/heap/src/lib.rt,core,access,os";
       "std=" ^ lib ^ "/std/src/lib.rt,core,access,alloc,global,heap,os";
       "hb_ecs=crates/hb_ecs/src/lib.rt,core,std";
       "hb_app=crates/hb_app/src/lib.rt,core,std,hb_ecs";
       "hb_plugins_bob=crates/hb_plugins_bob/src/lib.rt,core,std";
       "hb_example_host=examples_rattle/hb_example_host/src/lib.rt,core,std,hb_ecs,hb_app,hb_plugins_bob";
       crate ^ "=" ^ main_rt ^ ",core,std,hb_ecs,hb_app,hb_example_host" ]);
  if selftest then run [ binary; "--selftest" ];
  (* 2. Run the example: Startup spawn -> Extract system. *)
  let extracted = Filename.concat out_dir (name ^ ".humanoc") in
  let pipe = Filename.concat out_dir "mount.pipe" in
  run [ binary; "--out"; extracted; "--pipe"; pipe ];
  (* 3. Equivalence against the committed project. *)
  let want = semantic_lines committed in
  let got = semantic_lines extracted in
  if want <> got then begin
    let rec diff i a b =
      match a, b with
      | [], [] -> ()
      | x :: _, [] -> Printf.eprintf "  line %d: committed only: %s\n" i x
      | [], y :: _ -> Printf.eprintf "  line %d: extracted only: %s\n" i y
      | x :: xs, y :: ys ->
          if x <> y then
            Printf.eprintf "  line %d:\n    committed: %s\n    extracted: %s\n" i x y;
          diff (i + 1) xs ys
    in
    diff 1 want got;
    fail "extracted project differs from %s (see above)" committed
  end;
  Printf.printf
    "equivalence ok: %s extracted == committed %s (%d semantic lines)\n%!"
    name committed (List.length got);
  (* 4. Regenerate GLB parts and stage them beside the extract. *)
  run_in example_dir [ "ocaml"; "gen.ml" ];
  let staged = ref 0 in
  Array.iter
    (fun f ->
      if Filename.check_suffix f ".glb" then begin
        copy_file (Filename.concat example_dir f) (Filename.concat out_dir f);
        incr staged
      end)
    (Sys.readdir example_dir);
  Printf.printf "staged %d GLB parts beside %s\n%!" !staged extracted;
  (* 5. Real bob render of the extracted project, 480p 5 s. *)
  if render then begin
    let render_dir =
      match !out with
      | Some d -> d
      | None -> Filename.concat "build/examples_rattle_render" name
    in
    let w, h = !size in
    Printf.printf
      "video params: --size %dx%d --frames %d --fps %d (%.2fs) -> bob eval\n%!"
      w h !frames !fps
      (float_of_int !frames /. float_of_int !fps);
    run
      ([ "ocaml"; "tools/humanoc.ml"; "render";
         "--project"; extracted;
         "--out"; render_dir;
         "--fast"; "--size"; Printf.sprintf "%dx%d" w h;
         "--frames"; string_of_int !frames;
         "--fps"; string_of_int !fps;
         "--render"; name ^ ".gif" ]
       @ (match !bob with Some p -> [ "--bob"; p ] | None -> [])
       @ (match !hb_cli with Some p -> [ "--hb-cli"; p ] | None -> []));
    Printf.printf "render ok: %s/%s.gif (bob verify line above)\n%!"
      render_dir name
  end
