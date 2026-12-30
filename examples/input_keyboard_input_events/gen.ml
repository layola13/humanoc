(* Bevy examples/input/keyboard_input_events.rs (MIT/Apache upstream) -> GLB parts.
   Upstream prints every KeyboardInput message as it
   arrives. Replay: a stream of key tiles slides in x in
   arrival order, alternating press(green)/release(grey)
   colour state.
   SCRIPTED REPLAY, not real interaction: see input_keyboard_input_events.humanoc
   header. Parts are GLB (AGENTS.md default, not OBJ)
   via hb_geometry (tools/hb_geometry.ml -> hb_cli geometry); run with cwd = this directory;
   generated .glb parts are gitignored, regenerated
   every render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;

let () =
  Hb_geometry.box_scene "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Hb_geometry.box_scene "event_1_press.glb" (-2.6, 0., 1.8) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "event_2_release.glb" (-1.3, 0., 1.8) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "event_3_press.glb" (0., 0., 1.8) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "event_4_release.glb" (1.3, 0., 1.8) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "event_5_press.glb" (2.6, 0., 1.8) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "message_reader.glb" (0., 0., 0.7) (4., 0.22, 0.34) 0.;
  (* Similarity redo (docs/SIMILARITY.md input B, line5): stroke
     semantic labels naming every part/mechanism + caption,
     breaking the unlabeled-block cap; dark on bright parts,
     white neon else. Each stroke segment is its own part. *)
  Stroke_scene.text "dark" (-3.009, -0.450, 1.700) (0.132, 0., 0.) (0., 0., 0.200) 0.035 "PRESS";
  Stroke_scene.text "dark" (-1.609, -0.450, 1.670) (0.172, 0., 0.) (0., 0., 0.260) 0.035 "REL";
  Stroke_scene.text "dark" (-0.409, -0.450, 1.700) (0.132, 0., 0.) (0., 0., 0.200) 0.035 "PRESS";
  Stroke_scene.text "dark" (0.991, -0.450, 1.670) (0.172, 0., 0.) (0., 0., 0.260) 0.035 "REL";
  Stroke_scene.text "dark" (2.191, -0.450, 1.700) (0.132, 0., 0.) (0., 0., 0.200) 0.035 "PRESS";
  Stroke_scene.text "dark" (-1.418, -0.450, 0.580) (0.158, 0., 0.) (0., 0., 0.240) 0.035 "MESSAGE READER";
  Stroke_scene.text "white" (-2.028, -1.550, 0.020) (0.211, 0., 0.) (0., 0., 0.320) 0.035 "KEYBOARD EVENTS";
  Printf.printf "input_keyboard_input_events: %d glb parts written\n" (7 + Stroke_scene.count ())
