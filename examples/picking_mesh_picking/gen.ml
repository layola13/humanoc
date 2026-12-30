(* Bevy examples/picking/mesh_picking.rs (MIT/Apache
   upstream) -> GLB parts. Upstream: MeshPickingPlugin;
   9 shapes (Cuboid, Tetrahedron, Capsule3d, Torus,
   Cylinder, Cone, ConicalFrustum, Sphere ico(5),
   Sphere uv(32,18), all default size) in a row
   x=-7..7, y=2, z=2.5, rotX(-PI/4), white material,
   PointerOver -> CYAN_300, PointerPress -> YELLOW_300,
   PointerOut/Release restore, PointerDrag rotates;
   7 extrusions (Rectangle, Capsule2d, Annulus, Circle,
   Ellipse, RegularPolygon, Triangle2d, depth 1) at
   x=-8..8, y=2, z=-2.5; Plane3d 50x50 GRAY_300
   Pickable::IGNORE; PointLight (8,16,8) intensity 1e7
   range 100 shadows; Camera3d (0,7,14) -> (0,1,0);
   all shapes rotate_y(dt/2); gizmo hit sphere r=0.05
   RED_500 + arrow normal*0.5 PINK_100 at nearest hit.
   Replay form (see .humanoc header): both rows, every
   shape on its own rotate bone, red hit dot + pink
   normal arrow sweeping the front row, hover (cyan) and
   pressed (yellow) state colours baked on two shapes.
   Bevy y-up -> bob z-up (x,y,z)->(x,-z,y): front row
   y=-2.5, back row y=2.5, shapes z=2, camera/light in
   the .humanoc. Upstream rotX(-PI/4) initial tilt is
   not baked (rotate bones start level, noted).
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

let write_sphere path (cx, cy, cz) r rings segs =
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

(* Capsule3d default: r=0.5, half_length=0.5, axis Z scene
   (bevy axis Y -> scene Z). Lathe profile with round caps. *)
let write_capsule path (cx, cy, cz) =
  let cap =
    List.init 7 (fun i ->
      let phi = pi *. float_of_int i /. 12. in
      (0.5 *. sin phi, cz -. 0.5 -. 0.5 *. cos phi,
       sin phi, -. cos phi))
  in
  let top =
    List.init 7 (fun i ->
      let phi = pi *. float_of_int (i + 6) /. 12. in
      (0.5 *. sin phi, cz +. 0.5 -. 0.5 *. cos phi,
       sin phi, -. cos phi))
  in
  write_lathe path (cx, cy) 28 (cap @ top)

(* Torus default: major r=1, minor r=0.25 scaled 0.5 to sit
   in the row (upstream major 1 overlaps neighbours at
   spacing 1.75 only slightly; kept 0.62/0.2, noted).
   Ring in scene XZ plane (bevy XY -> scene XZ). *)
let write_torus path (cx, cy, cz) big small =
  let nu = 36 and nv = 16 in
  let vertex i j =
    let u = 2.0 *. pi *. float_of_int i /. float_of_int nu in
    let v = 2.0 *. pi *. float_of_int j /. float_of_int nv in
    let ring = big +. small *. cos v in
    ((cx +. ring *. cos u, cy +. small *. sin v,
      cz +. ring *. sin u),
     (cos v *. cos u, sin v, cos v *. sin u))
  in
  let vertices =
    List.concat_map
      (fun i -> List.init nv (fun j -> vertex i j))
      (List.init nu (fun i -> i))
  in
  let idx i j = (i mod nu) * nv + (j mod nv) in
  let triangles =
    List.concat_map
      (fun i ->
         List.concat_map
           (fun j ->
              [ (idx i j, idx (i + 1) (j + 1), idx (i + 1) j);
                (idx i j, idx i (j + 1), idx (i + 1) (j + 1)) ])
           (List.init nv (fun j -> j)))
      (List.init nu (fun i -> i))
  in
  Glb.write path vertices triangles

(* Tetrahedron default (circumradius 1 scaled 0.62). *)
let write_tetra path (cx, cy, cz) s =
  let raw =
    [ (1., 1., 1.); (1., -1., -1.); (-1., 1., -1.);
      (-1., -1., 1.) ]
  in
  let verts =
    Array.of_list
      (List.map
         (fun (x, y, z) ->
            (cx +. s *. x /. 1.732, cy +. s *. y /. 1.732,
             cz +. s *. z /. 1.732))
         raw)
  in
  let faces = [ (0, 1, 2); (0, 3, 1); (0, 2, 3); (1, 3, 2) ] in
  let sub (a, b, c) (d, e, f) = (a -. d, b -. e, c -. f) in
  let cross (a, b, c) (d, e, f) =
    (b *. f -. c *. e, c *. d -. a *. f, a *. e -. b *. d)
  in
  let vertices =
    List.concat_map
      (fun (a, b, c) ->
         let n0 = cross (sub verts.(b) verts.(a))
                    (sub verts.(c) verts.(a)) in
         let (nx, ny, nz) = n0 in
         let l = sqrt (nx *. nx +. ny *. ny +. nz *. nz) in
         let n = (nx /. l, ny /. l, nz /. l) in
         [ (verts.(a), n); (verts.(b), n); (verts.(c), n) ])
      faces
  in
  let triangles =
    List.mapi (fun i _ -> (3 * i, 3 * i + 1, 3 * i + 2)) faces
  in
  Glb.write path vertices triangles

(* Convex polygon profile in XZ extruded along Y (depth d),
   centre (cx,cy,cz); profile points CCW in XZ seen from -Y
   is CW in (x,z) math orientation -- caller passes points
   in increasing angle, winding fixed below. *)
let write_prism path (cx, cy, cz) d profile =
  let n = List.length profile in
  let pts = Array.of_list profile in
  let y0 = cy -. d /. 2. and y1 = cy +. d /. 2. in
  let front i =
    let (x, z) = pts.(i) in
    ((cx +. x, y0, cz +. z), (0., -1., 0.))
  in
  let back i =
    let (x, z) = pts.(i) in
    ((cx +. x, y1, cz +. z), (0., 1., 0.))
  in
  let side i =
    let (x0, z0) = pts.(i) and (x1, z1) = pts.((i + 1) mod n) in
    let dx = x1 -. x0 and dz = z1 -. z0 in
    let l = sqrt (dx *. dx +. dz *. dz) in
    (* outward for CCW (x,z) profile *)
    let nrm = (dz /. l, 0., -. dx /. l) in
    [ ((cx +. x0, y0, cz +. z0), nrm);
      ((cx +. x1, y0, cz +. z1), nrm);
      ((cx +. x1, y1, cz +. z1), nrm);
      ((cx +. x0, y1, cz +. z0), nrm) ]
  in
  let vertices =
    List.init n front @ List.init n back
    @ List.concat_map side (List.init n (fun i -> i))
  in
  let fan base flip =
    List.init (n - 2) (fun i ->
      if flip then (base, base + i + 2, base + i + 1)
      else (base, base + i + 1, base + i + 2))
  in
  let sides =
    List.concat_map
      (fun i ->
         let b = 2 * n + 4 * i in
         [ (b, b + 2, b + 1); (b, b + 3, b + 2) ])
      (List.init n (fun i -> i))
  in
  Glb.write path vertices (fan 0 false @ fan n true @ sides)

let polygon n r =
  List.init n (fun i ->
    let a = 2.0 *. pi *. float_of_int i /. float_of_int n
            +. pi /. 2. in
    (r *. cos a, r *. sin a))

let ellipse n rx rz =
  List.init n (fun i ->
    let a = 2.0 *. pi *. float_of_int i /. float_of_int n in
    (rx *. cos a, rz *. sin a))

(* Annulus extrusion: outer r=0.5 inner r=0.3 depth 1. *)
let write_annulus path (cx, cy, cz) =
  let segs = 36 and d = 1. in
  let y0 = cy -. d /. 2. and y1 = cy +. d /. 2. in
  let ring r y nrm =
    List.init segs (fun i ->
      let a = 2.0 *. pi *. float_of_int i /. float_of_int segs in
      ((cx +. r *. cos a, y, cz +. r *. sin a), nrm a))
  in
  let out_n a = (cos a, 0., sin a) in
  let in_n a = (-. cos a, 0., -. sin a) in
  let vertices =
    ring 0.5 y0 out_n @ ring 0.5 y1 out_n
    @ ring 0.3 y0 in_n @ ring 0.3 y1 in_n
    @ ring 0.5 y0 (fun _ -> (0., -1., 0.))
    @ ring 0.3 y0 (fun _ -> (0., -1., 0.))
    @ ring 0.5 y1 (fun _ -> (0., 1., 0.))
    @ ring 0.3 y1 (fun _ -> (0., 1., 0.))
  in
  let quad_strip b0 b1 flip =
    List.concat_map
      (fun i ->
         let j = (i + 1) mod segs in
         if flip then
           [ (b0 + i, b1 + i, b1 + j); (b0 + i, b1 + j, b0 + j) ]
         else
           [ (b0 + i, b0 + j, b1 + j); (b0 + i, b1 + j, b1 + i) ])
      (List.init segs (fun i -> i))
  in
  let s = segs in
  let triangles =
    quad_strip 0 s true         (* outer wall *)
    @ quad_strip (2 * s) (3 * s) false  (* inner wall *)
    @ quad_strip (4 * s) (5 * s) false  (* front ring *)
    @ quad_strip (6 * s) (7 * s) true   (* back ring *)
  in
  Glb.write path vertices triangles

let () =
  let fy = -2.5 and by = 2.5 and z = 2. in
  let fx i = -7. +. 14. *. float_of_int i /. 8. in
  let bx i = -8. +. 16. *. float_of_int i /. 6. in
  (* Front row: 9 shapes. *)
  Glb.write_box "shape_cuboid.glb" (fx 0, fy, z) (1., 1., 1.) 0.;
  write_tetra "shape_tetrahedron.glb" (fx 1, fy, z) 0.85;
  write_capsule "shape_capsule.glb" (fx 2, fy, z);
  write_torus "shape_torus.glb" (fx 3, fy, z) 0.62 0.2;
  write_lathe "shape_cylinder.glb" (fx 4, fy) 32
    [ (0., z -. 0.5, 0., -1.); (0.5, z -. 0.5, 0., -1.);
      (0.5, z +. 0.5, 1., 0.); (0., z +. 0.5, 0., 1.) ];
  write_lathe "shape_cone.glb" (fx 5, fy) 32
    [ (0., z -. 0.5, 0., -1.); (0.5, z -. 0.5, 0., -1.);
      (0., z +. 0.5, 0.89, 0.45) ];
  write_lathe "shape_frustum.glb" (fx 6, fy) 32
    [ (0., z -. 0.5, 0., -1.); (0.5, z -. 0.5, 0., -1.);
      (0.25, z +. 0.5, 0.97, 0.24); (0., z +. 0.5, 0., 1.) ];
  write_sphere "shape_sphere_ico.glb" (fx 7, fy, z) 0.5 14 20;
  write_sphere "shape_sphere_uv.glb" (fx 8, fy, z) 0.5 18 32;
  (* Back row: 7 extrusions, depth 1 along Y. *)
  write_prism "extr_rectangle.glb" (bx 0, by, z) 1.
    [ (-0.5, -0.5); (0.5, -0.5); (0.5, 0.5); (-0.5, 0.5) ];
  write_prism "extr_capsule.glb" (bx 1, by, z) 1.
    (ellipse 28 0.5 0.75);
  write_annulus "extr_annulus.glb" (bx 2, by, z);
  write_prism "extr_circle.glb" (bx 3, by, z) 1.
    (ellipse 36 0.5 0.5);
  write_prism "extr_ellipse.glb" (bx 4, by, z) 1.
    (ellipse 36 0.75 0.4);
  write_prism "extr_polygon.glb" (bx 5, by, z) 1.
    (polygon 6 0.5);
  write_prism "extr_triangle.glb" (bx 6, by, z) 1.
    (polygon 3 0.58);
  (* Ground plane 50x50 -> 34x20 board, Pickable::IGNORE. *)
  Glb.write_box "ground.glb" (0., 0., -0.02) (34., 20., 0.04) 0.;
  (* Hit dot (upstream gizmo sphere r=0.05, enlarged) +
     pink normal arrow, sweeping the front row. *)
  write_sphere "hit_dot.glb" (0., fy -. 0.72, z) 0.14 12 18;
  write_lathe "hit_arrow_shaft.glb" (0., fy -. 0.72) 10
    [ (0., z +. 0.1, 0., -1.); (0.04, z +. 0.1, 0., -1.);
      (0.04, z +. 0.62, 1., 0.); (0., z +. 0.62, 0., 1.) ];
  write_lathe "hit_arrow_head.glb" (0., fy -. 0.72) 14
    [ (0., z +. 0.6, 0., -1.); (0.13, z +. 0.6, 0., -1.);
      (0., z +. 0.9, 0.85, 0.53) ];
  print_endline "picking_mesh_picking: 20 glb parts written"
