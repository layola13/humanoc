(* Bevy examples/camera/pan_orbit_camera_ortho.rs -> GLB parts
   (MIT/Apache upstream, attribution retained). Upstream scene:
   spawn_helmets(27) -- a 3x3x3 grid of the external
   PlaneEngine glTF at Bevy (2x,2y,2z), x,y,z in -1..1, scale
   1, under an orthographic PanOrbitCamera at Bevy (10,10,10)
   (projection/camera in the .humanoc). That asset is not in
   this repo (blocked), so each engine is a procedural
   stand-in sized for the grid: a 9-lobe radial silhouette
   prism (one connected piece; verify rejects multi-piece
   parts, and 27 detailed engines would be 500+ parts) plus a
   steel hub cylinder, overall radius 0.65, axis along bob Y
   (= Bevy Z), front toward -Y. Bevy y-up -> bob z-up
   (x,y,z)->(x,-z,y): centre Bevy (2x,2y,2z) -> bob
   (2x,-2z,2y), computed below. Default part format is GLB,
   not OBJ (AGENTS.md), via tools/glb.ml; run with cwd = this
   directory (tools/humanoc.ml does that on every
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

(* 9-lobe radial silhouette prism: outline in the XZ plane
   (outer lobe arcs at radius r, valleys at 0.55r), extruded
   along Y in [-0.16r, 0.16r]. One connected piece. Front
   (-Y) and back faces are fans about the centre (the outline
   is star-shaped about it); outline order is CCW seen from
   +Y, so front fan winds reversed. *)
let engine_body m c r =
  let outline =
    let pts = ref [] in
    for i = 8 downto 0 do
      let a = 2. *. pi *. float i /. 9. +. pi /. 2. in
      let w = 0.17 in
      pts := (r, a -. w) :: (r, a +. w)
             :: (0.55 *. r, a +. pi /. 9.) :: !pts
    done;
    Array.of_list !pts in
  let n = Array.length outline in
  let pt (rad, a) y = add c (rad *. cos a, y, rad *. sin a) in
  let y0 = -0.16 *. r and y1 = 0.16 *. r in
  let front = Array.map (fun p -> vert m (pt p y0) (0., -1., 0.))
      outline in
  let back = Array.map (fun p -> vert m (pt p y1) (0., 1., 0.))
      outline in
  let cf = vert m (add c (0., y0, 0.)) (0., -1., 0.) in
  let cb = vert m (add c (0., y1, 0.)) (0., 1., 0.) in
  for i = 0 to n - 1 do
    let j = (i + 1) mod n in
    tri m cf front.(i) front.(j);
    tri m cb back.(j) back.(i);
    let (r_a, a_a) = outline.(i) and (r_b, a_b) = outline.(j) in
    let pa = pt (r_a, a_a) 0. and pb = pt (r_b, a_b) 0. in
    let edge = sub pb pa in
    let nrm = norm (cross (0., 1., 0.) edge) in
    let s0 = vert m (pt outline.(i) y0) nrm in
    let s1 = vert m (pt outline.(j) y0) nrm in
    let s2 = vert m (pt outline.(j) y1) nrm in
    let s3 = vert m (pt outline.(i) y1) nrm in
    quad m s1 s0 s3 s2
  done

let write name m =
  Glb.write name (List.rev m.verts) (List.rev m.tris)

let () =
  let idx = ref 0 in
  for x = -1 to 1 do
    for y = -1 to 1 do
      for z = -1 to 1 do
        (* Bevy centre (2x,2y,2z) -> bob (2x,-2z,2y) *)
        let c = (2. *. float x, -2. *. float z, 2. *. float y) in
        let body = new_mesh () in
        engine_body body c 0.65;
        write (Printf.sprintf "engine_%d.glb" !idx) body;
        let hub = new_mesh () in
        cyl hub (add c (0., -0.30, 0.)) (add c (0., 0.14, 0.))
          0.24 20;
        write (Printf.sprintf "hub_%d.glb" !idx) hub;
        incr idx
      done
    done
  done;
  Printf.printf "pan_orbit_camera_ortho: %d glb parts written\n"
    (2 * !idx)
