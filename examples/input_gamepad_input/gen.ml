(* Bevy examples/input/gamepad_input.rs (MIT/Apache upstream) -> GLB parts.
   Upstream polls Gamepad: South just_pressed/just_released,
   RightTrigger2 analog value, LeftStickX axis (deadband
   0.01). Replay: green South tile dips (press/release),
   orange trigger bar slides by analog value, blue stick
   knob slides in x by LeftStickX.
   SCRIPTED REPLAY, not real interaction: see input_gamepad_input.humanoc
   header. Parts are GLB (AGENTS.md default, not OBJ)
   via hb_geometry (tools/hb_geometry.ml -> hb_cli geometry); run with cwd = this directory;
   generated .glb parts are gitignored, regenerated
   every render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;

let () =
  Hb_geometry.box_scene "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Hb_geometry.box_scene "south.glb" (-2.4, 0., 1.1) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "right_trigger2.glb" (0.4, 0., 2.2) (2.6, 0.22, 0.34) 0.;
  Hb_geometry.box_scene "left_stick_knob.glb" (0.4, 0., 0.9) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "pad_body.glb" (0.4, 0.5, 1.55) (4.6, 0.16, 2.2) 0.;
  (* Similarity redo (docs/SIMILARITY.md input B, line5): stroke
     semantic labels naming every part/mechanism + caption,
     breaking the unlabeled-block cap; dark on bright parts,
     white neon else. Each stroke segment is its own part. *)
  Stroke_scene.text "dark" (-2.582, -0.450, 0.830) (0.363, 0., 0.) (0., 0., 0.550) 0.035 "S";
  Stroke_scene.text "white" (-2.891, -0.450, 0.320) (0.158, 0., 0.) (0., 0., 0.240) 0.035 "SOUTH";
  Stroke_scene.text "dark" (-0.238, -0.450, 2.090) (0.145, 0., 0.) (0., 0., 0.220) 0.035 "TRIGGER";
  Stroke_scene.text "dark" (-0.009, -0.450, 0.800) (0.132, 0., 0.) (0., 0., 0.200) 0.035 "STICK";
  Stroke_scene.text "white" (-0.355, -0.450, 2.620) (0.172, 0., 0.) (0., 0., 0.260) 0.035 "GAMEPAD";
  Stroke_scene.text "white" (-1.753, -1.550, 0.020) (0.211, 0., 0.) (0., 0., 0.320) 0.035 "GAMEPAD INPUT";
  Printf.printf "input_gamepad_input: %d glb parts written\n" (5 + Stroke_scene.count ())
