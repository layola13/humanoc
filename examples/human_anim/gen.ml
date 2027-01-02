(* Single-skin animated white model (line 7, whole-body
   deepening B): thin driver glue for hb_cli. All semantics
   live in Rattle: solve-human bakes the morph-displaced
   one-skin body GLB (mpfb-base/1, 19,158 verts; macro
   muscle/weight morph, height neutral so the rig.default
   core joints stay aligned), skin-weights exports the
   explicit MPFB CC0 weights folded to the 36 core bones
   as body.skin.json (bob bind() cannot import explicit
   weights -- automatic weights only, blocked registered
   in docs/tracks/line7-human-anim.md -- so the sidecar is
   the downstream glTF export, and bob skinning here uses
   bind() automatic weights on the one closed skin).
   This file only carries the preset, merges the
   HUMANOC_HUMAN_ANIM env override, locates hb_cli + the
   CC0 data tree, and spawns three hb_cli commands.
   No mesh/weight data passes through OCaml.

   Data (CC0 only, read-only, never copied into this repo):
   $MPFB_DATA, default ~/workspace/refs/mpfb2/src/mpfb/data.
   GPL code: none read/copied.

   Run (cwd = this directory; tools/humanoc.ml does that on
   every build/render):  ocaml gen.ml
   Generated body.glb / ground.glb / body.skin.json are
   gitignored. *)

let fail fmt =
  Printf.ksprintf (fun msg -> prerr_endline ("human_anim gen: " ^ msg); exit 1) fmt

let getenv_nonempty key =
  match Sys.getenv_opt key with
  | Some value when value <> "" -> Some value
  | _ -> None

let hb_cli () =
  match getenv_nonempty "HB_CLI" with
  | Some path -> path
  | None ->
      let path = "../../build/hb_cli" in
      if Sys.file_exists path then path
      else
        fail "hb_cli not found at %s (build: ocaml tools/build.ml \
              from repo root, or set $HB_CLI)" path

let data_dir () =
  match getenv_nonempty "MPFB_DATA" with
  | Some dir -> dir
  | None ->
      (match getenv_nonempty "HOME" with
       | Some home -> home ^ "/workspace/refs/mpfb2/src/mpfb/data"
       | None -> fail "set $MPFB_DATA to the mpfb2 CC0 data directory")

let run argv =
  let command = String.concat " " (List.map Filename.quote argv) in
  Printf.printf "+ %s\n%!" command;
  match Sys.command command with
  | 0 -> ()
  | code -> fail "hb_cli %s failed (exit %d)" (List.nth argv 1) code

let () =
  let hb_cli = hb_cli () in
  let data = data_dir () in
  let preset = "gender=0.5,age=0.5,muscle=0.65,weight=0.35,height=0.5" in
  let params =
    match Sys.getenv_opt "HUMANOC_HUMAN_ANIM" with
    | None -> preset
    | Some override -> preset ^ "," ^ override
  in
  run
    [ hb_cli; "solve-human"; "--data"; data; "--out"; "body.glb";
      "--params"; params; "--offset-x"; "0"; "--label"; "anim" ];
  run
    [ hb_cli; "skin-weights"; "--data"; data;
      "--out"; "body.skin.json" ];
  run
    [ hb_cli; "geometry"; "cuboid"; "--out"; "ground.glb";
      "--params"; "size=40:0.02:40"; "--center"; "0,-0.01,0" ]
