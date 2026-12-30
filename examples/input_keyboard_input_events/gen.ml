(* Bevy examples/input/keyboard_input_events.rs (MIT/Apache upstream) -> GLB parts.
   Upstream prints every KeyboardInput message as it
   arrives. Replay: a stream of key tiles slides in x in
   arrival order, alternating press(green)/release(grey)
   colour state.
   SCRIPTED REPLAY, not real interaction: see input_keyboard_input_events.humanoc
   header. Parts are GLB (AGENTS.md default, not OBJ)
   via hb_geometry (tools/hb_geometry.ml -> hb_cli geometry); run with cwd = this directory;
   generated .glb parts are gitignored, regenerated
   every render. *)
#use "../../tools/hb_geometry.ml";;

let () =
  Hb_geometry.box_scene "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Hb_geometry.box_scene "event_1_press.glb" (-2.6, 0., 1.8) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "event_2_release.glb" (-1.3, 0., 1.8) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "event_3_press.glb" (0., 0., 1.8) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "event_4_release.glb" (1.3, 0., 1.8) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "event_5_press.glb" (2.6, 0., 1.8) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "message_reader.glb" (0., 0., 0.7) (4., 0.22, 0.34) 0.;
  print_endline "input_keyboard_input_events: 7 glb parts written"
