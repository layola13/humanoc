(* Bevy examples/input/char_input_events.rs (MIT/Apache upstream) -> GLB parts.
   Upstream prints each Key::Character on press only
   (release events skipped). Replay: five character tiles
   slide in x with growing amplitude = chars arriving in
   stream order; the grey tile is a skipped release.
   SCRIPTED REPLAY, not real interaction: see input_char_input_events.humanoc
   header. Parts are GLB (AGENTS.md default, not OBJ)
   via hb_geometry (tools/hb_geometry.ml -> hb_cli geometry); run with cwd = this directory;
   generated .glb parts are gitignored, regenerated
   every render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;

let () =
  Hb_geometry.box_scene "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Hb_geometry.box_scene "char_h.glb" (-2.6, 0., 1.6) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "char_e.glb" (-1.3, 0., 1.6) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "char_l.glb" (0., 0., 1.6) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "char_l2.glb" (1.3, 0., 1.6) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "char_o.glb" (2.6, 0., 1.6) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "release_skipped.glb" (0., 0., 0.55) (3.6, 0.22, 0.34) 0.;
  (* Similarity redo (docs/SIMILARITY.md input B, line5): stroke
     semantic labels naming every part/mechanism + caption,
     breaking the unlabeled-block cap; dark on bright parts,
     white neon else. Each stroke segment is its own part. *)
  Stroke_scene.text "dark" (-2.782, -0.450, 1.330) (0.363, 0., 0.) (0., 0., 0.550) 0.035 "H";
  Stroke_scene.text "dark" (-1.482, -0.450, 1.330) (0.363, 0., 0.) (0., 0., 0.550) 0.035 "E";
  Stroke_scene.text "dark" (-0.182, -0.450, 1.330) (0.363, 0., 0.) (0., 0., 0.550) 0.035 "L";
  Stroke_scene.text "dark" (1.119, -0.450, 1.330) (0.363, 0., 0.) (0., 0., 0.550) 0.035 "L";
  Stroke_scene.text "dark" (2.238, -0.450, 1.330) (0.363, 0., 0.) (0., 0., 0.550) 0.035 "O";
  Stroke_scene.text "dark" (-1.647, -0.450, 0.550) (0.172, 0., 0.) (0., 0., 0.260) 0.035 "RELEASE SKIPPED";
  Stroke_scene.text "white" (-2.302, -1.550, 0.020) (0.211, 0., 0.) (0., 0., 0.320) 0.035 "CHAR INPUT EVENTS";
  Printf.printf "input_char_input_events: %d glb parts written\n" (7 + Stroke_scene.count ())
