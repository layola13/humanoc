(* Bevy examples/picking/custom_hit_data.rs (MIT/Apache
   upstream) -> GLB parts. Upstream scene: red Cuboid,
   green Sphere ico(2), blue Cylinder (all default size 1)
   at x=-1.5/0/1.5, y=0.5, Pickable; Plane3d 30x30
   DARK_GRAY Pickable::IGNORE; PointLight (0,8,4);
   Camera3d (0,2.5,6) -> (0,0.3,0). A custom picking
   backend raycasts and attaches TriangleHitInfo
   { triangle_vertices } as HitData extra; gizmos draw a
   white arrow (hit point + normal*0.5) and the hovered
   triangle outline (enlarged 1.05, offset 0.025).
   Replay form (see .humanoc header): the three shapes,
   a white hit-triangle plate + normal arrow + hit dot
   sweeping across them on one pendulum bone. Bevy y-up
   -> bob z-up (x,y,z)->(x,-z,y) baked into positions:
   shapes at z=0.5, camera/light in the .humanoc.
   Parts are GLB (AGENTS.md default, not OBJ) via
   tools/glb.ml; run with cwd = this directory; generated
   .glb parts are gitignored, regenerated every render. *)
#use "../../tools/glb.ml";;

let pi = 4.0 *. atan 1.0

(* Lathe about scene Z: rings are (radius, z, normal_r,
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

(* UV sphere (upstream ico(2) tessellation approximated). *)
let write_sphere path (cx, cy, cz) r =
  let rings = 18 and segs = 28 in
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

(* Flat triangle plate in the XZ plane (thickness along Y),
   the hovered-triangle overlay stand-in. Points CCW seen
   from -Y (camera side). *)
let write_tri_plate path (ax, az) (bx, bz) (cx, cz) y t =
  let y0 = y -. t /. 2. and y1 = y +. t /. 2. in
  let v x yy z n = ((x, yy, z), n) in
  let front = (0., -1., 0.) and back = (0., 1., 0.) in
  let vertices =
    [ v ax y0 az front; v bx y0 bz front; v cx y0 cz front;
      v ax y1 az back; v bx y1 bz back; v cx y1 cz back ]
  in
  let triangles =
    [ (0, 1, 2); (3, 5, 4);
      (0, 3, 4); (0, 4, 1);
      (1, 4, 5); (1, 5, 2);
      (2, 5, 3); (2, 3, 0) ]
  in
  Glb.write path vertices triangles

let () =
  Glb.write_box "cuboid.glb" (-1.5, 0., 0.5) (1., 1., 1.) 0.;
  write_sphere "green_sphere.glb" (0., 0., 0.5) 0.5;
  (* Cylinder r=0.5 h=1 standing on the plane. *)
  write_lathe "cylinder.glb" (1.5, 0.) 36
    [ (0., 0., 0., -1.); (0.5, 0., 0., -1.);
      (0.5, 1., 1., 0.); (0., 1., 0., 1.) ];
  (* Plane3d 30x30 -> 14x9 board (frame-filling, noted). *)
  Glb.write_box "ground.glb" (0., 0., -0.02) (14., 9., 0.04) 0.;
  (* Hovered-triangle plate in front of the shapes (y=-0.62),
     centred on x=0; the sweep bone carries it across. *)
  write_tri_plate "hit_triangle.glb"
    (-0.34, 0.18) (0.34, 0.18) (0., 0.86) (-0.62) 0.03;
  (* Normal arrow: shaft + cone head pointing up (+Z scene,
     upstream normal*0.5 gizmo arrow). *)
  write_lathe "hit_arrow_shaft.glb" (0., -0.62) 12
    [ (0., 0.86, 0., -1.); (0.035, 0.86, 0., -1.);
      (0.035, 1.3, 1., 0.); (0., 1.3, 0., 1.) ];
  write_lathe "hit_arrow_head.glb" (0., -0.62) 16
    [ (0., 1.28, 0., -1.); (0.11, 1.28, 0., -1.);
      (0., 1.52, 0.85, 0.53) ];
  (* Hit dot at the triangle centre. *)
  write_sphere "hit_dot.glb" (0., -0.66, 0.52) 0.07;
  print_endline "picking_custom_hit_data: 8 glb parts written"
