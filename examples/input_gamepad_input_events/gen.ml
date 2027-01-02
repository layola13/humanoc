(* Bevy examples/input/gamepad_input_events.rs (MIT/Apache upstream) -> GLB parts.
   Upstream reads four event streams (connection, axis
   changed, button changed, button state changed) plus the
   ordered GamepadEvent stream. Replay: five stream bars
   slide in x, amplitude per stream; bottom white bar is
   the ordered stream preserving in-frame order.
   SCRIPTED REPLAY, not real interaction: see input_gamepad_input_events.humanoc
   header. Parts are GLB (AGENTS.md default, not OBJ)
   via hb_geometry (tools/hb_geometry.ml -> hb_cli geometry); run with cwd = this directory;
   generated .glb parts are gitignored, regenerated
   every render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;

let () =
  Hb_geometry.box_scene "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Hb_geometry.box_scene "connection_events.glb" (0., 0., 2.9) (3.2, 0.22, 0.34) 0.;
  Hb_geometry.box_scene "axis_changed.glb" (0., 0., 2.35) (3.2, 0.22, 0.34) 0.;
  Hb_geometry.box_scene "button_changed.glb" (0., 0., 1.8) (3.2, 0.22, 0.34) 0.;
  Hb_geometry.box_scene "button_state_changed.glb" (0., 0., 1.25) (3.2, 0.22, 0.34) 0.;
  Hb_geometry.box_scene "ordered_gamepad_event.glb" (0., 0., 0.735371801455) (4.2, 0.22, 0.34) 0.;
  (* Similarity redo (docs/SIMILARITY.md input B, line5): stroke
     semantic labels naming every part/mechanism + caption,
     breaking the unlabeled-block cap; dark on bright parts,
     white neon else. Each stroke segment is its own part. *)
  Stroke_scene.text "dark" (-1.206, -0.200, 2.790) (0.190, 0., 0.) (0., 0., 0.220) 0.020 "CONNECTION";
  Stroke_scene.text "dark" (-0.466, -0.200, 2.240) (0.190, 0., 0.) (0., 0., 0.220) 0.020 "AXIS";
  Stroke_scene.text "dark" (-0.713, -0.200, 1.690) (0.190, 0., 0.) (0., 0., 0.220) 0.020 "BUTTON";
  Stroke_scene.text "white" (-1.454, -0.200, 1.140) (0.190, 0., 0.) (0., 0., 0.220) 0.020 "BUTTON STATE";
  Stroke_scene.text "dark" (-1.577, -0.200, 0.625) (0.190, 0., 0.) (0., 0., 0.220) 0.020 "ORDERED EVENT";
  Stroke_scene.text "white" (-1.790, -1.550, 0.040) (0.200, 0., 0.) (0., 0., 0.280) 0.020 "GAMEPAD EVENTS";
  Printf.printf "input_gamepad_input_events: %d glb parts written\n" (6 + Stroke_scene.count ())
