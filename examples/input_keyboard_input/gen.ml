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

let () =
  Hb_geometry.box_scene "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Hb_geometry.box_scene "key_a.glb" (-1.4, 0., 2.1) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "key_question.glb" (1.4, 0., 2.1) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "state_pressed.glb" (-1.8, 0., 0.8) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "state_just_pressed.glb" (0., 0., 0.8) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "state_just_released.glb" (1.8, 0., 0.8) (0.85, 0.22, 0.85) 0.;
  print_endline "input_keyboard_input: 6 glb parts written"
