(* Bevy examples/input/keyboard_modifiers.rs (MIT/Apache upstream) -> GLB parts.
   Upstream fires only on Ctrl+Shift+A: any_pressed(ShiftL/R)
   and any_pressed(ControlL/R) held while KeyA just_pressed.
   Replay: Ctrl, Shift and A tiles converge toward centre
   (swing amplitudes meet), green lamp = chord fired.
   SCRIPTED REPLAY, not real interaction: see input_keyboard_modifiers.humanoc
   header. Parts are GLB (AGENTS.md default, not OBJ)
   via tools/glb.ml; run with cwd = this directory;
   generated .glb parts are gitignored, regenerated
   every render. *)
#use "../../tools/glb.ml";;

let () =
  Glb.write_box "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Glb.write_box "ctrl.glb" (-2.6, 0., 2.) (0.85, 0.22, 0.85) 0.;
  Glb.write_box "shift.glb" (0., 0., 2.) (0.85, 0.22, 0.85) 0.;
  Glb.write_box "key_a.glb" (2.6, 0., 2.) (0.85, 0.22, 0.85) 0.;
  Glb.write_box "chord_fired.glb" (0., 0., 0.75) (0.85, 0.22, 0.85) 0.;
  print_endline "input_keyboard_modifiers: 5 glb parts written"
