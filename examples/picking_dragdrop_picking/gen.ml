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
  Hb_geometry.box_scene "board.glb" (0., 0., -0.03) (9., 5.6, 0.06) 0.;
  (* DraggableButton tile, raised at the left edge. *)
  Hb_geometry.box_scene "button.glb" (-3.2, -1.5, 0.55)
    (1.35, 0.2, 0.62) 0.;
  Hb_geometry.box_scene "button_post.glb" (-3.4, -1.55, 0.2)
    (0.18, 0.18, 0.4) 0.;
  (* GhostPreview disc (alpha 0.5 upstream -> pale matte). *)
  Hb_geometry.disc_scene "ghost.glb" (0., 0.4, 0.335) 0.55 0.07 40;
  (* Pointer cone above the ghost, same sweep bone. *)
  Hb_geometry.cone_scene "cursor.glb" (0., 0.4, 1.64) (0., 0.4, 1.09)
    0.22 24;
  (* DroppedElement discs from earlier drops. *)
  Hb_geometry.disc_scene "dropped_0.glb" (-2.2, 1.5, 0.185) 0.55 0.09 40;
  Hb_geometry.disc_scene "dropped_1.glb" (0.4, 1.7, 0.185) 0.55 0.09 40;
  Hb_geometry.disc_scene "dropped_2.glb" (2.9, 1.3, 0.185) 0.55 0.09 40;
  Stroke_scene.text "lbl" (-1.8, 2.4, 1.6) (0.35, 0., 0.)
    (0., 0., 0.35) 0.056 "DRAG DROP";
  print_endline "picking_dragdrop_picking: 8 glb parts written"
