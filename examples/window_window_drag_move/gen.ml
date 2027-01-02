(* Bevy examples/window/window_drag_move.rs (MIT/Apache upstream) -> GLB parts.
   Upstream: undecorated window, empty dark frame with
   top-left black alpha-0.75 text panel (drag move /
   resize explanation + Controls A / S / D lines);
   click calls start_drag_move/start_drag_resize.
   Replay: panel drags in x (clip bone).
   Line8 residual-58 redo 2026-12-31: invented floor +
   A/S/D colour tiles + resize bar + caption plate
   removed (not in upstream frame); panel moved to
   top-left corner with four white text lines inside,
   rest of frame empty dark as upstream.
   SCRIPTED REPLAY, not real interaction: see window_window_drag_move.humanoc
   header. Parts are GLB (AGENTS.md default, not OBJ)
   via hb_geometry (tools/hb_geometry.ml glue); run with cwd = this directory;
   generated .glb parts are gitignored, regenerated
   every render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;

let () =
  Hb_geometry.box_scene "undecorated_window.glb" (-2.550, 0.500, 3.150) (5.200, 0.160, 1.750) 0.;
  Stroke_scene.text "white" (-4.950, 0.320, 3.550) (0.170, 0., 0.) (0., 0., 0.240) 0.028 "DRAG MOVE + RESIZE";
  Stroke_scene.text "white" (-4.950, 0.320, 3.170) (0.170, 0., 0.) (0., 0., 0.240) 0.028 "CONTROLS";
  Stroke_scene.text "white" (-4.950, 0.320, 2.790) (0.170, 0., 0.) (0., 0., 0.240) 0.028 "A ACTION MOVE";
  Stroke_scene.text "white" (-4.950, 0.320, 2.410) (0.170, 0., 0.) (0., 0., 0.240) 0.028 "S D DIRECTION NW";
  print_endline "window_window_drag_move: glb parts written"
