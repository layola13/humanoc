(* Bevy examples/window/persisting_window_settings.rs (MIT/Apache upstream) -> GLB parts.
   Upstream saves window position/size/mode on move/resize
   and restores them at startup (Settings Window), writing
   on close. Replay: window panel slides (move) while
   size bars grow/shrink by swing; green tile = settings
   written on WindowCloseRequested.
   SCRIPTED REPLAY, not real interaction: see window_persisting_window_settings.humanoc
   header. Parts are GLB (AGENTS.md default, not OBJ)
   via hb_geometry (tools/hb_geometry.ml glue); run with cwd = this directory;
   generated .glb parts are gitignored, regenerated
   every render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;

let () =
  Hb_geometry.box_scene "floor.glb" (0., -0.7, -0.01) (6.4, 1.0, 0.02) 0.;
  Hb_geometry.box_scene "settings_window.glb" (0., 0.5, 2.) (3.6, 0.16, 1.9) 0.;
  Hb_geometry.box_scene "saved_position.glb" (0., 0., 1.18) (3.0, 0.22, 0.2) 0.;
  Hb_geometry.box_scene "saved_size.glb" (0., 0., 0.6) (2.4, 0.22, 0.2) 0.;
  Hb_geometry.box_scene "write_on_close.glb" (2.9, 0., 0.755161852469) (0.85, 0.22, 0.85) 0.;
  (* Similarity redo line6 (docs/SIMILARITY.md): caption plate +
     stroke label naming the mechanism (no-label cap), white neon
     on dark plate; each stroke segment is its own part. *)
  Hb_geometry.box_scene "caption_plate.glb" (0.000, -0.700, 0.300) (6.200, 0.160, 0.460) 0.;
  Stroke_scene.text "white" (-2.850, -0.820, 0.150) (0.203, 0., 0.) (0., 0., 0.300) 0.035 "SAVE POS SIZE ON CLOSE";
  print_endline "window_persisting_window_settings: 5 glb parts written"
