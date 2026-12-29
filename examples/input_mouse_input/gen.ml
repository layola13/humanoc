(* Bevy examples/input/mouse_input.rs (MIT/Apache upstream) -> GLB parts.
   Upstream polls MouseButton::Left pressed/just_pressed/
   just_released and AccumulatedMouseMotion/Scroll deltas.
   Replay: left-button tile dips, motion bar slides by
   accumulated delta, scroll bar slides by wheel delta.
   SCRIPTED REPLAY, not real interaction: see input_mouse_input.humanoc
   header. Parts are GLB (AGENTS.md default, not OBJ)
   via tools/glb.ml; run with cwd = this directory;
   generated .glb parts are gitignored, regenerated
   every render. *)
#use "../../tools/glb.ml";;

let () =
  Glb.write_box "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Glb.write_box "left_button.glb" (-2.5, 0., 1.9) (0.85, 0.22, 0.85) 0.;
  Glb.write_box "accumulated_motion.glb" (0.7, 0., 2.4) (3.4, 0.22, 0.34) 0.;
  Glb.write_box "accumulated_scroll.glb" (0.7, 0., 1.78) (3.4, 0.22, 0.34) 0.;
  Glb.write_box "just_pressed_lamp.glb" (-2.5, 0., 0.7) (0.85, 0.22, 0.85) 0.;
  Glb.write_box "just_released_lamp.glb" (-1.2, 0., 0.7) (0.85, 0.22, 0.85) 0.;
  print_endline "input_mouse_input: 6 glb parts written"
