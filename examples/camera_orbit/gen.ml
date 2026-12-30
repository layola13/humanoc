(* Bevy examples/camera/camera_orbit.rs -> GLB parts (MIT/Apache
   upstream). Semantics copied: Plane3d 5x5 srgb(0.3,0.5,0.3) on
   y=0 (cull_mode None upstream; here a 0.02-thick closed solid so
   bob sees it from beneath too), Cuboid::default() 1x1x1
   srgb(0.8,0.7,0.6) at Bevy (1.5,0.51,1.5), lowered 0.01 to rest on the plane (bob verify fail-closes on the 0.01 gap warning); PointLight Bevy
   (3,8,5) and the orbiting camera live in camera_orbit.humanoc.
   Bevy y-up -> bob z-up: (x,y,z)->(x,-z,y), so centres below are
   scene Z-up (cube at scene (1.5,-1.5,0.51)).
   Default part format is GLB, not OBJ (AGENTS.md), via
   tools/hb_geometry.ml (hb_geometry cuboid); run with cwd = this directory
   (tools/humanoc.ml does that on every build/render);
   generated .glb parts are gitignored and regenerated each run. *)
#use "../../tools/hb_geometry.ml";;

let () =
  Hb_geometry.box_scene "plane.glb" (0., 0., -0.01) (5., 5., 0.02) 0.;
  Hb_geometry.box_scene "cube.glb" (1.5, -1.5, 0.5) (1., 1., 1.) 0.;
  print_endline "camera_orbit: 2 glb parts written"
