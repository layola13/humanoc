(* Bevy examples/input/gamepad_input.rs (MIT/Apache upstream) -> GLB parts.
   Upstream polls Gamepad: South just_pressed/just_released,
   RightTrigger2 analog value, LeftStickX axis (deadband
   0.01). Replay: green South tile dips (press/release),
   orange trigger bar slides by analog value, blue stick
   knob slides in x by LeftStickX.
   SCRIPTED REPLAY, not real interaction: see input_gamepad_input.humanoc
   header. Parts are GLB (AGENTS.md default, not OBJ)
   via tools/glb.ml; run with cwd = this directory;
   generated .glb parts are gitignored, regenerated
   every render. *)
#use "../../tools/glb.ml";;

let () =
  Glb.write_box "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Glb.write_box "south.glb" (-2.4, 0., 1.1) (0.85, 0.22, 0.85) 0.;
  Glb.write_box "right_trigger2.glb" (0.4, 0., 2.2) (2.6, 0.22, 0.34) 0.;
  Glb.write_box "left_stick_knob.glb" (0.4, 0., 0.9) (0.85, 0.22, 0.85) 0.;
  Glb.write_box "pad_body.glb" (0.4, 0.5, 1.55) (4.6, 0.16, 2.2) 0.;
  print_endline "input_gamepad_input: 5 glb parts written"
