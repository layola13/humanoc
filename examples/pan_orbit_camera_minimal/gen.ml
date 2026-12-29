(* Bevy examples/camera/pan_orbit_camera_minimal.rs -> GLB parts
   (MIT/Apache upstream, attribution retained). Upstream scene is
   one external PlaneEngine glTF (bevy_asset_files) at the origin
   under a PanOrbitCamera at Bevy (0,0,1); that asset is not in
   this repo and is registered blocked in the .humanoc, so the
   subject here is a procedural radial-engine stand-in (9
   cylinders around a hub, axis along bob Y = Bevy -Z..Z, front
   facing the camera at bob (0,-1,0)), radius 0.34 so it fills
   the fov-45 frame at distance 1 like the upstream model.
   Bevy y-up -> bob z-up: (x,y,z)->(x,-z,y); parts below are
   already in scene Z-up coordinates. Default part format is
   GLB, not OBJ (AGENTS.md), via tools/glb.ml; run with cwd =
   this directory (tools/humanoc.ml does that on every
   build/render); generated .glb parts are gitignored. *)
#use "../../tools/glb.ml";;

type vec = float * float * float
type mesh = { mutable verts : (vec * vec) list;
              mutable tris : (int * int * int) list }

let pi = 4.0 *. atan 1.0
let add (a, b, c) (d, e, f) : vec = (a +. d, b +. e, c +. f)
let sub (a, b, c) (d, e, f) : vec = (a -. d, b -. e, c -. f)
let mul s (a, b, c) : vec = (s *. a, s *. b, s *. c)
let dot (a, b, c) (d, e, f) = a *. d +. b *. e +. c *. f
let cross (a, b, c) (d, e, f) : vec =
  (b *. f -. c *. e, c *. d -. a *. f, a *. e -. b *. d)
let norm v = let l = sqrt (dot v v) in mul (1. /. l) v

let new_mesh () = { verts = []; tris = [] }
let vert m p n =
  m.verts <- (p, n) :: m.verts; List.length m.verts - 1
let tri m a b c = m.tris <- (a, b, c) :: m.tris
let quad m a b c d = tri m a b c; tri m a c d

(* closed cylinder p0->p1 radius r, outward winding *)
let cyl m p0 p1 r seg =
  let axis = norm (sub p1 p0) in
  let seed = if abs_float (dot axis (0., 0., 1.)) < 0.9
    then (0., 0., 1.) else (1., 0., 0.) in
  let u = norm (cross axis seed) in
  let v = cross axis u in
  let ring p =
    Array.init seg (fun i ->
      let a = 2. *. pi *. float i /. float seg in
      let d = add (mul (cos a) u) (mul (sin a) v) in
      vert m (add p (mul r d)) d) in
  let r0 = ring p0 and r1 = ring p1 in
  for i = 0 to seg - 1 do
    let j = (i + 1) mod seg in
    quad m r0.(i) r0.(j) r1.(j) r1.(i)
  done;
  let c0 = vert m p0 (mul (-1.) axis) and c1 = vert m p1 axis in
  for i = 0 to seg - 1 do
    let j = (i + 1) mod seg in
    tri m c0 r0.(j) r0.(i); tri m c1 r1.(i) r1.(j)
  done

(* oriented box: centre, unit axes, half sizes *)
let obox m c (a1, a2, a3) (h1, h2, h3) =
  let corner s1 s2 s3 =
    add c (add (mul (s1 *. h1) a1)
             (add (mul (s2 *. h2) a2) (mul (s3 *. h3) a3))) in
  let face n p1 p2 p3 p4 =
    quad m (vert m p1 n) (vert m p2 n) (vert m p3 n) (vert m p4 n) in
  face a1 (corner 1. (-1.) (-1.)) (corner 1. 1. (-1.))
    (corner 1. 1. 1.) (corner 1. (-1.) 1.);
  face (mul (-1.) a1) (corner (-1.) (-1.) 1.) (corner (-1.) 1. 1.)
    (corner (-1.) 1. (-1.)) (corner (-1.) (-1.) (-1.));
  face a2 (corner (-1.) 1. (-1.)) (corner (-1.) 1. 1.)
    (corner 1. 1. 1.) (corner 1. 1. (-1.));
  face (mul (-1.) a2) (corner (-1.) (-1.) (-1.)) (corner 1. (-1.) (-1.))
    (corner 1. (-1.) 1.) (corner (-1.) (-1.) 1.);
  face a3 (corner (-1.) (-1.) 1.) (corner 1. (-1.) 1.)
    (corner 1. 1. 1.) (corner (-1.) 1. 1.);
  face (mul (-1.) a3) (corner (-1.) 1. (-1.)) (corner 1. 1. (-1.))
    (corner 1. (-1.) (-1.)) (corner (-1.) (-1.) (-1.))

(* annulus ring in the XZ plane, centre c, radii r0<r1, y in
   [y0,y1]: one connected piece (verify rejects multi-piece
   parts, so every engine piece below is its own part) *)
let ring m c r0 r1 y0 y1 seg =
  let pt r y a =
    add c (r *. cos a, y, r *. sin a) in
  let out_n a = (cos a, 0., sin a) in
  let mk r y n =
    Array.init seg (fun i ->
      let a = 2. *. pi *. float i /. float seg in
      vert m (pt r y a) (n a)) in
  (* shared corner rings (bob counts edges by index, so
     duplicated corner verts read as non-manifold); corner
     normals bisect radial and face directions *)
  let o0 = mk r1 y0 (fun a -> norm (add (out_n a) (0., -1., 0.))) in
  let o1 = mk r1 y1 (fun a -> norm (add (out_n a) (0., 1., 0.))) in
  let i0 = mk r0 y0
      (fun a -> norm (add (mul (-1.) (out_n a)) (0., -1., 0.))) in
  let i1 = mk r0 y1
      (fun a -> norm (add (mul (-1.) (out_n a)) (0., 1., 0.))) in
  for i = 0 to seg - 1 do
    let j = (i + 1) mod seg in
    quad m o0.(j) o0.(i) o1.(i) o1.(j);
    quad m i0.(i) i0.(j) i1.(j) i1.(i);
    quad m i0.(j) i0.(i) o0.(i) o0.(j);
    quad m o1.(j) o1.(i) i1.(i) i1.(j)
  done

let write name m =
  Glb.write name (List.rev m.verts) (List.rev m.tris)

(* radial engine pieces, centre c, overall radius r, front
   toward -Y: 9 cylinders + 9 heads (dark), hub + front cap +
   outer ring (steel), each piece its own GLB part *)
let engine c r =
  for i = 0 to 8 do
    let a = 2. *. pi *. float i /. 9. +. pi /. 2. in
    let d = (cos a, 0., sin a) in
    let m = new_mesh () in
    cyl m (add c (mul (0.30 *. r) d)) (add c (mul (0.88 *. r) d))
      (0.14 *. r) 10;
    write (Printf.sprintf "cyl_%d.glb" i) m;
    let tangent = (-. sin a, 0., cos a) in
    let m = new_mesh () in
    obox m (add c (mul (0.92 *. r) d))
      (d, (0., 1., 0.), tangent) (0.10 *. r, 0.13 *. r, 0.16 *. r);
    write (Printf.sprintf "head_%d.glb" i) m
  done;
  let m = new_mesh () in
  cyl m (add c (0., -0.20 *. r, 0.)) (add c (0., 0.20 *. r, 0.))
    (0.36 *. r) 24;
  write "hub.glb" m;
  let m = new_mesh () in
  cyl m (add c (0., -0.34 *. r, 0.)) (add c (0., -0.18 *. r, 0.))
    (0.15 *. r) 16;
  write "cap.glb" m;
  let m = new_mesh () in
  ring m c (0.96 *. r) (1.02 *. r) (0.05 *. r) (0.15 *. r) 36;
  write "ring.glb" m

let () =
  engine (0., 0., 0.) 0.34;
  print_endline "pan_orbit_camera_minimal: 21 glb parts written"
