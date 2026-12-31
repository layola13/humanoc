(* Bevy examples/window/window_drag_move.rs (MIT/Apache upstream) -> GLB parts.
   Upstream: undecorated window; A toggles left-click
   action move/resize, S/D cycle resize direction, click
   calls start_drag_move/start_drag_resize. Replay:
   window panel drags in x; A/S/D tiles dip; direction
   bar swings = resize direction cycling.
   SCRIPTED REPLAY, not real interaction: see window_window_drag_move.humanoc
   header. Parts are GLB (AGENTS.md default, not OBJ)
   via hb_geometry (tools/hb_geometry.ml glue); run with cwd = this directory;
   generated .glb parts are gitignored, regenerated
   every render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;

let () =
  Hb_geometry.box_scene "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Hb_geometry.box_scene "undecorated_window.glb" (-1.7, 0.5, 2.35) (3.9, 0.16, 1.7) 0.;
  Hb_geometry.box_scene "key_a_toggle.glb" (-3.0, 0.3, 1.95) (0.6, 0.22, 0.5) 0.;
  Hb_geometry.box_scene "key_s_direction.glb" (-2.2, 0.3, 1.95) (0.6, 0.22, 0.5) 0.;
  Hb_geometry.box_scene "key_d_direction.glb" (-1.4, 0.3, 1.95) (0.6, 0.22, 0.5) 0.;
  Hb_geometry.box_scene "resize_direction.glb" (-0.45, 0.3, 1.95) (0.9, 0.22, 0.3) 0.;
  (* Similarity redo line6 (docs/SIMILARITY.md): caption plate +
     stroke label naming the mechanism (no-label cap), white neon
     on dark plate; each stroke segment is its own part. *)
  Hb_geometry.box_scene "caption_plate.glb" (-1.7, 0.44, 2.82) (3.7, 0.05, 0.55) 0.;
  Stroke_scene.text "white" (-3.45, 0.32, 2.68) (0.24, 0., 0.) (0., 0., 0.24) 0.025 "DRAG MOVE A S D";
  print_endline "window_window_drag_move: 6 glb parts written"
