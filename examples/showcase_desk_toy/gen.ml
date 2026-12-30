(* Bevy examples/showcase/desk_toy.rs semantic copy (MIT/Apache
   upstream): "Bevy logo as a desk toy using transparent windows!
   Now with Googly Eyes!" Upstream constants copied:
   BEVY_LOGO_RADIUS 128, BIRDS_EYES (17,72,r12) (70,41,r10)
   (94,-12,r8) in logo space, pupil_radius = 0.6*radius,
   highlight radius/offset = 0.3*radius, eye outline black
   radius+2 at y-1, sclera white, pupil srgb(0.2,0.2,0.2),
   highlight srgba(1,1,1,0.2), WINDOW_CLEAR_COLOR srgb(0.2,0.2,
   0.2), logo sprite branding/icon.png, instructions Text2d at
   y=-300. humanoc form: logo disc (r=2, /64 scale) extruded to
   a flattened 3D solid with wing/beak prisms (icon.png not
   vendored, parametric approximation), three googly eyes as
   outline/sclera/pupil/highlight solids on the front face,
   pupils on bones swinging (cursor-chasing pupil physics
   approximated). Parts are GLB via tools/hb_geometry.ml (hb_geometry), gitignored.
   EXCLUDED (registered): transparent/always-on-top window,
   click-through, drag-and-drop, instructions Text2d (UI/2D/
   window).
   BLOCKED: cursor tracking, pupil velocity physics, space/
   right-click window toggling -- no input/window runtime. *)
#use "../../tools/hb_geometry.ml";;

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

let write_mesh file m =
  let prefix =
    if Filename.check_suffix file ".glb"
    then Filename.chop_suffix file ".glb" else file in
  let pieces = List.rev m.pieces in
  split_registry := (prefix, List.length pieces) :: !split_registry;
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
  if count <= 1 then
    parts := (name, mat, r, g, b, bone) :: !parts
  else
    for i = count - 1 downto 0 do
      parts := (Printf.sprintf "%s_%03d" name i, mat, r, g, b, bone)
        :: !parts
    done

let project_header = {|
# Bevy examples/showcase/desk_toy.rs (MIT/Apache upstream),
# humanoc form: Bevy logo disc r=2 (BEVY_LOGO_RADIUS 128,
# /64) as a flattened 3D solid, wing/beak prisms, three
# googly eyes at logo-space (17,72,r12) (70,41,r10)
# (94,-12,r8) scaled /64: black outline r+2, white sclera,
# pupil 0.6r srgb 0.2 grey, highlight 0.3r. Pupils swing
# on bones (cursor chase approximated). Clear colour
# srgb(0.2,0.2,0.2) as background. gen.ml writes this
# file; GLB parts generated, gitignored.
# EXCLUDED: transparent/always-on-top window, click-
# through, drag-and-drop, instructions Text2d.
# BLOCKED: cursor tracking, pupil physics, window toggle.
# Regenerate: (cd examples/showcase_desk_toy && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/showcase_desk_toy/showcase_desk_toy.humanoc \
#     --out build/examples/showcase_desk_toy --fast --size 854x480 \
#     --frames 150 --fps 30 --render showcase_desk_toy.gif
|}

let () =
  let s = 1. /. 64. in
  let logo = new_mesh () in
  add_ellipsoid logo (0., 0., 0.) (2., 0.22, 2.);
  write_mesh "logo.glb" logo;
  part "logo" "plastic" (0.07, 0.08, 0.13) (Some "scene");
  let wing = new_mesh () in
  add_prism wing
    [ (-1.5, -0.9); (-0.2, 0.5); (0.9, 0.9); (0.4, -0.2); (-0.6, -1.2) ]
    (-0.3) (-0.2);
  write_mesh "wing.glb" wing;
  part "wing" "plastic" (0.3, 0.42, 0.62) (Some "scene");
  let beak = new_mesh () in
  add_prism beak [ (1.15, -0.55); (2.05, -0.95); (1.2, -1.25) ]
    (-0.3) (-0.18);
  write_mesh "beak.glb" beak;
  part "beak" "plastic" (0.95, 0.55, 0.15) (Some "scene");
  let eyes = [ (17., 72., 12.); (70., 41., 10.); (94., -12., 8.) ] in
  let bones = ref [] in
  List.iteri (fun k (ex, ez, er) ->
    let x = ex *. s and z = ez *. s and r = er *. s in
    let outline = new_mesh () in
    add_ellipsoid outline (x, -0.24, z -. s) (r +. 2. *. s, 0.1, r +. 2. *. s);
    let oname = Printf.sprintf "eye_outline_%d" k in
    write_mesh (oname ^ ".glb") outline;
    part oname "matte" (0.02, 0.02, 0.02) (Some "scene");
    let sclera = new_mesh () in
    add_ellipsoid sclera (x, -0.3, z) (r, 0.12, r);
    let sname = Printf.sprintf "eye_sclera_%d" k in
    write_mesh (sname ^ ".glb") sclera;
    part sname "ceramic" (1., 1., 1.) (Some "scene");
    let pupil = new_mesh () in
    add_ellipsoid pupil (x +. 0.35 *. r, -0.42, z -. 0.2 *. r)
      (0.6 *. r, 0.08, 0.6 *. r);
    add_ellipsoid pupil
      (x +. 0.35 *. r -. 0.3 *. r, -0.5, z -. 0.2 *. r +. 0.3 *. r)
      (0.3 *. r, 0.05, 0.3 *. r);
    let pname = Printf.sprintf "pupil_%d" k in
    write_mesh (pname ^ ".glb") pupil;
    part pname "matte" (0.2, 0.2, 0.2) (Some pname);
    bones := (pname, x, z) :: !bones) eyes;
  let oc = open_out (Filename.concat dir "showcase_desk_toy.humanoc") in
  let line fmt = Printf.fprintf oc (fmt ^^ "\n") in
  output_string oc
    (String.sub project_header 1 (String.length project_header - 1));
  line "schema=humanoc-project/1";
  line "character_id=609";
  line "topology=bevy-showcase-desk-toy/1";
  line "params_hash=showcase_desk_toy";
  line "height=1";
  line "rig=custom";
  line "ground=false";
  line "background=0.2,0.2,0.2";
  line "bone=scene:-:0,0,-1:0,0,0";
  List.iter (fun (name, x, z) ->
    line "bone=%s:scene:%.4g,-0.3,%.4g:%.4g,0.7,%.4g" name x z x z)
    (List.rev !bones);
  line "clip=googly";
  line "clipdecl=googly:5";
  List.iter (fun (name, _, _) ->
    line "clippose=googly:%s:0,-70,0:0,70,0" name) (List.rev !bones);
  line "camera=0.4,-7.5,0.5:0.2,0,0:45";
  line "light=area:0,-6,4:0,0,0:1,1,1:450:6,4";
  line "light=point:3,-4,3:1,1,1:250:0.1";
  List.iter (fun (name, mat, r, g, b, bone) ->
    match bone with
    | None -> line "part=%s:%s.glb:%s:%.4g,%.4g,%.4g" name name mat r g b
    | Some bn ->
        line "part=%s:%s.glb:%s:%.4g,%.4g,%.4g:%s" name name mat r g b bn)
    (List.rev !parts);
  close_out oc;
  Printf.printf "showcase_desk_toy: %d parts + humanoc written\n"
    (List.length !parts)
