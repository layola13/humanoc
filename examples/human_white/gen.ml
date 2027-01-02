(* Whole-body white model (single skin, neutral params,
   no independent parts; AGENTS.md human-model rules):
   thin driver glue for hb_cli solve-human. Adapted from
   examples/human/gen.ml; original header follows.

   Parametric human: thin driver glue for hb_cli solve-human.

   All semantics live in Rattle now: hb_domain::macro_solve solves
   the five macro combination families, hb_domain::morph_blend
   blends the sparse deltas, and hb_cli (crates/hb_cli/src/
   solve_human.rt + inflate.rt + glb_bake.rt) reads the mpfb2 CC0
   data tree, inflates the .target.gz corners and bakes the GLB
   parts. This file only carries the example presets, merges the
   HUMANOC_HUMAN_A/B env overrides over them, locates hb_cli and
   the data tree, and spawns three hb_cli commands (human_a,
   human_b, ground). No mesh data passes through OCaml.

   Two parameter sets (A/B) stand side by side in one scene so
   the macro difference is directly measurable in one frame:
     A (left,  x=-0.65): gender=0 age=0.5 muscle=0.15 weight=0.1
                         height=0.42, rest registry defaults
                         (proportions/cupsize/firmness=0.5,
                         race caucasian=1)
     B (right, x=+0.65): gender=1 age=0.5 muscle=0.9 weight=0.9
                         height=0.62, rest same as A
   Height stays near the identity centre on purpose: the CC0
   height corners are extremes (minheight head dy=-3.68 dm,
   maxheight +7.21 dm), so height=0.15/0.9 would build a
   1.36 m / 2.31 m pair (measured), not plausible adults.

   Override per run (merged over the preset, later keys win):
     HUMANOC_HUMAN_A="gender=0,age=0.5,muscle=0.15,weight=0.1,height=0.42"
     HUMANOC_HUMAN_B="gender=1,age=0.5,muscle=0.9,weight=0.9,height=0.62"
   Axes: gender age muscle weight height proportions cupsize
   firmness, each in [0,1]; race_african/race_asian/
   race_caucasian in [0,1] summing to 1. Unknown keys /
   out-of-range values fail loudly in hb_cli (no silent
   clamping); this glue does not pre-validate or repair them.

   Data (CC0 only, read-only, never copied into this repo):
   $MPFB_DATA, default ~/workspace/refs/mpfb2/src/mpfb/data.
   GPL code: none read/copied.

   hb_cli location mirrors tools/humanoc.ml: $HB_CLI, else
   ../../build/hb_cli relative to this directory (cwd when
   tools/humanoc.ml runs gen.ml). Build it with
   `ocaml tools/build.ml` from the repo root; a missing or stale
   binary fails loudly here (unknown solve-human command), it
   never falls back to a local reimplementation.

   Run (cwd = this directory; tools/humanoc.ml does that on
   every build/render):  ocaml gen.ml
   Generated .glb parts are gitignored (examples/*/*.glb). *)

#use "../../tools/hb_geometry.ml";;

let fail fmt =
  Printf.ksprintf (fun msg -> prerr_endline ("human_white gen: " ^ msg); exit 1) fmt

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

(* Spawn one hb_cli command, inheriting stdout/stderr so its
   stats and loud errors reach the caller unedited. *)
let run argv =
  let command = String.concat " " (List.map Filename.quote argv) in
  Printf.printf "+ %s\n%!" command;
  match Sys.command command with
  | 0 -> ()
  | code -> fail "hb_cli %s failed (exit %d)" (List.nth argv 1) code

let solve_variant hb_cli data label preset env offset_x out =
  let params =
    match Sys.getenv_opt env with
    | None -> preset
    | Some override -> preset ^ "," ^ override
  in
  run
    [ hb_cli; "solve-human"; "--data"; data; "--out"; out;
      "--params"; params; "--offset-x"; offset_x; "--label"; label ]

let () =
  let hb_cli = hb_cli () in
  let data = data_dir () in
  (* Whole-body white model: one single-skin body, neutral
     macro params, no independent parts (AGENTS.md 人模口径). *)
  solve_variant hb_cli data "white"
    "gender=0.5,age=0.5,muscle=0.5,weight=0.5,height=0.5"
    "HUMANOC_HUMAN_WHITE" "0" "body.glb";
  run
    [ hb_cli; "geometry"; "cuboid"; "--out"; "ground.glb";
      "--params"; "size=6:0.02:6"; "--center"; "0,-0.01,0" ];
  (* Studio detail: plinth disc inlay + height ruler
     (post + 0.5/1.0/1.5 m ticks) beside the white model. *)
  Hb_geometry.disc_scene "plinth.glb" (0., 0., 0.0015) 0.62 0.003 48;
  Hb_geometry.box_scene "ruler_post.glb" (-0.88, 0.25, 0.9)
    (0.025, 0.025, 1.8) 0.;
  List.iter
    (fun (name, z) ->
       Hb_geometry.box_scene (name ^ ".glb") (-0.82, 0.25, z)
         (0.14, 0.02, 0.015) 0.)
    [ ("ruler_tick_050", 0.5); ("ruler_tick_100", 1.0);
      ("ruler_tick_150", 1.5) ]
