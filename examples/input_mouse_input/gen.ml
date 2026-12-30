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
#use "../../tools/stroke_scene.ml";;

let () =
  Hb_geometry.box_scene "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Hb_geometry.box_scene "left_button.glb" (-2.5, 0., 1.9) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "accumulated_motion.glb" (0.7, 0., 2.4) (3.4, 0.22, 0.34) 0.;
  Hb_geometry.box_scene "accumulated_scroll.glb" (0.7, 0., 1.78) (3.4, 0.22, 0.34) 0.;
  Hb_geometry.box_scene "just_pressed_lamp.glb" (-2.5, 0., 0.7) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "just_released_lamp.glb" (-1.2, 0., 0.7) (0.85, 0.22, 0.85) 0.;
  (* Similarity redo (docs/SIMILARITY.md input B, line5): stroke
     semantic labels naming every part/mechanism + caption,
     breaking the unlabeled-block cap; dark on bright parts,
     white neon else. Each stroke segment is its own part. *)
  Stroke_scene.text "dark" (-2.888, -0.450, 1.780) (0.158, 0., 0.) (0., 0., 0.240) 0.035 "LEFT";
  Stroke_scene.text "dark" (0.106, -0.450, 2.280) (0.158, 0., 0.) (0., 0., 0.240) 0.035 "MOTION";
  Stroke_scene.text "dark" (0.106, -0.450, 1.660) (0.158, 0., 0.) (0., 0., 0.240) 0.035 "SCROLL";
  Stroke_scene.text "dark" (-2.823, -0.450, 0.600) (0.132, 0., 0.) (0., 0., 0.200) 0.035 "JUST";
  Stroke_scene.text "white" (-1.509, -0.450, 0.570) (0.172, 0., 0.) (0., 0., 0.260) 0.035 "REL";
  Stroke_scene.text "white" (0.903, -0.450, 0.720) (0.158, 0., 0.) (0., 0., 0.240) 0.035 "PRESSED";
  Stroke_scene.text "white" (-1.478, -1.550, 0.020) (0.211, 0., 0.) (0., 0., 0.320) 0.035 "MOUSE INPUT";
  Printf.printf "input_mouse_input: %d glb parts written\n" (6 + Stroke_scene.count ())
