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

let () =
  Hb_geometry.box_scene "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Hb_geometry.box_scene "char_h.glb" (-2.6, 0., 1.6) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "char_e.glb" (-1.3, 0., 1.6) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "char_l.glb" (0., 0., 1.6) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "char_l2.glb" (1.3, 0., 1.6) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "char_o.glb" (2.6, 0., 1.6) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "release_skipped.glb" (0., 0., 0.55) (3.6, 0.22, 0.34) 0.;
  print_endline "input_char_input_events: 7 glb parts written"
