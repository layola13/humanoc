(* Bevy examples/3d/mixed_lighting.rs -> GLB parts
   (MIT/Apache upstream, attribution retained). Upstream
   scene is models/MixedLightingExample/
   MixedLightingExample.gltf (local refs, read for node /
   material truth, not copied as an asset): Plane scale
   1.5535 (3.107x3.107, Floor baseColor 0.8 grey), Sphere
   scale 0.1322 at bevy (0,0.5233,0) (0.8 grey), sheen
   chair parts SheenChair_fabric (bbox x[-0.414,0.413]
   y[0.227,0.686] z[-0.277,0.294], Mango Velvet sheen
   colour (1,0.329,0.1)), SheenChair_wood (y[0.005,0.640]),
   SheenChair_metal (baseColor (0.28,0.26,0.23), rough
   0.3), SheenChair_label, Sun directional intensity 2049.
   Humanoc form: chair rebuilt procedurally inside the
   asset bbox (fabric cushions / wood legs+rails / metal
   sled base / label), plane and sphere exact. Bevy y-up
   -> bob z-up (x,y,z)->(x,-z,y): chair front (+z bevy)
   faces scene -y, sphere centre (0,0,0.5233) r=0.1322.
   Lightmaps / lighting modes are blocked / approximated
   in mixed_lighting.humanoc, not geometry.
   Default part format is GLB, not OBJ (AGENTS.md), via
   hb_geometry primitives via tools/hb_geometry.ml (hb_cli geometry); run with cwd = this directory
   (tools/humanoc.ml does that on every build/render);
   generated .glb parts are gitignored. One connected
   piece per part (bob verify): each solid its own part. *)
#use "../../tools/hb_geometry.ml";;

(* One connected piece per part (bob verify): every cushion /
   leg / rail is its own GLB part, hb_geometry primitive. *)
let () =
  let side_name sx = if sx < 0. then "l" else "r" in
  let end_name sy = if sy < 0. then "f" else "b" in
  (* Plane 3.107x3.107 (asset scale 1.5535 x 2). *)
  Hb_geometry.box_scene "plane.glb" (0., 0., -0.01)
    (3.107, 3.107, 0.02) 0.;
  (* Sphere r=0.1322 at the asset translation. *)
  Hb_geometry.sphere_scene "dynamic_sphere.glb" (0., 0., 0.5233)
    0.1322 40 28;
  (* Fabric cushions inside the asset fabric bbox. *)
  let tilt = 0.26 in
  let e2 = (0., sin tilt, cos tilt) in
  let e3 = (0., -.cos tilt, sin tilt) in
  Hb_geometry.box_scene "fabric_seat.glb" (0., 0., 0.38)
    (0.62, 0.52, 0.15) 0.;
  Hb_geometry.obox_scene "fabric_back.glb" (0., 0.20, 0.50)
    ((1., 0., 0.), e2, e3) (0.31, 0.22, 0.07);
  Hb_geometry.obox_scene "fabric_headrest.glb" (0., 0.26, 0.63)
    ((1., 0., 0.), e2, e3) (0.24, 0.08, 0.08);
  List.iter
    (fun sx ->
       Hb_geometry.box_scene
         ("fabric_arm_" ^ side_name sx ^ ".glb")
         (sx *. 0.35, -0.02, 0.55) (0.12, 0.56, 0.10) 0.)
    [ -1.; 1. ];
  (* Wood: splayed legs, side rails, arm supports, back
     posts, front rail (cylinder segments). *)
  List.iter
    (fun sx ->
       let s = side_name sx in
       List.iter
         (fun sy ->
            Hb_geometry.segment_scene
              ("wood_leg_" ^ s ^ end_name sy ^ ".glb")
              (sx *. 0.34, sy *. 0.25, 0.0)
              (sx *. 0.30, sy *. 0.21, 0.34) 0.028 12 1)
         [ -1.; 1. ];
       Hb_geometry.segment_scene ("wood_rail_" ^ s ^ ".glb")
         (sx *. 0.33, -0.24, 0.30) (sx *. 0.33, 0.24, 0.30)
         0.024 12 1;
       List.iter
         (fun sy ->
            Hb_geometry.segment_scene
              ("wood_arm_post_" ^ s ^ end_name sy ^ ".glb")
              (sx *. 0.35, sy *. 0.21, 0.30)
              (sx *. 0.35, sy *. 0.21, 0.52) 0.022 12 1)
         [ -1.; 1. ];
       Hb_geometry.segment_scene ("wood_back_post_" ^ s ^ ".glb")
         (sx *. 0.30, 0.24, 0.32) (sx *. 0.30, 0.34, 0.66)
         0.024 12 1)
    [ -1.; 1. ];
  Hb_geometry.segment_scene "wood_rail_front.glb"
    (-0.33, -0.24, 0.30) (0.33, -0.24, 0.30) 0.024 12 1;
  (* Metal sled base: two side rails + two crossbars. *)
  List.iter
    (fun sx ->
       Hb_geometry.segment_scene
         ("metal_rail_" ^ side_name sx ^ ".glb")
         (sx *. 0.34, -0.28, 0.025) (sx *. 0.34, 0.28, 0.025)
         0.016 12 1)
    [ -1.; 1. ];
  List.iter
    (fun sy ->
       Hb_geometry.segment_scene
         ("metal_cross_" ^ end_name sy ^ ".glb")
         (-0.34, sy *. 0.28, 0.025) (0.34, sy *. 0.28, 0.025)
         0.016 12 1)
    [ -1.; 1. ];
  (* Label plate on the back of the backrest. *)
  Hb_geometry.obox_scene "chair_label.glb" (0., 0.30, 0.52)
    ((1., 0., 0.), e2, e3) (0.09, 0.06, 0.012);
  print_endline "mixed_lighting: 25 glb parts written"
