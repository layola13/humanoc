(* Bevy examples/picking/draggable_slider.rs (MIT/Apache
   upstream) -> GLB parts. Upstream: a UI slider (track,
   SliderFill, thumb) demonstrating PointerCaptureMap:
   on PointerDragStart the pointer is captured to the
   slider entity (when CaptureEnabled) so dragging keeps
   working outside the slider bounds, fill brightens to
   COLOR_FILL_DRAGGING; PointerDrag updates the value
   from pointer position; PointerDragEnd releases the
   capture and restores COLOR_FILL.
   Replay form (see .humanoc header): 3D visualization --
   track bar, bright fill bar, thumb knob + pointer cone
   sweeping along (and past) the track on one pendulum
   bone, capture lamp lit, value bars behind.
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

let write_sphere path (cx, cy, cz) r =
  let rings = 16 and segs = 24 in
  let vertex i j =
    let phi = pi *. float_of_int i /. float_of_int rings in
    let th = 2.0 *. pi *. float_of_int j /. float_of_int segs in
    let n = (sin phi *. cos th, sin phi *. sin th, cos phi) in
    let (nx, ny, nz) = n in
    ((cx +. r *. nx, cy +. r *. ny, cz +. r *. nz), n)
  in
  let vertices =
    List.concat_map
      (fun i -> List.init segs (fun j -> vertex i j))
      (List.init (rings + 1) (fun i -> i))
  in
  let idx i j = i * segs + (j mod segs) in
  let triangles =
    List.concat_map
      (fun i ->
         List.concat_map
           (fun j ->
              [ (idx i j, idx (i + 1) j, idx (i + 1) (j + 1));
                (idx i j, idx (i + 1) (j + 1), idx i (j + 1)) ])
           (List.init segs (fun j -> j)))
      (List.init rings (fun i -> i))
  in
  Glb.write path vertices triangles

let () =
  Glb.write_box "board.glb" (0., 0., -0.03) (9.6, 5.2, 0.06) 0.;
  (* Slider track + end stops, standing facing camera. *)
  Glb.write_box "track.glb" (0., 0., 1.15) (6.4, 0.3, 0.42) 0.;
  Glb.write_box "stop_left.glb" (-3.35, 0., 1.15)
    (0.22, 0.36, 0.9) 0.;
  Glb.write_box "stop_right.glb" (3.35, 0., 1.15)
    (0.22, 0.36, 0.9) 0.;
  Glb.write_box "post_left.glb" (-2.8, 0.1, 0.5)
    (0.2, 0.2, 1.0) 0.;
  Glb.write_box "post_right.glb" (2.8, 0.1, 0.5)
    (0.2, 0.2, 1.0) 0.;
  (* SliderFill in dragging-bright colour, left half.
     Fill width cannot animate (no scale surface, noted
     in .humanoc); thumb motion carries the value. *)
  Glb.write_box "fill.glb" (-1.6, -0.19, 1.15)
    (3.2, 0.1, 0.3) 0.;
  (* Thumb knob + pointer cone, centred x=0; sweep bone
     carries them along and past the track ends (capture
     keeps the drag alive outside the bounds). *)
  write_sphere "thumb.glb" (0., -0.28, 1.15) 0.42;
  write_lathe "cursor.glb" (0., -0.75) 24
    [ (0., 1.95, 0., -1.); (0.22, 2.5, 0.93, -0.37);
      (0., 2.5, 0., 1.) ];
  (* Capture lamp + CaptureEnabled toggle tile. *)
  Glb.write_box "capture_lamp.glb" (-3.6, -1.8, 0.5)
    (1.15, 0.18, 0.62) 0.;
  Glb.write_box "capture_toggle.glb" (3.6, -1.8, 0.5)
    (1.15, 0.18, 0.62) 0.;
  (* Value readout bars behind the track. *)
  for i = 0 to 4 do
    Glb.write_box
      (Printf.sprintf "value_bar_%d.glb" i)
      (-2.4 +. 1.2 *. float_of_int i, 1.9,
       0.55 +. 0.24 *. float_of_int i)
      (0.8, 0.14, 0.16) 0.
  done;
  print_endline "picking_draggable_slider: 16 glb parts written"
