(* Bevy examples/picking/dragdrop_picking.rs (MIT/Apache
   upstream) -> GLB parts. Upstream: a UI DraggableButton
   is dragged over a 2D ground plane; PointerDragEnter
   spawns a GhostPreview Mesh2d Circle(ELEMENT_SIZE)
   srgba(1,1,0.6,0.5) at the hit position (+2 Z),
   PointerDragOver moves the ghost with the hit,
   PointerDragDrop despawns the ghost and spawns a
   DroppedElement Circle srgb(1,1,0.6), both
   Pickable::IGNORE, events stop propagating.
   Replay form (see .humanoc header): 3D visualization --
   ground board, draggable button tile raised at the
   left, pale-yellow ghost disc + pointer cone sweeping
   across the board (DragEnter/Over), three dropped
   yellow discs already placed (DragDrop results).
   Parts are GLB (AGENTS.md default, not OBJ) via
   hb_geometry primitives via tools/hb_geometry.ml (hb_cli geometry); run with cwd = this directory; generated
   .glb parts are gitignored, regenerated every render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;

let () =
  (* 2D ground plane -> 3D board. *)
  Hb_geometry.box_scene "board.glb" (0.3, 0.45, 1.55) (4.6, 0.18, 4.6) 0.;
  (* DraggableButton tile, raised at the left edge. *)
  Hb_geometry.box_scene "button.glb" (-4.15, -0.1, 1.55)
    (1.95, 0.26, 0.66) 0.;
  Hb_geometry.box_scene "button_post.glb" (-4.15, 0.25, 1.55)
    (0.18, 0.18, 0.5) 0.;
  (* GhostPreview disc (alpha 0.5 upstream -> pale matte). *)
  Hb_geometry.ellipsoid_scene "ghost.glb" (0.3, 0.1, 1.55)
    (0.42, 0.09, 0.42) 32 20;
  (* Pointer cone above the ghost, same sweep bone. *)
  Hb_geometry.cone_scene "cursor.glb" (0.3, 0.1, 2.4) (0.3, 0.1, 2.0)
    0.2 24;
  (* DroppedElement discs from earlier drops. *)
  Hb_geometry.ellipsoid_scene "dropped_0.glb" (1.55, 0.15, 2.75)
    (0.42, 0.09, 0.42) 32 20;
  Hb_geometry.ellipsoid_scene "dropped_1.glb" (2.05, 0.15, 1.35)
    (0.42, 0.09, 0.42) 32 20;
  Hb_geometry.ellipsoid_scene "dropped_2.glb" (1.0, 0.15, 0.5)
    (0.42, 0.09, 0.42) 32 20;
  Stroke_scene.text "lbl" (-1.55, 0.05, 1.42) (0.29, 0., 0.)
    (0., 0., 0.29) 0.05 "DROP HERE";
  print_endline "picking_dragdrop_picking: 8 glb parts written"
