(* Bevy examples/input/keyboard_modifiers.rs (MIT/Apache upstream) -> GLB parts.
   Upstream fires only on Ctrl+Shift+A: any_pressed(ShiftL/R)
   and any_pressed(ControlL/R) held while KeyA just_pressed.
   Replay: Ctrl, Shift and A tiles converge toward centre
   (swing amplitudes meet), green lamp = chord fired.
   SCRIPTED REPLAY, not real interaction: see input_keyboard_modifiers.humanoc
   header. Parts are GLB (AGENTS.md default, not OBJ)
   via hb_geometry (tools/hb_geometry.ml -> hb_cli geometry); run with cwd = this directory;
   generated .glb parts are gitignored, regenerated
   every render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;

let () =
  Hb_geometry.box_scene "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Hb_geometry.box_scene "ctrl.glb" (-2.6, 0., 2.) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "shift.glb" (0., 0., 2.) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "key_a.glb" (2.6, 0., 2.) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "chord_fired.glb" (0., 0., 0.75) (0.85, 0.22, 0.85) 0.;
  (* Similarity redo (docs/SIMILARITY.md input B, line5): stroke
     semantic labels naming every part/mechanism + caption,
     breaking the unlabeled-block cap; dark on bright parts,
     white neon else. Each stroke segment is its own part. *)
  Stroke_scene.text "dark" (-2.988, -0.450, 1.880) (0.158, 0., 0.) (0., 0., 0.240) 0.035 "CTRL";
  Stroke_scene.text "white" (-0.409, -0.450, 1.900) (0.132, 0., 0.) (0., 0., 0.200) 0.035 "SHIFT";
  Stroke_scene.text "dark" (2.418, -0.450, 1.730) (0.363, 0., 0.) (0., 0., 0.550) 0.035 "A";
  Stroke_scene.text "white" (-1.432, -0.450, 1.850) (0.264, 0., 0.) (0., 0., 0.400) 0.035 "+";
  Stroke_scene.text "white" (1.168, -0.450, 1.850) (0.264, 0., 0.) (0., 0., 0.400) 0.035 "+";
  Stroke_scene.text "dark" (-0.409, -0.450, 0.720) (0.132, 0., 0.) (0., 0., 0.200) 0.035 "CHORD";
  Stroke_scene.text "white" (-2.439, -1.550, 0.020) (0.211, 0., 0.) (0., 0., 0.320) 0.035 "KEYBOARD MODIFIERS";
  Printf.printf "input_keyboard_modifiers: %d glb parts written\n" (5 + Stroke_scene.count ())
