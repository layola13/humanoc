(* Bevy examples/input/touch_input_events.rs (MIT/Apache upstream) -> GLB parts.
   Upstream prints every TouchInput message (phase, id,
   position). Replay: touch-event tiles stream in x with
   phase colour state: Started green, Moved cyan,
   Ended grey, Canceled red.
   SCRIPTED REPLAY, not real interaction: see input_touch_input_events.humanoc
   header. Parts are GLB (AGENTS.md default, not OBJ)
   via hb_geometry (tools/hb_geometry.ml -> hb_cli geometry); run with cwd = this directory;
   generated .glb parts are gitignored, regenerated
   every render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;

let () =
  Hb_geometry.box_scene "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Hb_geometry.box_scene "touch_started.glb" (-2.6, 0., 1.8) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "touch_moved.glb" (-1.3, 0., 1.8) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "touch_moved_2.glb" (0., 0., 1.8) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "touch_ended.glb" (1.3, 0., 1.8) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "touch_canceled.glb" (2.6, 0., 1.8) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "message_reader.glb" (0., 0., 0.7) (4., 0.22, 0.34) 0.;
  (* Similarity redo (docs/SIMILARITY.md input B, line5): stroke
     semantic labels naming every part/mechanism + caption,
     breaking the unlabeled-block cap; dark on bright parts,
     white neon else. Each stroke segment is its own part. *)
  Stroke_scene.text "dark" (-3.009, -0.450, 1.700) (0.132, 0., 0.) (0., 0., 0.200) 0.035 "START";
  Stroke_scene.text "dark" (-1.720, -0.450, 1.670) (0.172, 0., 0.) (0., 0., 0.260) 0.035 "MOVE";
  Stroke_scene.text "dark" (-0.420, -0.450, 1.670) (0.172, 0., 0.) (0., 0., 0.260) 0.035 "MOVE";
  Stroke_scene.text "dark" (0.991, -0.450, 1.670) (0.172, 0., 0.) (0., 0., 0.260) 0.035 "END";
  Stroke_scene.text "white" (2.155, -0.450, 1.710) (0.119, 0., 0.) (0., 0., 0.180) 0.035 "CANCEL";
  Stroke_scene.text "dark" (-1.418, -0.450, 0.580) (0.158, 0., 0.) (0., 0., 0.240) 0.035 "MESSAGE READER";
  Stroke_scene.text "white" (-1.616, -1.550, 0.020) (0.211, 0., 0.) (0., 0., 0.320) 0.035 "TOUCH EVENTS";
  Printf.printf "input_touch_input_events: %d glb parts written\n" (7 + Stroke_scene.count ())
