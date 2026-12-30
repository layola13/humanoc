(* Bevy examples/input/input_timestamps.rs (MIT/Apache upstream) -> GLB parts.
   Upstream prints the recorded timestamp of KeyboardInput,
   MouseButtonInput, MouseMotion and MouseWheel messages.
   Replay: four timeline bars slide in x; tick tiles mark
   recorded instants along each stream.
   SCRIPTED REPLAY, not real interaction: see input_input_timestamps.humanoc
   header. Parts are GLB (AGENTS.md default, not OBJ)
   via hb_geometry (tools/hb_geometry.ml -> hb_cli geometry); run with cwd = this directory;
   generated .glb parts are gitignored, regenerated
   every render. *)
#use "../../tools/hb_geometry.ml";;

let () =
  Hb_geometry.box_scene "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Hb_geometry.box_scene "keyboard_timeline.glb" (0., 0., 2.9) (4.4, 0.22, 0.34) 0.;
  Hb_geometry.box_scene "mouse_button_timeline.glb" (0., 0., 2.3) (4.4, 0.22, 0.34) 0.;
  Hb_geometry.box_scene "mouse_motion_timeline.glb" (0., 0., 1.7) (4.4, 0.22, 0.34) 0.;
  Hb_geometry.box_scene "mouse_wheel_timeline.glb" (0., 0., 1.1) (4.4, 0.22, 0.34) 0.;
  Hb_geometry.box_scene "tick_a.glb" (-1.8, 0., 0.8592245605) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "tick_b.glb" (0., 0., 0.8592245605) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "tick_c.glb" (1.8, 0., 0.8592245605) (0.85, 0.22, 0.85) 0.;
  print_endline "input_input_timestamps: 8 glb parts written"
