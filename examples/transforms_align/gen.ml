(* Bevy examples/transforms/align.rs semantic copy
   (MIT/Apache upstream): Transform::align demo -- a ship
   (models/ship/craft_speederD.gltf) whose local -Z (bright
   red gizmo arrow, 1.5) is aligned exactly to a random
   primary target direction (white arrow, 1.5) and whose
   local X (dark red arrow) is aligned as closely as
   possible to a random secondary direction (gray arrow);
   R re-rolls targets (ChaCha8 seed 19878367467712), T
   smooth-nudges the ship to the target, mouse drag orbits
   the camera, H toggles instructions. Plane3d 100x100
   srgb(0.3,0.5,0.3) at y=-2, PointLight shadow-mapped at
   (4,7,-4), Camera3d (3,2.5,4) -> origin.
   humanoc form: the align math is really computed below
   (aligned_by(NEG_Z, first, X, second): R*Z = -first,
   R*X = component of second orthogonal to R*Z,
   normalised, R*Y = R*Z x R*X) and baked into a procedural
   speeder stand-in (hull/wing/canopy oriented boxes);
   gizmo arrows become thin box parts (white/gray targets
   1.5 long, ship -Z bright red / X dark red 1.3 long so
   both coincident primary arrows stay visible).
   BLOCKED / approximation (registered, not faked):
   craft_speederD.gltf asset (external glTF) -> procedural
   stand-in, not the asset; seeded ChaCha8 Dir3 sequence
   not reproduced -- deterministic representative target
   axes first=norm(0.55,0.45,-0.70),
   second=norm(-0.75,0.35,-0.20) (bevy frame); R/T/H keys,
   mouse camera orbit and smooth_nudge animation are
   interactive/static-project blocked, the aligned end
   pose is baked; instructions Text UI excluded; point
   power is bob watts tuned for this scale, shadow maps
   are bob path tracing's own soft shadows.
   Bevy y-up -> bob z-up (x,y,z)->(x,-z,y) applied to every
   vertex/normal below; camera/light in the .humanoc.
   Default part format is GLB via hb_geometry (tools/hb_geometry.ml glue); run with
   cwd = this directory; generated .glb are gitignored. *)
#use "../../tools/hb_geometry.ml";;

(* Align math (bevy frame) stays here; every mesh is
   hb_geometry's cuboid placed by --basis / box_scene. *)
type vec = float * float * float

let add (a, b, c) (d, e, f) : vec = (a +. d, b +. e, c +. f)
let sub (a, b, c) (d, e, f) : vec = (a -. d, b -. e, c -. f)
let scale s (a, b, c) : vec = (s *. a, s *. b, s *. c)
let dot (a, b, c) (d, e, f) = a *. d +. b *. e +. c *. f
let cross (a, b, c) (d, e, f) : vec =
  (b *. f -. c *. e, c *. d -. a *. f, a *. e -. b *. d)
let norm v =
  let l = sqrt (dot v v) in
  if l < 1e-12 then failwith "degenerate axis" else scale (1. /. l) v

(* Thin arrow shaft from origin along [dir], bevy frame:
   an oriented box whose local +Z is the arrow direction. *)
let write_arrow path dir len thick =
  let d = norm dir in
  let seed =
    if abs_float (dot d (0., 1., 0.)) > 0.9 then (1., 0., 0.)
    else (0., 1., 0.)
  in
  let u = norm (cross seed d) in
  let v = cross d u in
  Hb_geometry.obox_bevy path (scale (len /. 2.) d) (u, v, d)
    (thick, thick, len /. 2.)

let () =
  (* deterministic representative targets (see header) *)
  let first = norm (0.55, 0.45, -0.70) in
  let second = norm (-0.75, 0.35, -0.20) in
  (* aligned_by(NEG_Z, first, X, second) *)
  let rz = scale (-1.) first in
  let rx = norm (sub second (scale (dot second rz) rz)) in
  let ry = cross rz rx in
  let basis = (rx, ry, rz) in
  let local (x, y, z) =
    add (scale x rx) (add (scale y ry) (scale z rz))
  in
  (* ship stand-in: nose toward local -Z (= first) *)
  Hb_geometry.obox_bevy "ship_hull.glb" (0., 0., 0.) basis
    (0.32, 0.16, 0.85);
  Hb_geometry.obox_bevy "ship_wing.glb" (local (0., -0.02, 0.62)) basis
    (0.78, 0.04, 0.26);
  Hb_geometry.obox_bevy "ship_canopy.glb" (local (0., 0.20, -0.15)) basis
    (0.18, 0.10, 0.32);
  (* target arrows (white primary, gray secondary) *)
  write_arrow "axis_primary.glb" first 1.5 0.022;
  write_arrow "axis_secondary.glb" second 1.5 0.022;
  (* ship axes: -Z bright red (coincides with primary),
     X dark red; shorter/thicker so both stay visible *)
  write_arrow "axis_ship_z.glb" first 1.3 0.034;
  write_arrow "axis_ship_x.glb" rx 1.3 0.034;
  (* Plane3d 100x100 at bevy y=-2 -> scene z=-2 *)
  Hb_geometry.box_scene "plane.glb" (0., 0., -2.01) (100., 100., 0.02) 0.;
  print_endline "transforms_align: 8 glb parts written"
