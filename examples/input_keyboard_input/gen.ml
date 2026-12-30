(* Bevy examples/input/keyboard_input.rs (MIT/Apache upstream) -> GLB parts.
   Upstream polls ButtonInput<KeyCode> KeyA and
   ButtonInput<Key> Character('?'): pressed / just_pressed
   / just_released. Replay: KeyA tile (physical position)
   and '?' tile (logical key) dip on press; three state
   lamps below = pressed(green)/just_pressed(yellow)/
   just_released(red).
   SCRIPTED REPLAY, not real interaction: see input_keyboard_input.humanoc
   header. Parts are GLB (AGENTS.md default, not OBJ)
   via hb_geometry (tools/hb_geometry.ml -> hb_cli geometry); run with cwd = this directory;
   generated .glb parts are gitignored, regenerated
   every render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;

let () =
  Hb_geometry.box_scene "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Hb_geometry.box_scene "key_a.glb" (-1.4, 0., 2.1) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "key_question.glb" (1.4, 0., 2.1) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "state_pressed.glb" (-1.8, 0., 0.8) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "state_just_pressed.glb" (0., 0., 0.8) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "state_just_released.glb" (1.8, 0., 0.8) (0.85, 0.22, 0.85) 0.;
  (* Similarity redo (docs/SIMILARITY.md input B): stroke semantic
     labels naming every part/mechanism + caption, breaking the
     unlabeled-block cap; dark on bright parts, white neon else.
     Each stroke segment is its own part (white_N/dark_N). *)
  Stroke_scene.text "dark" (-1.581, -0.450, 1.825) (0.363, 0., 0.) (0., 0., 0.550) 0.035 "A";
  Stroke_scene.text "dark" (1.012, -0.450, 1.980) (0.158, 0., 0.) (0., 0., 0.240) 0.035 "CHAR";
  Stroke_scene.text "white" (-2.155, -0.450, 2.650) (0.172, 0., 0.) (0., 0., 0.260) 0.035 "KEYCODE";
  Stroke_scene.text "white" (0.645, -0.450, 2.650) (0.172, 0., 0.) (0., 0., 0.260) 0.035 "LOGICAL";
  Stroke_scene.text "dark" (-1.997, -0.450, 0.670) (0.172, 0., 0.) (0., 0., 0.260) 0.035 "ON";
  Stroke_scene.text "dark" (-0.388, -0.450, 0.680) (0.158, 0., 0.) (0., 0., 0.240) 0.035 "JUST";
  Stroke_scene.text "white" (1.491, -0.450, 0.670) (0.172, 0., 0.) (0., 0., 0.260) 0.035 "REL";
  Stroke_scene.text "white" (-2.008, -1.700, -0.010) (0.224, 0., 0.) (0., 0., 0.340) 0.035 "KEYBOARD INPUT";
  Printf.printf "input_keyboard_input: %d label glb parts written\n" (Stroke_scene.count ())
