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

let () =
  Hb_geometry.box_scene "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Hb_geometry.box_scene "undecorated_window.glb" (0., 0.5, 2.1) (4.4, 0.16, 2.5) 0.;
  Hb_geometry.box_scene "key_a_toggle.glb" (-2.4, 0., 0.755161852469) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "key_s_direction.glb" (-0.8, 0., 0.755161852469) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "key_d_direction.glb" (0.8, 0., 0.755161852469) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "resize_direction.glb" (2.2, 0., 0.6) (1.8, 0.22, 0.34) 0.;
  print_endline "window_window_drag_move: 6 glb parts written"
