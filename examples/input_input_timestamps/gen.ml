(* Bevy examples/input/input_timestamps.rs (MIT/Apache upstream) -> GLB parts.
   Upstream prints the recorded timestamp of KeyboardInput,
   MouseButtonInput, MouseMotion and MouseWheel messages.
   Replay: four timeline bars slide in x; tick tiles mark
   recorded instants along each stream.
   SCRIPTED REPLAY, not real interaction: see input_input_timestamps.humanoc
   header. Parts are GLB (AGENTS.md default, not OBJ)
   via hb_geometry (tools/hb_geometry.ml -> hb_cli geometry); run with cwd = this directory;
   generated .glb parts are gitignored, regenerated
   every render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;

let () =
  Hb_geometry.box_scene "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Hb_geometry.box_scene "keyboard_timeline.glb" (0., 0., 2.9) (4.4, 0.22, 0.34) 0.;
  Hb_geometry.box_scene "mouse_button_timeline.glb" (0., 0., 2.3) (4.4, 0.22, 0.34) 0.;
  Hb_geometry.box_scene "mouse_motion_timeline.glb" (0., 0., 1.7) (4.4, 0.22, 0.34) 0.;
  Hb_geometry.box_scene "mouse_wheel_timeline.glb" (0., 0., 1.1) (4.4, 0.22, 0.34) 0.;
  Hb_geometry.box_scene "tick_a.glb" (-1.8, 0., 0.8592245605) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "tick_b.glb" (0., 0., 0.8592245605) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "tick_c.glb" (1.8, 0., 0.8592245605) (0.85, 0.22, 0.85) 0.;
  (* Similarity redo (docs/SIMILARITY.md input B, line5): stroke
     semantic labels naming every part/mechanism + caption,
     breaking the unlabeled-block cap; dark on bright parts,
     white neon else. Each stroke segment is its own part. *)
  Stroke_scene.text "dark" (-0.800, -0.450, 2.780) (0.158, 0., 0.) (0., 0., 0.240) 0.035 "KEYBOARD";
  Stroke_scene.text "dark" (-1.111, -0.450, 2.180) (0.145, 0., 0.) (0., 0., 0.220) 0.035 "MOUSE BUTTON";
  Stroke_scene.text "dark" (-1.111, -0.450, 1.580) (0.145, 0., 0.) (0., 0., 0.220) 0.035 "MOUSE MOTION";
  Stroke_scene.text "white" (-1.016, -0.450, 0.980) (0.145, 0., 0.) (0., 0., 0.220) 0.035 "MOUSE WHEEL";
  Stroke_scene.text "dark" (-1.997, -0.450, 0.580) (0.172, 0., 0.) (0., 0., 0.260) 0.035 "T0";
  Stroke_scene.text "dark" (-0.197, -0.450, 0.580) (0.172, 0., 0.) (0., 0., 0.260) 0.035 "T1";
  Stroke_scene.text "dark" (1.603, -0.450, 0.580) (0.172, 0., 0.) (0., 0., 0.260) 0.035 "T2";
  Stroke_scene.text "white" (-2.165, -1.550, 0.020) (0.211, 0., 0.) (0., 0., 0.320) 0.035 "INPUT TIMESTAMPS";
  Printf.printf "input_input_timestamps: %d glb parts written\n" (8 + Stroke_scene.count ())
