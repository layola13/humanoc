(* Bevy examples/picking/debug_picking.rs (MIT/Apache
   upstream) -> GLB parts. Upstream is the simple_picking
   scene (white Circle r=4 base, click-spawned Cuboid 0.5
   srgb(124,144,255) stack, drag-rotate cubes, PointLight
   (4,8,4), Camera3d (-2.5,4.5,9) -> origin) plus
   DebugPickingPlugin: DebugPickingMode starts Normal,
   F3 cycles Disabled -> Normal -> Noisy -> Disabled,
   picking events are logged (Normal at debug level,
   Noisy at trace level) as the debug overlay/feedback.
   Replay form (see .humanoc header): base disc + 3-cube
   stack + pointer cone, three mode lamps in front
   (Disabled gray / Normal green / Noisy orange) dipping
   in turn by amplitude, and neon event-log bars behind
   rising/falling like log lines. Bevy y-up -> bob z-up
   (x,y,z)->(x,-z,y) baked into part positions.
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

let () =
  write_lathe "base.glb" (0., 0.) 64
    [ (0., 0., 0., -1.); (4., 0., 0., -1.);
      (4., 0.04, 1., 0.); (0., 0.04, 0., 1.) ];
  for n = 0 to 2 do
    Glb.write_box
      (Printf.sprintf "cube_%d.glb" n)
      (0., 0., 0.25 +. 0.55 *. float_of_int n)
      (0.5, 0.5, 0.5) 0.
  done;
  write_lathe "cursor.glb" (0., -1.5) 24
    [ (0., 2.05, 0., -1.); (0.2, 2.55, 0.93, -0.37);
      (0., 2.55, 0., 1.) ];
  (* Debug mode lamps: Disabled / Normal / Noisy tiles. *)
  Glb.write_box "mode_disabled.glb" (-1.8, -2.6, 0.8)
    (1.1, 0.18, 0.62) 0.;
  Glb.write_box "mode_normal.glb" (0., -2.6, 0.8)
    (1.1, 0.18, 0.62) 0.;
  Glb.write_box "mode_noisy.glb" (1.8, -2.6, 0.8)
    (1.1, 0.18, 0.62) 0.;
  (* Event-log bars behind the stack (debug/trace lines). *)
  for i = 0 to 4 do
    Glb.write_box
      (Printf.sprintf "log_bar_%d.glb" i)
      (-2.4 +. 1.2 *. float_of_int i, 2.2,
       0.7 +. 0.22 *. float_of_int (i mod 3))
      (0.85, 0.14, 0.16) 0.
  done;
  print_endline "picking_debug_picking: 13 glb parts written"
