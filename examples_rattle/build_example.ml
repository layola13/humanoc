(* Build + run one Rattle flagship example end to end.
   Helper language: OCaml 4.14.1 (AGENTS.md); Rattle std has no
   subprocess API, so this script is pure process/file glue and
   every semantic decision stays in Rattle (hb_example_host
   Extract, hb_plugins_bob parse/pipe_writer, hb_cli verify).

   Usage (from repo root):
     ocaml examples_rattle/build_example.ml <name> [--render] [--selftest]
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
        project (not the committed one) at 854x480, 150 frames,
        30 fps to <name>.gif; the driver's verify ok line is the
        bob evidence. --selftest runs the host negative probes.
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

let () =
  let args = Array.to_list Sys.argv |> List.tl in
  let render = List.mem "--render" args in
  let selftest = List.mem "--selftest" args in
  let names = List.filter (fun a -> a <> "--render" && a <> "--selftest") args in
  let name =
    match names with
    | [ n ] -> n
    | _ -> fail "usage: ocaml examples_rattle/build_example.ml <name> [--render] [--selftest]"
  in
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
    let render_dir = Filename.concat "build/examples_rattle_render" name in
    run
      [ "ocaml"; "tools/humanoc.ml"; "render";
        "--project"; extracted;
        "--out"; render_dir;
        "--fast"; "--size"; "854x480";
        "--frames"; "150"; "--fps"; "30";
        "--render"; name ^ ".gif" ];
    Printf.printf "render ok: %s/%s.gif (bob verify line above)\n%!"
      render_dir name
  end
