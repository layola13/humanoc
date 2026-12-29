(* Bevy examples/input/touch_input_events.rs (MIT/Apache upstream) -> GLB parts.
   Upstream prints every TouchInput message (phase, id,
   position). Replay: touch-event tiles stream in x with
   phase colour state: Started green, Moved cyan,
   Ended grey, Canceled red.
   SCRIPTED REPLAY, not real interaction: see input_touch_input_events.humanoc
   header. Parts are GLB (AGENTS.md default, not OBJ)
   via tools/glb.ml; run with cwd = this directory;
   generated .glb parts are gitignored, regenerated
   every render. *)
#use "../../tools/glb.ml";;

let () =
  Glb.write_box "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Glb.write_box "touch_started.glb" (-2.6, 0., 1.8) (0.85, 0.22, 0.85) 0.;
  Glb.write_box "touch_moved.glb" (-1.3, 0., 1.8) (0.85, 0.22, 0.85) 0.;
  Glb.write_box "touch_moved_2.glb" (0., 0., 1.8) (0.85, 0.22, 0.85) 0.;
  Glb.write_box "touch_ended.glb" (1.3, 0., 1.8) (0.85, 0.22, 0.85) 0.;
  Glb.write_box "touch_canceled.glb" (2.6, 0., 1.8) (0.85, 0.22, 0.85) 0.;
  Glb.write_box "message_reader.glb" (0., 0., 0.7) (4., 0.22, 0.34) 0.;
  print_endline "input_touch_input_events: 7 glb parts written"
