(* Bevy examples/window/multiple_windows.rs (MIT/Apache upstream) -> GLB parts.
   Upstream: torus GLTF viewed by two Camera3d in two
   windows, from (0,0,6) and (6,0,0), directional light
   (3,3,3). Replay: a box-ring torus stand-in rotates
   between two view panels (front view / side view).
   SCRIPTED REPLAY, not real interaction: see window_multiple_windows.humanoc
   header. Parts are GLB (AGENTS.md default, not OBJ)
   via hb_geometry (tools/hb_geometry.ml glue); run with cwd = this directory;
   generated .glb parts are gitignored, regenerated
   every render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;

let () =
  Hb_geometry.box_scene "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Hb_geometry.box_scene "first_window_view.glb" (-2.7, 0.5, 1.9) (2.4, 0.16, 2.6) 0.;
  Hb_geometry.box_scene "second_window_view.glb" (2.7, 0.5, 1.9) (2.4, 0.16, 2.6) 0.;
  Hb_geometry.box_scene "torus_top.glb" (0., 0., 2.5) (1.8, 0.45, 0.45) 0.;
  Hb_geometry.box_scene "torus_bottom.glb" (0., 0., 1.1) (1.8, 0.45, 0.45) 0.;
  Hb_geometry.box_scene "torus_left.glb" (-0.85, 0., 1.8) (0.45, 0.45, 1.8) 0.;
  Hb_geometry.box_scene "torus_right.glb" (0.85, 0., 1.8) (0.45, 0.45, 1.8) 0.;
  (* Similarity redo line6 (docs/SIMILARITY.md): caption plate +
     stroke label naming the mechanism (no-label cap), white neon
     on dark plate; each stroke segment is its own part. *)
  Hb_geometry.box_scene "caption_plate.glb" (0.000, -1.900, 0.320) (7.900, 0.160, 0.560) 0.;
  Stroke_scene.text "white" (-3.650, -2.020, 0.140) (0.3349, 0., 0.) (0., 0., 0.380) 0.035 "2 WINDOWS 1 TORUS";
  print_endline "window_multiple_windows: 7 glb parts written"
