(* Parametric human: thin driver glue for hb_cli solve-human.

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
   $MPFB_DATA when set (CI exports it, pointing at the pinned
   CC0 fetch; an explicitly set but wrong path fails loudly
   here, never silently falls back to other data). Unset, the
   local reference clone ~/workspace/refs/mpfb2/src/mpfb/data
   is used only when it actually exists; otherwise gen fails
   loudly instead of handing hb_cli a hardcoded home path
   that does not exist on the runner (render run 24).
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

let fail fmt =
  Printf.ksprintf (fun msg -> prerr_endline ("human gen: " ^ msg); exit 1) fmt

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

(* Sentinel: the base mesh solve-human reads first. Checking it
   here turns a missing data tree into one clear gen error
   naming $MPFB_DATA, instead of an hb_cli file-not-found on a
   hardcoded path. *)
let data_dir () =
  let usable dir = Sys.file_exists (dir ^ "/3dobjs/base.obj") in
  match getenv_nonempty "MPFB_DATA" with
  | Some dir ->
      if usable dir then dir
      else
        fail "$MPFB_DATA=%s has no 3dobjs/base.obj (point it at \
              the mpfb2 CC0 data directory, src/mpfb/data)" dir
  | None ->
      (match getenv_nonempty "HOME" with
       | Some home ->
           let local = home ^ "/workspace/refs/mpfb2/src/mpfb/data" in
           if usable local then local
           else
             fail "mpfb2 CC0 data not found: set $MPFB_DATA to \
                   the data directory (src/mpfb/data); local \
                   default %s does not exist" local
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
  solve_variant hb_cli data "A"
    "gender=0,age=0.5,muscle=0.15,weight=0.1,height=0.42"
    "HUMANOC_HUMAN_A" "-0.65" "human_a.glb";
  solve_variant hb_cli data "B"
    "gender=1,age=0.5,muscle=0.9,weight=0.9,height=0.62"
    "HUMANOC_HUMAN_B" "0.65" "human_b.glb";
  run
    [ hb_cli; "geometry"; "cuboid"; "--out"; "ground.glb";
      "--params"; "size=40:0.02:40"; "--center"; "0,-0.01,0" ]
