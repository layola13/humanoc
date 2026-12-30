(* Bevy examples/camera/pan_orbit_camera_custom_input_plugin.rs
   -> GLB parts (MIT/Apache upstream, attribution retained).
   Upstream this file is a shared module, not a standalone
   scene: CustomInputPlugin maps mouse input to
   PanOrbitCamera motions for the minimal / CAD / ortho
   examples (mapping table + blocked surface in the .humanoc).
   The host scene rendered here is the minimal example's: one
   external PlaneEngine glTF at the origin under a
   PanOrbitCamera at Bevy (0,0,1); that asset is not in this
   repo (blocked), so the subject is the same procedural
   radial-engine stand-in as pan_orbit_camera_minimal (9
   cylinders around a hub, axis along bob Y, front facing the
   camera at bob (0,-1,0), radius 0.34), plus a small neon
   sphere marking the picking anchor point the plugin computes
   from the pointer hit (anchor.glb, on the upper-right
   cylinder head). Bevy y-up -> bob z-up: (x,y,z)->(x,-z,y);
   parts below are already in scene Z-up coordinates. Default
   part format is GLB, not OBJ (AGENTS.md), via hb_geometry primitives via tools/hb_geometry.ml (hb_cli geometry);
   run with cwd = this directory (tools/humanoc.ml does that
   on every build/render); generated .glb parts are
   gitignored. *)
#use "../../tools/hb_geometry.ml";;

(* capped cylinder a->b: hb_geometry tube-round *)
let cyl out a b r seg =
  Hb_geometry.tube_round_scene out [ a; b ] [ r; r ] seg

let pi = 4.0 *. atan 1.0
type vec = float * float * float
let add (a, b, c) (d, e, f) : vec = (a +. d, b +. e, c +. f)
let mul s (a, b, c) : vec = (s *. a, s *. b, s *. c)
let fmt f = Printf.sprintf "%.9g" f

(* radial engine pieces, centre c, overall radius r, front
   toward -Y: 9 cylinders + 9 heads (dark), hub + front cap +
   outer ring (steel), each piece its own GLB part,
   hb_geometry primitives *)
let engine c r =
  for i = 0 to 8 do
    let a = 2. *. pi *. float i /. 9. +. pi /. 2. in
    let d = (cos a, 0., sin a) in
    cyl (Printf.sprintf "cyl_%d.glb" i)
      (add c (mul (0.30 *. r) d)) (add c (mul (0.88 *. r) d))
      (0.14 *. r) 10;
    let tangent = (-. sin a, 0., cos a) in
    Hb_geometry.obox_scene (Printf.sprintf "head_%d.glb" i)
      (add c (mul (0.92 *. r) d))
      (d, (0., 1., 0.), tangent) (0.10 *. r, 0.13 *. r, 0.16 *. r)
  done;
  cyl "hub.glb"
    (add c (0., -0.20 *. r, 0.)) (add c (0., 0.20 *. r, 0.))
    (0.36 *. r) 24;
  cyl "cap.glb"
    (add c (0., -0.34 *. r, 0.)) (add c (0., -0.18 *. r, 0.))
    (0.15 *. r) 16;
  (* annulus ring in the XZ plane, y in [0.05r, 0.15r]:
     hb_geometry annulus extrusion, depth along scene Y *)
  let (cx, cy, cz) = c in
  Hb_geometry.geometry "extrusion" "ring.glb"
    (Some
       (Printf.sprintf
          "profile=annulus,inner_radius=%s,outer_radius=%s,resolution=36,half_depth=%s"
          (fmt (0.96 *. r)) (fmt (1.02 *. r)) (fmt (0.05 *. r))))
    (Hb_geometry.to_bevy (cx, cy +. 0.10 *. r, cz))
    (Hb_geometry.basis_arg
       ((-1., 0., 0.), (0., 1., 0.), (0., 0., -1.)))


let () =
  engine (0., 0., 0.) 0.34;
  (* anchor marker on head_1: angle pi/2+2pi/9, radius
     0.92*0.34, front y *)
  let a = pi /. 2. +. 2. *. pi /. 9. in
  Hb_geometry.sphere_scene "anchor.glb"
    (0.313 *. cos a, -0.055, 0.313 *. sin a) 0.028 18 12;
  print_endline
    "pan_orbit_camera_custom_input_plugin: 22 glb parts written"
