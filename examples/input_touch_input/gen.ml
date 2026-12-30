(* Bevy examples/input/touch_input.rs (MIT/Apache upstream) -> GLB parts.
   Upstream iterates Touches: just_pressed (id+position),
   just_released, just_canceled, and all active touches.
   Replay: three touch pads at scripted positions -- green
   just_pressed, yellow active, red just_canceled -- each
   dipping toward the panel.
   SCRIPTED REPLAY, not real interaction: see input_touch_input.humanoc
   header. Parts are GLB (AGENTS.md default, not OBJ)
   via hb_geometry (tools/hb_geometry.ml -> hb_cli geometry); run with cwd = this directory;
   generated .glb parts are gitignored, regenerated
   every render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;

let () =
  Hb_geometry.box_scene "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Hb_geometry.box_scene "touch_surface.glb" (0., 0.5, 1.7) (5.6, 0.16, 2.9) 0.;
  Hb_geometry.box_scene "touch_just_pressed.glb" (-1.9, 0., 2.1) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "touch_active.glb" (0., 0., 1.4) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "touch_just_canceled.glb" (1.9, 0., 2.1) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "just_released.glb" (0., 0., 0.55) (3., 0.22, 0.34) 0.;
  (* Similarity redo (docs/SIMILARITY.md input B, line5): stroke
     semantic labels naming every part/mechanism + caption,
     breaking the unlabeled-block cap; dark on bright parts,
     white neon else. Each stroke segment is its own part. *)
  Stroke_scene.text "dark" (-2.320, -0.450, 1.970) (0.172, 0., 0.) (0., 0., 0.260) 0.035 "JUST";
  Stroke_scene.text "dark" (-0.495, -0.450, 1.300) (0.132, 0., 0.) (0., 0., 0.200) 0.035 "ACTIVE";
  Stroke_scene.text "white" (1.405, -0.450, 1.970) (0.132, 0., 0.) (0., 0., 0.200) 0.035 "CANCEL";
  Stroke_scene.text "dark" (-0.800, -0.450, 0.430) (0.158, 0., 0.) (0., 0., 0.240) 0.035 "RELEASED";
  Stroke_scene.text "white" (-0.491, -0.450, 2.780) (0.158, 0., 0.) (0., 0., 0.240) 0.035 "TOUCH";
  Stroke_scene.text "white" (-1.478, -1.550, 0.020) (0.211, 0., 0.) (0., 0., 0.320) 0.035 "TOUCH INPUT";
  Printf.printf "input_touch_input: %d glb parts written\n" (6 + Stroke_scene.count ())
