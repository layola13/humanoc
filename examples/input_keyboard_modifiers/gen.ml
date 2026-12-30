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

let () =
  Hb_geometry.box_scene "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Hb_geometry.box_scene "ctrl.glb" (-2.6, 0., 2.) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "shift.glb" (0., 0., 2.) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "key_a.glb" (2.6, 0., 2.) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "chord_fired.glb" (0., 0., 0.75) (0.85, 0.22, 0.85) 0.;
  print_endline "input_keyboard_modifiers: 5 glb parts written"
