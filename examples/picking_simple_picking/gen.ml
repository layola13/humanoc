(* Bevy examples/picking/simple_picking.rs (MIT/Apache upstream)
   -> GLB parts. Upstream: white Circle r=4 base, PointLight
   (4,8,4) shadows, Camera3d (-2.5,4.5,9) -> origin; a UI text
   "Click Me to get a box / Drag cubes to rotate" whose click
   spawns a Cuboid 0.5 srgb(124,144,255) at
   (0, 0.25 + 0.55*n, 0) and whose hover turns the text
   CYAN_400; spawned cubes rotate on PointerDrag
   (rotate_y dx*0.02, rotate_x dy*0.02).
   Replay form (see .humanoc header): base disc + a stack of
   4 spawned cubes rotating on drag bones (top cube most),
   a pointer cone sweeping over the stack, and a cyan click
   tile standing in for the UI text button. Bevy y-up ->
   bob z-up (x,y,z)->(x,-z,y) baked into part positions.
   Parts are GLB (AGENTS.md default, not OBJ) via
   tools/glb.ml; run with cwd = this directory; generated
   .glb parts are gitignored, regenerated every render. *)
#use "../../tools/glb.ml";;

let pi = 4.0 *. atan 1.0

(* Lathe about scene Z: rings are (radius, z, normal_r, normal_z)
   bottom -> top around centre (cx,cy); r=0 rings close caps. *)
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
  (* Circle r=4 base, thin closed disc at z=0. *)
  write_lathe "base.glb" (0., 0.) 64
    [ (0., 0., 0., -1.); (4., 0., 0., -1.);
      (4., 0.04, 1., 0.); (0., 0.04, 0., 1.) ];
  (* 4 spawned cubes, upstream stack heights 0.25+0.55*n. *)
  for n = 0 to 3 do
    Glb.write_box
      (Printf.sprintf "cube_%d.glb" n)
      (0., 0., 0.25 +. 0.55 *. float_of_int n)
      (0.5, 0.5, 0.5) 0.
  done;
  (* Pointer cone, tip down, sweeping over the stack. *)
  write_lathe "cursor.glb" (0., -1.5) 24
    [ (0., 2.35, 0., -1.); (0.2, 2.85, 0.93, -0.37);
      (0., 2.85, 0., 1.) ];
  (* Click tile: replay stand-in for the UI text button. *)
  Glb.write_box "click_tile.glb" (-2.6, -2.2, 0.55)
    (1.4, 0.18, 0.7) 0.;
  print_endline "picking_simple_picking: 7 glb parts written"
