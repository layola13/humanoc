(* Bevy examples/input/mouse_input.rs (MIT/Apache upstream) -> GLB parts.
   Upstream polls MouseButton::Left pressed/just_pressed/
   just_released and AccumulatedMouseMotion/Scroll deltas.
   Replay: left-button tile dips, motion bar slides by
   accumulated delta, scroll bar slides by wheel delta.
   SCRIPTED REPLAY, not real interaction: see input_mouse_input.humanoc
   header. Parts are GLB (AGENTS.md default, not OBJ)
   via hb_geometry (tools/hb_geometry.ml -> hb_cli geometry); run with cwd = this directory;
   generated .glb parts are gitignored, regenerated
   every render. *)
#use "../../tools/hb_geometry.ml";;

let () =
  Hb_geometry.box_scene "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Hb_geometry.box_scene "left_button.glb" (-2.5, 0., 1.9) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "accumulated_motion.glb" (0.7, 0., 2.4) (3.4, 0.22, 0.34) 0.;
  Hb_geometry.box_scene "accumulated_scroll.glb" (0.7, 0., 1.78) (3.4, 0.22, 0.34) 0.;
  Hb_geometry.box_scene "just_pressed_lamp.glb" (-2.5, 0., 0.7) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "just_released_lamp.glb" (-1.2, 0., 0.7) (0.85, 0.22, 0.85) 0.;
  print_endline "input_mouse_input: 6 glb parts written"
