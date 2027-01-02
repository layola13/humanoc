(* Bevy examples/camera/free_camera_controller.rs -> GLB parts
   (MIT/Apache upstream). Semantics copied: Plane3d 10x10 white
   floor (plus its flipped underside at Bevy y=-0.01), Sphere
   r=0.5 BLUE_700 at Bevy (3,1.5,0), wall Cuboid 0.2x4x3 white
   at Bevy (-3,2,0), Cuboid 1x1x1 BLUE_700 at Bevy (-4.2,0.5,0)
   behind the wall, Cuboid 1x1x1 RED_950 at Bevy (3,-2,0)
   rotated Euler YXZEx (pi/4,pi/4,0) under the floor. Lights
   and the FreeCamera live in free_camera_controller.humanoc.
   Bevy y-up -> bob z-up: (x,y,z)->(x,-z,y); geometry below is
   scene Z-up directly (centre/size mapped by the same rule).
   The floor gets 0.02 thickness so bob sees a closed solid
   from above and below, covering the upstream underside copy.
   Default part format is GLB, not OBJ (AGENTS.md), via
   hb_geometry (tools/hb_geometry.ml -> hb_cli geometry
   cuboid/sphere-uv); run with cwd = this directory
   (tools/humanoc.ml does that on every build/render);
   generated .glb parts are gitignored and regenerated each run. *)
#use "../../tools/hb_geometry.ml";;

let pi = 4.0 *. atan 1.0

let () =
  Hb_geometry.box_scene "floor.glb" (0., 0., -0.01) (10., 10., 0.02) 0.;
  Hb_geometry.sphere_scene "ball.glb" (3., 0., 1.5) 0.5 32 20;
  Hb_geometry.box_scene "wall.glb" (-3., 0., 2.) (0.2, 3., 4.) 0.;
  Hb_geometry.box_scene "cube_behind.glb" (-4.2, 0., 0.5) (1., 1., 1.) 0.;
  (* Rotated cube: Bevy Euler YXZEx (yaw pi/4 about Y, then
     pitch pi/4 about X, extrinsic), R = Ry(yaw) * Rx(pitch).
     Stated as the orthonormal basis columns R*e_i in bevy
     coords; the mesh is hb_geometry's cuboid under --basis. *)
  let yaw = pi /. 4. and pitch = pi /. 4. in
  let cyaw = cos yaw and syaw = sin yaw in
  let cpit = cos pitch and spit = sin pitch in
  let basis =
    ( (cyaw, 0., -.syaw),
      (spit *. syaw, cpit, spit *. cyaw),
      (cpit *. syaw, -.spit, cpit *. cyaw) ) in
  Hb_geometry.obox_bevy "cube_under.glb" (3., -2., 0.) basis
    (0.5, 0.5, 0.5);
  print_endline "free_camera_controller: 5 glb parts written"
