(* Bevy examples/window/screenshot.rs (MIT/Apache upstream) -> GLB parts.
   Upstream 3D scene: Plane3d 5x5 srgb(0.3,0.5,0.3),
   Cuboid 1x1x1 srgb(0.8,0.7,0.6) at y=0.5, PointLight
   (4,8,4), Camera3d (-2,2.5,5); Space spawns Screenshot
   saved to screenshot-N.png, Progress cursor while
   Capturing. Replay: that scene, shutter frame panel
   swings across = capture instant, counter tiles tick.
   SCRIPTED REPLAY, not real interaction: see window_screenshot.humanoc
   header. Parts are GLB (AGENTS.md default, not OBJ)
   via hb_geometry (tools/hb_geometry.ml glue); run with cwd = this directory;
   generated .glb parts are gitignored, regenerated
   every render. *)
#use "../../tools/hb_geometry.ml";;

let () =
  Hb_geometry.box_scene "plane.glb" (0., 0., -0.01) (5., 5., 0.02) 0.;
  Hb_geometry.box_scene "cube.glb" (0., 0., 0.5) (1., 1., 1.) 0.;
  Hb_geometry.box_scene "shutter_frame.glb" (0., 0.5, 2.3) (3.6, 0.16, 2.2) 0.;
  Hb_geometry.box_scene "shot_counter_0.glb" (-1.6, 0., 0.755161852469) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "shot_counter_1.glb" (0., 0., 0.755161852469) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "shot_counter_2.glb" (1.6, 0., 0.755161852469) (0.85, 0.22, 0.85) 0.;
  print_endline "window_screenshot: 6 glb parts written"
