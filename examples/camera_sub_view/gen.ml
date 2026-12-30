(* Bevy examples/3d/camera_sub_view.rs -> GLB parts
   (MIT/Apache upstream, attribution retained). Semantics
   copied: Plane3d 5x5 srgb(0.3,0.5,0.3); Cuboid 1x1x1
   srgb(0.8,0.7,0.6) at bevy (0,0.5,0); the eight
   SubCameraView cameras / viewports live in / are
   registered blocked in camera_sub_view.humanoc (the
   project form has exactly one camera). Bevy y-up -> bob
   z-up (x,y,z)->(x,-z,y): plane is a thin box centred
   (0,0,-0.01) size (5,5,0.02), cube centred (0,0,0.5).
   Default part format is GLB, not OBJ (AGENTS.md), via
   tools/hb_geometry.ml (hb_geometry cuboid); run with cwd = this directory
   (tools/humanoc.ml does that on every build/render);
   generated .glb parts are gitignored. *)
#use "../../tools/hb_geometry.ml";;

let () =
  Hb_geometry.box_scene "plane.glb" (0., 0., -0.01) (5., 5., 0.02) 0.;
  Hb_geometry.box_scene "cube.glb" (0., 0., 0.5) (1., 1., 1.) 0.;
  print_endline "camera_sub_view: 2 glb parts written"
