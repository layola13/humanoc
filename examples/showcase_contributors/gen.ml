(* Bevy examples/showcase/contributors.rs semantic copy
   (MIT/Apache upstream): "Displays each contributor as a bouncy
   bevy-ball!" Upstream constants copied: GRAVITY 9.821*100,
   SPRITE_SIZE 75, SELECTED hsl(0,0.9,0.7) / DESELECTED
   hsla(0,0.3,0.2,0.92) with per-name hue, SELECTED_Z_OFFSET 100,
   SHOWCASE_TIMER_SECS 3, spawn x -400..400 y 0..400, vx dir*500,
   rotation -dir*5, bounce height 0.4..1.0 of (window_h-150),
   sprite branding/icon.png, fallback list ["Carter Anderson",
   "And Many More"] cycled to 1000. humanoc form: 24 bevy-balls
   (spheres d=0.75, /100 scale, arena 12.8x7.2) with seeded
   positions/hues, one selected bright ball in front, each ball
   on a long-arm bone swinging (bounce approximation; no
   translation/gravity surface, all swings share clip phase).
   Parts are GLB via tools/hb_geometry.ml (hb_geometry), gitignored.
   EXCLUDED (registered): "Contributor showcase" Text UI with
   name/commit count, icon.png sprite texture (2D).
   BLOCKED: git-log contributor list, gravity/collision/selection
   runtime, sprite flip/rotation -- frozen seeded frame. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;

let dir = Filename.dirname Sys.argv.(0)

(* Geometry via hb_geometry (hb_cli geometry): each primitive
   added to a mesh is recorded as a piece spec (centre/size in
   scene Z-up coords) and write_mesh generates it with the
   matching hb_geometry builder -- cuboid / ellipsoid
   (sphere-uv under scale) / cylinder / polygon prism
   (extrusion profile=polygon). bob verify requires pieces = 1
   per part, so multi-piece meshes split into <prefix>_NNN.glb
   parts; part() below expands the registration to match
   (split_registry). No mesh data is generated in OCaml. *)
type vec = float * float * float
type piece =
  | Box of vec * vec
  | Ellipsoid of vec * vec
  | Cylinder of vec * float * float
  | Prism of (float * float) list * float * float
type mesh = { mutable pieces : piece list }

let new_mesh () = { pieces = [] }
let add_piece m p = m.pieces <- p :: m.pieces
let add_box m centre size = add_piece m (Box (centre, size))
let add_ellipsoid m centre radii =
  add_piece m (Ellipsoid (centre, radii))
let add_cylinder m centre r h = add_piece m (Cylinder (centre, r, h))
let add_prism m pts y0 y1 = add_piece m (Prism (pts, y0, y1))

let split_registry : (string * int) list ref = ref []

let write_piece path = function
  | Box (centre, size) -> Hb_geometry.box_scene path centre size 0.
  | Ellipsoid (centre, radii) ->
      Hb_geometry.ellipsoid_scene path centre radii 20 14
  | Cylinder (centre, r, h) ->
      Hb_geometry.cylinder_scene path centre r h 24
  | Prism (pts, y0, y1) -> Hb_geometry.prism_scene path pts y0 y1

(* Remove <prefix>_NNN.glb with NNN >= keep: numbering from an
   older gen (different part count) must not linger and get staged
   beside the extract, masking a missing/renumbered part. *)
let remove_stale_split prefix keep =
  let pre = prefix ^ "_" in
  Array.iter (fun f ->
    if String.length f > String.length pre + 4
       && String.sub f 0 (String.length pre) = pre
       && Filename.check_suffix f ".glb" then begin
      let num =
        String.sub f (String.length pre)
          (String.length f - String.length pre - 4) in
      match int_of_string_opt num with
      | Some i when i >= keep ->
          Sys.remove (Filename.concat dir f)
      | _ -> ()
    end) (Sys.readdir dir)

let write_mesh file m =
  let prefix =
    if Filename.check_suffix file ".glb"
    then Filename.chop_suffix file ".glb" else file in
  let pieces = List.rev m.pieces in
  if pieces = [] then
    failwith ("write_mesh " ^ file
              ^ ": empty mesh would register a part with no GLB");
  split_registry := (prefix, List.length pieces) :: !split_registry;
  (* A split mesh owns only <prefix>_NNN.glb; drop a stale unsplit
     <prefix>.glb from an older gen so staging copies exactly the
     referenced parts (no masked missing/renumbered GLB). *)
  if List.length pieces > 1 then begin
    let stale = Filename.concat dir file in
    if Sys.file_exists stale then Sys.remove stale
  end;
  remove_stale_split prefix (List.length pieces);
  List.iteri (fun i piece ->
    let name =
      if List.length pieces = 1 then file
      else Printf.sprintf "%s_%03d.glb" prefix i in
    write_piece (Filename.concat dir name) piece) pieces

(* ---- project assembly ---- *)
let parts = ref []
let part name mat (r, g, b) bone =
  let count =
    try List.assoc name !split_registry with Not_found -> 1 in
  if count = 0 then
    failwith ("part " ^ name ^ ": zero pieces, no GLB generated");
  if count = 1 then
    parts := (name, mat, r, g, b, bone) :: !parts
  else
    for i = count - 1 downto 0 do
      parts := (Printf.sprintf "%s_%03d" name i, mat, r, g, b, bone)
        :: !parts
    done

let hsl h s l =
  let h = mod_float h 360. /. 60. in
  let c = (1. -. abs_float (2. *. l -. 1.)) *. s in
  let x = c *. (1. -. abs_float (mod_float h 2. -. 1.)) in
  let m = l -. c /. 2. in
  let (r, g, b) =
    if h < 1. then (c, x, 0.) else if h < 2. then (x, c, 0.)
    else if h < 3. then (0., c, x) else if h < 4. then (0., x, c)
    else if h < 5. then (x, 0., c) else (c, 0., x) in
  (r +. m, g +. m, b +. m)

(* Deterministic splitmix64 stream (bloom_3d / decal precedent),
   seeded 10223163. OCaml Random draws are version-dependent: gen.ml run
   under another OCaml rewrote the .humanoc with different values
   and broke Extract equivalence against main.rt. This explicit
   stream is identical on every OCaml; main.rt freezes its draws
   (%.4g) in the same order. *)
let rng_state = ref 10223163L
let rand01 () =
  let open Int64 in
  rng_state := add !rng_state 0x9E3779B97F4A7C15L;
  let h = ref !rng_state in
  h := mul (logxor !h (shift_right_logical !h 30)) 0xBF58476D1CE4E5B9L;
  h := mul (logxor !h (shift_right_logical !h 27)) 0x94D049BB133111EBL;
  h := logxor !h (shift_right_logical !h 31);
  float_of_int (to_int (logand !h 0xffffffL)) /. 16777216.
let rand_float bound = bound *. rand01 ()
let rand_int bound = int_of_float (float bound *. rand01 ())

let project_header = {|
# Bevy examples/showcase/contributors.rs (MIT/Apache
# upstream), humanoc form: 24 bouncy bevy-balls d=0.75
# (SPRITE_SIZE 75, /100) in a 12.8x7.2 arena, seeded
# positions, per-ball hue, deselected hsl(h,0.3,0.2), one
# selected hsl(h,0.9,0.7) ball in front (z-offset 100
# upstream). Long-arm bone swings approximate the bounce
# (GRAVITY 982.1 upstream; no translation surface).
# gen.ml writes this file; GLB parts generated, gitignored.
# EXCLUDED: contributor name/commit Text UI, icon sprite.
# BLOCKED: git-log list, gravity/collision/selection
# runtime (3 s showcase timer), sprite flip/rotation.
# Regenerate: (cd examples/showcase_contributors && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/showcase_contributors/showcase_contributors.humanoc \
#     --out build/examples/showcase_contributors --fast --size 854x480 \
#     --frames 150 --fps 30 --render showcase_contributors.gif
|}

let () =
  let nballs = 24 in
  let bones = ref [] in
  for k = 0 to nballs - 1 do
    let x = -5.6 +. rand_float 11.2 in
    let z = -2.6 +. rand_float 5.4 in
    let hue = rand_float 360. in
    let selected = k = 0 in
    let y = if selected then -0.7 else rand_float 0.8 -. 0.4 in
    let name = Printf.sprintf "ball_%02d" k in
    let m = new_mesh () in
    add_ellipsoid m (x, y, z) (0.375, 0.375, 0.375);
    (* bevy-ball beak nub so the sphere reads as the logo bird *)
    add_ellipsoid m (x +. 0.34, y -. 0.1, z +. 0.08) (0.16, 0.12, 0.1);
    write_mesh (name ^ ".glb") m;
    let color =
      if selected then hsl hue 0.9 0.7 else hsl hue 0.3 0.2 in
    part name "matte" color (Some name);
    let amp = 4. +. rand_float 5. in
    let amp = if k mod 2 = 0 then amp else -.amp in
    bones := (name, x, z, amp) :: !bones
  done;
  let label name mat (r, g, b) bone (x, y, z) s str =
    let before = Stroke_scene.count () in
    Stroke_scene.text name (x, y, z) (s, 0., 0.) (0., 0., s)
      (s *. 0.16) str;
    for i = before + 1 to Stroke_scene.count () do
      part (Printf.sprintf "%s_%d" name i) mat (r, g, b) bone
    done in
  label "lbl" "matte" (0.9, 0.9, 0.9) (Some "scene")
    (-2.1, -0.5, -2.95) 0.22 "CARTER ANDERSON";
  let oc = open_out (Filename.concat dir
    "showcase_contributors.humanoc") in
  let line fmt = Printf.fprintf oc (fmt ^^ "\n") in
  output_string oc
    (String.sub project_header 1 (String.length project_header - 1));
  line "schema=humanoc-project/1";
  line "character_id=608";
  line "topology=bevy-showcase-contributors/1";
  line "params_hash=showcase_contributors";
  line "height=1";
  line "rig=custom";
  line "ground=false";
  line "background=0.169,0.173,0.184:1.4";
  line "bone=scene:-:0,0,-1:0,0,0";
  List.iter (fun (name, x, z, _) ->
    line "bone=%s:scene:%.4g,0,%.4g:%.4g,1,%.4g"
      name (x +. 8.) z (x +. 8.) z) (List.rev !bones);
  line "clip=bounce";
  line "clipdecl=bounce:5";
  List.iter (fun (name, _, _, amp) ->
    line "clippose=bounce:%s:0,%.4g,0:0,%.4g,0" name (-.amp) amp)
    (List.rev !bones);
  line "camera=0,-8.6,0.4:0,0,0.2:45";
  line "light=area:0,-7,1.5:0,0,0:1,1,1:1400:10,6";
  line "light=point:-4,-5,4:1,1,1:200:0.1";
  List.iter (fun (name, mat, r, g, b, bone) ->
    match bone with
    | None -> line "part=%s:%s.glb:%s:%.4g,%.4g,%.4g" name name mat r g b
    | Some bn ->
        line "part=%s:%s.glb:%s:%.4g,%.4g,%.4g:%s" name name mat r g b bn)
    (List.rev !parts);
  close_out oc;
  Printf.printf "showcase_contributors: %d parts + humanoc written\n"
    (List.length !parts)
