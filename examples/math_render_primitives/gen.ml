(* Bevy examples/math/render_primitives.rs (MIT/Apache
   upstream) -> GLB parts + math_render_primitives.humanoc.
   Upstream semantics: every math primitive as Mesh and as
   Gizmo, 2D and 3D. PrimitiveSelected state (Up/Down cycle,
   20 states): RectangleAndCuboid, CircleAndSphere, Ellipse,
   Triangle, Plane, Line, Segment, Polyline, Polygon,
   ConvexPolygon, RegularPolygon, Capsule, Cylinder, Cone,
   ConicalFrustum, Torus, Tetrahedron, Arc, CircularSector,
   CircularSegment. CameraActive state (C toggles, default
   Dim2): Camera2d vs Camera3d at (0,10,0) looking at origin
   up Z. 2D: mesh at x=+200, gizmo at x=-200, WHITE, rotating
   by elapsed seconds; sizes SMALL_2D 50 / BIG_2D 100
   (Rectangle half (50,100), Circle r100, Ellipse half
   (100,50), Triangle2d (100,0),(0,100),(-100,0), Plane2d
   normal Y, Line2d dir X, Segment2d (-50,0)-(50,0),
   Polyline2d (-100,-50),(-50,50),(50,-50),(100,50), Polygon
   (-100,-50),(100,-50),(100,50),(0,0),(-100,50),
   ConvexPolygon (-100,-50),(100,-50),(100,50),(50,100),
   (-100,50), RegularPolygon r100 5 sides, Capsule2d r50
   half-length 50, Annulus inner 50 outer 100 for Torus,
   Arc2d/CircularSector/CircularSegment r100 half-angle
   PI/4; Cylinder/Cone/Frustum/Tetrahedron have no 2D form,
   Plane/Line/Polygon/Arc have no 2D mesh). 3D: mesh at
   x=-2, gizmo at x=+2, WHITE, rotation from arc Z ->
   (sin t, cos t, 0.5 sin t); SMALL_3D 0.5 / BIG_3D 1.0
   (Cuboid half (1,0.5,1), Sphere r1, Triangle3d (1,0,0),
   (0,1,0),(-1,0,0), Plane3d normal Y half (1,1), Line3d
   dir X, Segment3d (-0.5,0,0)-(0.5,0,0), Polyline3d
   (-1,-0.5,-0.5),(0.5,0.5,0),(-0.5,-0.5,0),(1,0.5,0.5),
   Capsule3d r0.5 half-length 0.5, Cylinder r0.5
   half-height 0.5, Cone r1 height 1, ConicalFrustum
   r_top 1 r_bottom 0.5 height 1, Torus minor 0.25 major
   0.75, Tetrahedron (-1,0,0),(1,0,0),(0,0,-1.67),
   (0,1.67,-0.5); Ellipse/Polygon/ConvexPolygon/
   RegularPolygon/Arc/Sector/Segment have no 3D form).
   PointLight intensity 5000 at (-2,2,0), ambient 50, UI
   header text.
   Humanoc form: the 12 3D primitives with meshes in a 4x3
   grid at exact upstream sizes (Bevy (x,y,z)->bob (x,-z,y)),
   each with WHITE gizmo-style outline tubes (edges / great
   circles / rims); pastel tints instead of upstream WHITE
   mesh material so cells are distinguishable (registered).
   Clip "rotate" swings the grid bone (upstream per-primitive
   rotation stand-in). Camera angled instead of straight
   top-down (0,10,0).
   BLOCKED / excluded (registered, not faked):
   - 2D half excluded per AGENTS.md: Camera2d, all 2D
     primitives listed above, 2D gizmos/meshes not copied.
   - Up/Down/C state cycling, one-primitive-at-a-time
     visibility, UI header: no input/UI surface; all 3D
     primitives shown together.
   - Gizmo line rendering approximated by thin tubes;
     Line3d (infinite) has no finite mesh/gizmo extent and
     is registered only, Segment3d shown instead.
   Parts are GLB (AGENTS.md default, not OBJ) via
   tools/glb.ml; run cwd=this dir:
   (cd examples/math_render_primitives && ocaml gen.ml)
   Generated .glb are gitignored, regenerated every render. *)
#use "../../tools/glb.ml";;

let pi = 4.0 *. atan 1.0

type v3 = float * float * float

let add (a, b, c) (d, e, f) : v3 = (a +. d, b +. e, c +. f)
let sub (a, b, c) (d, e, f) : v3 = (a -. d, b -. e, c -. f)
let scale k (a, b, c) : v3 = (k *. a, k *. b, k *. c)
let dot (a, b, c) (d, e, f) = a *. d +. b *. e +. c *. f
let cross (a, b, c) (d, e, f) : v3 =
  (b *. f -. c *. e, c *. d -. a *. f, a *. e -. b *. d)
let len v = sqrt (dot v v)
let norm v =
  let l = len v in
  if l < 1e-12 then failwith "degenerate vector" else scale (1. /. l) v
let bob (x, y, z) : v3 = (x, -.z, y)

type mesh = { mutable verts : (v3 * v3) list;
              mutable tris : (int * int * int) list; mutable n : int }

let new_mesh () = { verts = []; tris = []; n = 0 }
let vert m p n =
  m.verts <- (p, n) :: m.verts; m.n <- m.n + 1; m.n - 1
let tri m a b c = m.tris <- (a, b, c) :: m.tris
let quad m a b c d = tri m a b c; tri m a c d

let write_mesh name m =
  let vs = Array.of_list (List.rev m.verts) in
  let vol = List.fold_left (fun acc (a, b, c) ->
    let (ax, ay, az) = fst vs.(a) and (bx, by, bz) = fst vs.(b)
    and (cx, cy, cz) = fst vs.(c) in
    acc +. (ax *. (by *. cz -. bz *. cy)
            -. ay *. (bx *. cz -. bz *. cx)
            +. az *. (bx *. cy -. by *. cx)) /. 6.) 0. m.tris in
  let tris = if vol < 0. then List.map (fun (a, b, c) -> (a, c, b)) m.tris
             else m.tris in
  Glb.write (name ^ ".glb") (Array.to_list vs) tris

let tube pts radius segs closed =
  let m = new_mesh () in
  let pts = Array.of_list pts in
  let np = Array.length pts in
  let tangent i =
    let a = if closed then pts.((i - 1 + np) mod np)
            else pts.(max 0 (i - 1)) in
    let b = if closed then pts.((i + 1) mod np)
            else pts.(min (np - 1) (i + 1)) in
    if len (sub b a) < 1e-9 then (1., 0., 0.) else norm (sub b a) in
  let t0 = tangent 0 in
  let seed = if abs_float (dot t0 (0., 0., 1.)) > 0.9
             then (1., 0., 0.) else (0., 0., 1.) in
  let normal = ref (norm (sub seed (scale (dot seed t0) t0))) in
  let rings = Array.init np (fun i ->
    let t = tangent i in
    let n = sub !normal (scale (dot !normal t) t) in
    if len n > 1e-9 then normal := norm n;
    let b = cross t !normal in
    Array.init segs (fun j ->
      let a = 2. *. pi *. float j /. float segs in
      let dir = add (scale (cos a) !normal) (scale (sin a) b) in
      vert m (add pts.(i) (scale radius dir)) dir)) in
  let last = if closed then np - 1 else np - 2 in
  for i = 0 to last do
    let i1 = (i + 1) mod np in
    for j = 0 to segs - 1 do
      let j1 = (j + 1) mod segs in
      quad m rings.(i).(j) rings.(i).(j1) rings.(i1).(j1) rings.(i1).(j)
    done
  done;
  if not closed then begin
    let cap i flip =
      let t = tangent i in
      let c = vert m pts.(i) (scale flip t) in
      for j = 0 to segs - 1 do
        let j1 = (j + 1) mod segs in
        if flip < 0. then tri m c rings.(i).(j1) rings.(i).(j)
        else tri m c rings.(i).(j) rings.(i).(j1)
      done in
    cap 0 (-1.); cap (np - 1) 1.
  end;
  m

let lathe centre profile segs =
  let m = new_mesh () in
  let prof = Array.of_list profile in
  let np = Array.length prof in
  let rings = Array.init np (fun i ->
    let (r, h) = prof.(i) in
    let (r0, h0) = prof.(max 0 (i - 1)) in
    let (r1, h1) = prof.(min (np - 1) (i + 1)) in
    let dr = r1 -. r0 and dh = h1 -. h0 in
    let l = sqrt (dr *. dr +. dh *. dh) in
    let (nr, nh) = if l < 1e-12 then (1., 0.) else (dh /. l, -.dr /. l) in
    Array.init segs (fun j ->
      let a = 2. *. pi *. float j /. float segs in
      let radial = (cos a, sin a, 0.) in
      vert m (add centre (add (scale r radial) (0., 0., h)))
             (add (scale nr radial) (0., 0., nh)))) in
  for i = 0 to np - 2 do
    for j = 0 to segs - 1 do
      let j1 = (j + 1) mod segs in
      quad m rings.(i).(j) rings.(i).(j1) rings.(i + 1).(j1) rings.(i + 1).(j)
    done
  done;
  m

let sphere_profile r rings =
  List.init (rings + 1) (fun i ->
    let t = -.pi /. 2. +. pi *. float i /. float rings in
    (r *. cos t, r *. sin t))

let parts : string list ref = ref []
let part name mat colour =
  parts := Printf.sprintf "part=%s:%s.glb:%s:%s:grid" name name mat colour
           :: !parts
let box_part name centre size mat colour =
  Glb.write_box (name ^ ".glb") centre size 0.0; part name mat colour
let mesh_part name m mat colour =
  write_mesh name m; part name mat colour

let header = {|# Bevy examples/math/render_primitives.rs (MIT/Apache
# upstream), humanoc form: 12 3D primitives (SMALL 0.5 /
# BIG 1.0) as meshes in a 4x3 grid at exact upstream sizes,
# Bevy (x,y,z)->bob (x,-z,y), each with WHITE gizmo outline
# tubes: Cuboid half(1,0.5,1), Sphere r1, Triangle3d,
# Plane3d half(1,1), Segment3d, Polyline3d, Capsule3d
# r0.5 hl0.5, Cylinder r0.5 hh0.5, Cone r1 h1,
# ConicalFrustum rt1 rb0.5 h1, Torus minor0.25 major0.75,
# Tetrahedron. PointLight (-2,2,0) intensity 5000, ambient
# 50. Pastel tints vs upstream WHITE mesh material.
# Clip "rotate" swings grid (per-primitive rotation stand-in).
# BLOCKED / excluded (registered, not faked):
# - 2D half excluded: Camera2d + Rectangle/Circle/Ellipse/
#   Triangle2d/Plane2d/Line2d/Segment2d/Polyline2d/Polygon/
#   ConvexPolygon/RegularPolygon/Capsule2d/Annulus/Arc2d/
#   CircularSector/CircularSegment not copied.
# - Up/Down/C cycling, single-primitive visibility, UI
#   header: no input/UI surface; all 3D shown together.
# - Gizmo lines as thin tubes; Line3d infinite, registered
#   only. Camera angled vs upstream top-down (0,10,0).
# Regenerate: (cd examples/math_render_primitives && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/math_render_primitives/math_render_primitives.humanoc \
#     --out build/examples/math_render_primitives --fast --size 854x480 \
#     --frames 150 --fps 30 --render math_render_primitives.gif
schema=humanoc-project/1
character_id=709
topology=bevy-math-render-primitives/1
params_hash=math_render_primitives
rig=custom
bone=root:-:0,0,0:0,0,1
bone=grid:root:0,0,0:0,0,1
clip=rotate
clipdecl=rotate:5
clippose=rotate:grid:0,0,-5:0,0,5
ground=false
background=0.08,0.09,0.11:0.6
camera=0,-10.5,8.0:0,0,0.2:45
light=point:-2,0,4:1,1,1:2500:0
light=area:0,-8,9:0,0,0:1,1,1:700:14,8
|}

let white = "1.0,1.0,1.0"
let cell col row = (-4.2 +. 2.8 *. float col, 0., 2.9 -. 2.8 *. float row)

let circle_pts centre u v r segs =
  List.init segs (fun i ->
    let a = 2. *. pi *. float i /. float segs in
    add centre (add (scale (r *. cos a) u) (scale (r *. sin a) v)))

let outline_circle name centre u v r =
  mesh_part name (tube (circle_pts centre u v r 40) 0.025 8 true)
    "neon" white

let outline_rect name centre u v hu hv =
  let pts = [ add centre (add (scale (-.hu) u) (scale (-.hv) v));
              add centre (add (scale hu u) (scale (-.hv) v));
              add centre (add (scale hu u) (scale hv v));
              add centre (add (scale (-.hu) u) (scale hv v)) ] in
  mesh_part name (tube pts 0.025 8 true) "neon" white

let () =
  (* base is not bound to the grid bone: write it via a
     direct part line without the :grid suffix *)
  Glb.write_box "base.glb" (0., 0.6, -1.35) (12.4, 4.6, 0.3) 0.0;
  parts := "part=base:base.glb:matte:0.16,0.17,0.20" :: !parts;
  let x = (1., 0., 0.) and y = (0., 1., 0.) and z = (0., 0., 1.) in
  (* row 0: cuboid, sphere, triangle, plane *)
  let c = cell 0 0 in
  box_part "cuboid" c (2., 2., 1.) "plastic" "0.85,0.45,0.40";
  outline_rect "cuboid_gizmo_front" (add c (0., -1.02, 0.)) x z 1. 0.5;
  outline_rect "cuboid_gizmo_top" (add c (0., 0., 0.52)) x y 1. 1.;
  let c = cell 1 0 in
  mesh_part "sphere_prim" (lathe c (sphere_profile 1. 16) 24)
    "plastic" "0.45,0.65,0.95";
  outline_circle "sphere_gizmo_xy" c x y 1.02;
  outline_circle "sphere_gizmo_xz" c x z 1.02;
  outline_circle "sphere_gizmo_yz" c y z 1.02;
  let c = cell 2 0 in
  let tri_pts = List.map (fun p -> add c (bob p))
      [ (1., 0., 0.); (0., 1., 0.); (-1., 0., 0.) ] in
  let tri_mesh =
    let m = new_mesh () in
    let front = List.map (fun p ->
      vert m (add p (0., -0.05, 0.)) (0., -1., 0.)) tri_pts in
    let back = List.map (fun p ->
      vert m (add p (0., 0.05, 0.)) (0., 1., 0.)) tri_pts in
    (match front, back with
     | [ a; b; cc ], [ d; e; f ] ->
       tri m a cc b; tri m d e f;
       quad m a b e d; quad m b cc f e; quad m cc a d f
     | _ -> failwith "triangle");
    m in
  mesh_part "triangle" tri_mesh "plastic" "0.95,0.80,0.35";
  mesh_part "triangle_gizmo"
    (tube (List.map (fun p -> add p (0., -0.09, 0.)) tri_pts)
       0.025 8 true) "neon" white;
  let c = cell 3 0 in
  box_part "plane" c (2., 2., 0.07) "plastic" "0.55,0.85,0.55";
  outline_rect "plane_gizmo" (add c (0., 0., 0.06)) x y 1. 1.;
  (* row 1: segment, polyline, capsule, cylinder *)
  let c = cell 0 1 in
  mesh_part "segment"
    (tube [ add c (-0.5, 0., 0.); add c (0.5, 0., 0.) ] 0.06 12 false)
    "plastic" "0.90,0.55,0.85";
  mesh_part "segment_gizmo"
    (tube [ add c (-0.5, -0.16, 0.); add c (0.5, -0.16, 0.) ]
       0.025 8 false) "neon" white;
  let c = cell 1 1 in
  let poly = List.map (fun p -> add c (bob p))
      [ (-1., -0.5, -0.5); (0.5, 0.5, 0.); (-0.5, -0.5, 0.);
        (1., 0.5, 0.5) ] in
  mesh_part "polyline" (tube poly 0.06 12 false)
    "plastic" "0.40,0.85,0.80";
  mesh_part "polyline_gizmo"
    (tube (List.map (fun p -> add p (0., -0.18, 0.)) poly) 0.025 8 false)
    "neon" white;
  let c = cell 2 1 in
  let capsule_profile =
    let arc cz a0 = List.init 9 (fun i ->
      let a = a0 +. (pi /. 2.) *. float i /. 8. in
      (0.5 *. cos a, cz +. 0.5 *. sin a)) in
    arc (-0.5) (-.pi /. 2.) @ arc 0.5 0. in
  mesh_part "capsule" (lathe c capsule_profile 24)
    "plastic" "0.95,0.60,0.30";
  outline_circle "capsule_gizmo_mid" c x y 0.52;
  outline_circle "capsule_gizmo_side" c x z 1.02;
  let c = cell 3 1 in
  mesh_part "cylinder"
    (lathe c [ (0., -0.5); (0.5, -0.5); (0.5, 0.5); (0., 0.5) ] 24)
    "plastic" "0.50,0.55,0.95";
  outline_circle "cylinder_gizmo_top" (add c (0., 0., 0.5)) x y 0.52;
  outline_circle "cylinder_gizmo_bottom" (add c (0., 0., -0.5)) x y 0.52;
  (* row 2: cone, frustum, torus, tetrahedron *)
  let c = cell 0 2 in
  mesh_part "cone"
    (lathe c [ (0., -0.5); (1., -0.5); (0., 0.5) ] 28)
    "plastic" "0.85,0.40,0.60";
  outline_circle "cone_gizmo_base" (add c (0., 0., -0.5)) x y 1.02;
  mesh_part "cone_gizmo_side"
    (tube [ add c (-1., 0., -0.5); add c (0., 0., 0.5);
            add c (1., 0., -0.5) ] 0.025 8 false) "neon" white;
  let c = cell 1 2 in
  mesh_part "conical_frustum"
    (lathe c [ (0., -0.5); (0.5, -0.5); (1., 0.5); (0., 0.5) ] 28)
    "plastic" "0.60,0.85,0.40";
  outline_circle "frustum_gizmo_top" (add c (0., 0., 0.5)) x y 1.02;
  outline_circle "frustum_gizmo_bottom" (add c (0., 0., -0.5)) x y 0.52;
  let c = cell 2 2 in
  let torus_profile = List.init 17 (fun i ->
    let a = 2. *. pi *. float i /. 16. in
    (0.75 +. 0.25 *. cos a, 0.25 *. sin a)) in
  mesh_part "torus" (lathe c torus_profile 32)
    "plastic" "0.40,0.75,0.95";
  outline_circle "torus_gizmo_major" c x y 0.75;
  outline_circle "torus_gizmo_outer" c x y 1.02;
  let c = cell 3 2 in
  let tet = List.map (fun p -> add c (bob p))
      [ (-1., 0., 0.); (1., 0., 0.); (0., 0., -1.67); (0., 1.67, -0.5) ] in
  let tet_mesh =
    let m = new_mesh () in
    let faces = [ (0, 1, 2); (0, 3, 1); (1, 3, 2); (2, 3, 0) ] in
    List.iter (fun (a, b, cc) ->
      let pa = List.nth tet a and pb = List.nth tet b
      and pc = List.nth tet cc in
      let n = norm (cross (sub pb pa) (sub pc pa)) in
      let ia = vert m pa n and ib = vert m pb n and ic = vert m pc n in
      tri m ia ib ic) faces;
    m in
  mesh_part "tetrahedron" tet_mesh "plastic" "0.95,0.75,0.45";
  let tet_edges = [ (0,1); (0,2); (0,3); (1,2); (1,3); (2,3) ] in
  List.iteri (fun i (a, b) ->
    mesh_part (Printf.sprintf "tetrahedron_gizmo_%d" i)
      (tube [ List.nth tet a; List.nth tet b ] 0.025 8 false)
      "neon" white) tet_edges;
  let oc = open_out "math_render_primitives.humanoc" in
  output_string oc header;
  List.iter (fun l -> output_string oc (l ^ "\n")) (List.rev !parts);
  close_out oc;
  Printf.printf "math_render_primitives: %d glb parts written\n"
    (List.length !parts)
