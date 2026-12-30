(* Bevy examples/input/mouse_input_events.rs (MIT/Apache upstream) -> GLB parts.
   Upstream prints MouseButtonInput, MouseMotion,
   CursorMoved, MouseWheel and (macOS-only) Pinch/Rotation/
   DoubleTap gestures. Replay: seven stream bars slide in
   x; the three gesture bars are dimmer = platform-gated.
   SCRIPTED REPLAY, not real interaction: see input_mouse_input_events.humanoc
   header. Parts are GLB (AGENTS.md default, not OBJ)
   via hb_geometry (tools/hb_geometry.ml -> hb_cli geometry); run with cwd = this directory;
   generated .glb parts are gitignored, regenerated
   every render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;

let () =
  Hb_geometry.box_scene "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Hb_geometry.box_scene "mouse_button_input.glb" (0., 0., 3.1) (3.4, 0.22, 0.34) 0.;
  Hb_geometry.box_scene "mouse_motion.glb" (0., 0., 2.65) (3.4, 0.22, 0.34) 0.;
  Hb_geometry.box_scene "cursor_moved.glb" (0., 0., 2.2) (3.4, 0.22, 0.34) 0.;
  Hb_geometry.box_scene "mouse_wheel.glb" (0., 0., 1.75) (3.4, 0.22, 0.34) 0.;
  Hb_geometry.box_scene "pinch_gesture.glb" (0., 0., 1.3) (3.4, 0.22, 0.34) 0.;
  Hb_geometry.box_scene "rotation_gesture.glb" (0., 0., 0.85) (3.4, 0.22, 0.34) 0.;
  Hb_geometry.box_scene "double_tap_gesture.glb" (0., 0., 0.537817402247) (3.4, 0.22, 0.34) 0.;
  (* Similarity redo (docs/SIMILARITY.md input B, line5): stroke
     semantic labels naming every part/mechanism + caption,
     breaking the unlabeled-block cap; dark on bright parts,
     white neon else. Each stroke segment is its own part. *)
  Stroke_scene.text "dark" (-0.644, -0.450, 2.970) (0.172, 0., 0.) (0., 0., 0.260) 0.035 "BUTTON";
  Stroke_scene.text "dark" (-0.644, -0.450, 2.520) (0.172, 0., 0.) (0., 0., 0.260) 0.035 "MOTION";
  Stroke_scene.text "dark" (-0.644, -0.450, 2.070) (0.172, 0., 0.) (0., 0., 0.260) 0.035 "CURSOR";
  Stroke_scene.text "dark" (-0.532, -0.450, 1.620) (0.172, 0., 0.) (0., 0., 0.260) 0.035 "WHEEL";
  Stroke_scene.text "white" (-0.532, -0.450, 1.170) (0.172, 0., 0.) (0., 0., 0.260) 0.035 "PINCH";
  Stroke_scene.text "white" (-0.644, -0.450, 0.720) (0.172, 0., 0.) (0., 0., 0.260) 0.035 "ROTATE";
  Stroke_scene.text "white" (-0.532, -0.450, 0.410) (0.172, 0., 0.) (0., 0., 0.260) 0.035 "2 TAP";
  Stroke_scene.text "white" (-1.616, -1.550, 0.020) (0.211, 0., 0.) (0., 0., 0.320) 0.035 "MOUSE EVENTS";
  Printf.printf "input_mouse_input_events: %d glb parts written\n" (8 + Stroke_scene.count ())
