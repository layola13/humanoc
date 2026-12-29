(* Bevy examples/input/gamepad_input_events.rs (MIT/Apache upstream) -> GLB parts.
   Upstream reads four event streams (connection, axis
   changed, button changed, button state changed) plus the
   ordered GamepadEvent stream. Replay: five stream bars
   slide in x, amplitude per stream; bottom white bar is
   the ordered stream preserving in-frame order.
   SCRIPTED REPLAY, not real interaction: see input_gamepad_input_events.humanoc
   header. Parts are GLB (AGENTS.md default, not OBJ)
   via tools/glb.ml; run with cwd = this directory;
   generated .glb parts are gitignored, regenerated
   every render. *)
#use "../../tools/glb.ml";;

let () =
  Glb.write_box "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Glb.write_box "connection_events.glb" (0., 0., 2.9) (3.2, 0.22, 0.34) 0.;
  Glb.write_box "axis_changed.glb" (0., 0., 2.35) (3.2, 0.22, 0.34) 0.;
  Glb.write_box "button_changed.glb" (0., 0., 1.8) (3.2, 0.22, 0.34) 0.;
  Glb.write_box "button_state_changed.glb" (0., 0., 1.25) (3.2, 0.22, 0.34) 0.;
  Glb.write_box "ordered_gamepad_event.glb" (0., 0., 0.735371801455) (4.2, 0.22, 0.34) 0.;
  print_endline "input_gamepad_input_events: 6 glb parts written"
