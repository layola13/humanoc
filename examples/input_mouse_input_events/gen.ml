(* Bevy examples/input/mouse_input_events.rs (MIT/Apache upstream) -> GLB parts.
   Upstream prints MouseButtonInput, MouseMotion,
   CursorMoved, MouseWheel and (macOS-only) Pinch/Rotation/
   DoubleTap gestures. Replay: seven stream bars slide in
   x; the three gesture bars are dimmer = platform-gated.
   SCRIPTED REPLAY, not real interaction: see input_mouse_input_events.humanoc
   header. Parts are GLB (AGENTS.md default, not OBJ)
   via tools/glb.ml; run with cwd = this directory;
   generated .glb parts are gitignored, regenerated
   every render. *)
#use "../../tools/glb.ml";;

let () =
  Glb.write_box "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Glb.write_box "mouse_button_input.glb" (0., 0., 3.1) (3.4, 0.22, 0.34) 0.;
  Glb.write_box "mouse_motion.glb" (0., 0., 2.65) (3.4, 0.22, 0.34) 0.;
  Glb.write_box "cursor_moved.glb" (0., 0., 2.2) (3.4, 0.22, 0.34) 0.;
  Glb.write_box "mouse_wheel.glb" (0., 0., 1.75) (3.4, 0.22, 0.34) 0.;
  Glb.write_box "pinch_gesture.glb" (0., 0., 1.3) (3.4, 0.22, 0.34) 0.;
  Glb.write_box "rotation_gesture.glb" (0., 0., 0.85) (3.4, 0.22, 0.34) 0.;
  Glb.write_box "double_tap_gesture.glb" (0., 0., 0.537817402247) (3.4, 0.22, 0.34) 0.;
  print_endline "input_mouse_input_events: 8 glb parts written"
