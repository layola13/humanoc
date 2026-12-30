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
   tools/glb.ml; run with cwd = this directory; generated
   .glb parts are gitignored, regenerated every render. *)
#use "../../tools/glb.ml";;

let pi = 4.0 *. atan 1.0

(* Lathe about scene Z: rings (radius, z, normal_r,
   normal_z) bottom -> top around centre (cx,cy). *)
let write_lathe path (cx, cy) segs rings =
  let nr = List.length rings in
  let vertex i j =
    let (r, z, n_r, n_z) = List.nth rings i in
    let th = 2.0 *. pi *. float_of_int j /. float_of_int segs in
    ((cx +. r *. cos th, cy +. r *. sin th, z),
     (n_r *. cos th, n_r *. sin th, n_z))
  in
  let vertices =
    List.concat_map
      (fun i -> List.init segs (fun j -> vertex i j))
      (List.init nr (fun i -> i))
  in
  let idx i j = i * segs + (j mod segs) in
  let triangles =
    List.concat_map
      (fun i ->
         List.concat_map
           (fun j ->
              [ (idx i j, idx i (j + 1), idx (i + 1) (j + 1));
                (idx i j, idx (i + 1) (j + 1), idx (i + 1) j) ])
           (List.init segs (fun j -> j)))
      (List.init (nr - 1) (fun i -> i))
  in
  Glb.write path vertices triangles

let disc path cx cy z r h =
  write_lathe path (cx, cy) 40
    [ (0., z, 0., -1.); (r, z, 0., -1.);
      (r, z +. h, 1., 0.); (0., z +. h, 0., 1.) ]

let () =
  (* 2D ground plane -> 3D board. *)
  Glb.write_box "board.glb" (0., 0., -0.03) (9., 5.6, 0.06) 0.;
  (* DraggableButton tile, raised at the left edge. *)
  Glb.write_box "button.glb" (-3.4, -1.7, 0.75)
    (1.7, 0.22, 0.85) 0.;
  Glb.write_box "button_post.glb" (-3.4, -1.55, 0.2)
    (0.18, 0.18, 0.4) 0.;
  (* GhostPreview disc (alpha 0.5 upstream -> pale matte),
     centred x=0; sweep bone carries it across the board. *)
  disc "ghost.glb" 0. 0.4 0.30 0.55 0.07;
  (* Pointer cone above the ghost, same sweep bone. *)
  write_lathe "cursor.glb" (0., 0.4) 24
    [ (0., 1.09, 0., -1.); (0.22, 1.64, 0.93, -0.37);
      (0., 1.64, 0., 1.) ];
  (* DroppedElement discs from earlier drops. *)
  disc "dropped_0.glb" (-2.2) 1.5 0.14 0.55 0.09;
  disc "dropped_1.glb" 0.4 1.7 0.14 0.55 0.09;
  disc "dropped_2.glb" 2.9 1.3 0.14 0.55 0.09;
  print_endline "picking_dragdrop_picking: 8 glb parts written"
