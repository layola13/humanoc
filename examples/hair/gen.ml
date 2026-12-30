(* Hair groom: thin driver glue for hb_cli groom-bake.

   All semantics live in Rattle now: hb_plugins_hair groom.rt
   generates the strands (splitmix64 hash01, arc-length resample
   to 24 samples, elliptical lock offsets, frizz) and
   strand_mesh.rt bakes the 3-sided tapered tubes face-glued to
   a scalp cap; hb_cli (crates/hb_cli/src/groom_bake.rt) owns the
   authored lock placement, the mannequin bust parts and the GLB
   writing. This file only carries the example presets, merges
   the HUMANOC_HAIR_A/B env overrides over them, locates hb_cli,
   and spawns three hb_cli commands (hair A + bust a, hair B +
   bust b, ground). No mesh data passes through OCaml. (The
   groom formulas used to be mirrored here because hb_cli had no
   groom-bake command; that mirror is deleted, same pattern as
   examples/human -> solve-human.)

   Two parameter sets (A/B) wear the same authored groom side by
   side in one scene so the length/density contrast is directly
   measurable in one frame:
     A (left,  x=-0.30): length=55%  density=3800  dark brown
     B (right, x=+0.30): length=150% density=8800  copper
   Both frizz=14, seed=42. density bakes as the render subset
   strands_per_lock = density/200 (A 19, B 44 per lock, 49
   locks). Colour lives on the part= line in hair.humanoc (mat
   colour); per-strand root/tip colour is NOT wired (project
   form has one colour per part) -- registered in hair.humanoc.

   Override per run (merged over the preset, later keys win):
     HUMANOC_HAIR_A="length=55,density=3800,frizz=14,seed=42"
     HUMANOC_HAIR_B="length=150,density=8800,frizz=14,seed=42"
   Keys: length (35..160 %), density (1..20000 whole; the bake
   subset needs >= 200), frizz (0..100 %), seed (u32). Other
   registered groom keys (coverage/volume/part/curl/...) are not
   consumed by the bake yet and fail loudly in hb_cli, as do
   unknown keys / out-of-range values (no silent clamping or
   ignoring); this glue does not pre-validate or repair them.

   hb_cli location mirrors tools/humanoc.ml: $HB_CLI, else
   ../../build/hb_cli relative to this directory (cwd when
   tools/humanoc.ml runs gen.ml). Build it with
   `ocaml tools/build.ml` from the repo root; a missing or stale
   binary fails loudly here (unknown groom-bake command), it
   never falls back to a local reimplementation.

   Run (cwd = this directory; tools/humanoc.ml does that on
   every build/render):  ocaml gen.ml
   Generated .glb parts are gitignored (examples/*/*.glb). *)

let fail fmt =
  Printf.ksprintf (fun msg -> prerr_endline ("hair gen: " ^ msg); exit 1) fmt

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

(* Spawn one hb_cli command, inheriting stdout/stderr so its
   stats and loud errors reach the caller unedited. *)
let run argv =
  let command = String.concat " " (List.map Filename.quote argv) in
  Printf.printf "+ %s\n%!" command;
  match Sys.command command with
  | 0 -> ()
  | code -> fail "hb_cli %s failed (exit %d)" (List.nth argv 1) code

let groom_variant hb_cli label preset env offset_x bust_prefix out =
  let params =
    match Sys.getenv_opt env with
    | None -> preset
    | Some override -> preset ^ "," ^ override
  in
  run
    [ hb_cli; "groom-bake"; "--out"; out; "--params"; params;
      "--offset-x"; offset_x; "--label"; label;
      "--bust-prefix"; bust_prefix ]

let () =
  let hb_cli = hb_cli () in
  groom_variant hb_cli "A" "length=55,density=3800,frizz=14,seed=42"
    "HUMANOC_HAIR_A" "-0.30" "a" "hair_a.glb";
  groom_variant hb_cli "B" "length=150,density=8800,frizz=14,seed=42"
    "HUMANOC_HAIR_B" "0.30" "b" "hair_b.glb";
  run
    [ hb_cli; "geometry"; "cuboid"; "--out"; "ground.glb";
      "--params"; "size=2.4:0.02:1.6"; "--center"; "0,-0.01,0" ]
