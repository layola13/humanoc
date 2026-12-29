(* Bevy examples/3d/transmission.rs -> OBJ parts (MIT/Apache).
   Semantics copied: two default-material Cuboid(0.7) at
   (0.25,0.5,-2) EulerXYZ(1.4,3.7,21.3) and (-0.75,0.7,-2)
   EulerXYZ(0.4,2.3,4.7); candle Cylinder(r=0.5,h=2) at
   (-1,0,0); flame Sphere(r=0.9) scaled (0.1,0.2,0.1) at
   (-1,1.15,0); glass Sphere(r=0.9) at (1,0,0); R/G/B spheres
   r=0.45 at (1,-0.5,2)/(0,-0.5,2)/(-1,-0.5,2); 7x7 chessboard
   Plane3d 2x2 tiles at y=-1, x/z in -6..6 step 2; paper plane
   2x2 scaled (2,1,1) rotX(pi/2) at (0,0.5,-3) = vertical
   4x2 sheet. Icosphere ico(7) -> UV sphere approx; flat planes
   -> 0.02-thick boxes (bob verify needs closed volume).
   Bevy y-up -> bob z-up: (x,y,z)->(x,-z,y).
   Run: ocaml examples/transmission/gen.ml *)

let pi = 4.0 *. atan 1.0
let dir = Filename.dirname Sys.argv.(0)

type mesh = { mutable verts : (float * float * float) list;
              mutable faces : int list list }

let new_mesh () = { verts = []; faces = [] }

let v m (x, y, z) =
  m.verts <- (x, -.z, y) :: m.verts;
  List.length m.verts

let face m idxs = m.faces <- idxs :: m.faces
let quad m a b c d = face m [ a; b; c ]; face m [ a; c; d ]

let orient m =
  let vs = Array.of_list (List.rev m.verts) in
  let vol = List.fold_left (fun acc f ->
    match f with
    | [ a; b; c ] ->
        let (ax, ay, az) = vs.(a - 1) and (bx, by, bz) = vs.(b - 1)
        and (cx, cy, cz) = vs.(c - 1) in
        acc +. (ax *. (by *. cz -. bz *. cy)
                -. ay *. (bx *. cz -. bz *. cx)
                +. az *. (bx *. cy -. by *. cx)) /. 6.
    | _ -> acc) 0. m.faces in
  if vol < 0. then m.faces <- List.map List.rev m.faces

let write_obj name m =
  orient m;
  let oc = open_out (Filename.concat dir name) in
  List.iter (fun (x, y, z) -> Printf.fprintf oc "v %.6f %.6f %.6f\n" x y z)
    (List.rev m.verts);
  List.iter
    (fun f ->
      output_string oc "f";
      List.iter (Printf.fprintf oc " %d") f;
      output_char oc '\n')
    (List.rev m.faces);
  close_out oc;
  Printf.printf "%s: %d verts %d faces\n" name
    (List.length m.verts) (List.length m.faces)

(* box from 8 corners given by a transform of local (+-1,+-1,+-1) *)
let box_of m tr =
  let c sx sy sz = v m (tr (sx, sy, sz)) in
  let a = c (-1.) (-1.) (-1.) and b = c 1. (-1.) (-1.) in
  let d = c (-1.) (-1.) 1. and e = c 1. (-1.) 1. in
  let f = c (-1.) 1. (-1.) and g = c 1. 1. (-1.) in
  let h = c (-1.) 1. 1. and i = c 1. 1. 1. in
  quad m f g i h; quad m b a d e; quad m a b g f;
  quad m d h i e; quad m b e i g; quad m a f h d

let box m cx cy cz sx sy sz =
  box_of m (fun (x, y, z) ->
    (cx +. x *. sx /. 2., cy +. y *. sy /. 2., cz +. z *. sz /. 2.))

(* glam EulerRot::XYZ is intrinsic: R = Rx * Ry * Rz, i.e. the
   vector sees Rz first, then Ry, then Rx. *)
let rot_xyz ax ay az (x, y, z) =
  let x1 = x *. cos az -. y *. sin az in
  let y1 = x *. sin az +. y *. cos az in
  let x2 = x1 *. cos ay +. z *. sin ay in
  let z2 = -.x1 *. sin ay +. z *. cos ay in
  (x2, y1 *. cos ax -. z2 *. sin ax, y1 *. sin ax +. z2 *. cos ax)

let rotated_cube name cx cy cz s ax ay az =
  let m = new_mesh () in
  box_of m (fun (x, y, z) ->
    let (rx, ry, rz) =
      rot_xyz ax ay az (x *. s /. 2., y *. s /. 2., z *. s /. 2.) in
    (cx +. rx, cy +. ry, cz +. rz));
  write_obj name m

(* ellipsoid, centre + radii, Bevy coords *)
let ellipsoid m cx cy cz rx ry rz nu nv =
  let rows = Array.init (nv + 1) (fun j ->
    let phi = pi *. float j /. float nv in
    Array.init nu (fun i ->
      let th = 2. *. pi *. float i /. float nu in
      v m (cx +. rx *. sin phi *. cos th,
           cy +. ry *. cos phi,
           cz +. rz *. sin phi *. sin th))) in
  for j = 0 to nv - 1 do
    for i = 0 to nu - 1 do
      let k = (i + 1) mod nu in
      quad m rows.(j).(i) rows.(j).(k) rows.(j + 1).(k) rows.(j + 1).(i)
    done
  done

let sphere_obj name cx cy cz r =
  let m = new_mesh () in
  ellipsoid m cx cy cz r r r 48 32;
  write_obj name m

(* cylinder axis Y, centre + radius + height, 50-seg upstream *)
let cylinder_obj name cx cy cz r h n =
  let m = new_mesh () in
  let ring yy = Array.init n (fun i ->
    let th = 2. *. pi *. float i /. float n in
    v m (cx +. r *. cos th, yy, cz +. r *. sin th)) in
  let bot = ring (cy -. h /. 2.) and top = ring (cy +. h /. 2.) in
  let cb = v m (cx, cy -. h /. 2., cz) in
  let ct = v m (cx, cy +. h /. 2., cz) in
  for i = 0 to n - 1 do
    let k = (i + 1) mod n in
    quad m bot.(i) bot.(k) top.(k) top.(i);
    face m [ cb; bot.(k); bot.(i) ];
    face m [ ct; top.(i); top.(k) ]
  done;
  write_obj name m

let () =
  rotated_cube "cube1.obj" 0.25 0.5 (-2.0) 0.7 1.4 3.7 21.3;
  rotated_cube "cube2.obj" (-0.75) 0.7 (-2.0) 0.7 0.4 2.3 4.7;
  cylinder_obj "candle.obj" (-1.0) 0.0 0.0 0.5 2.0 50;
  let flame = new_mesh () in
  ellipsoid flame (-1.0) 1.15 0.0 0.09 0.18 0.09 32 24;
  write_obj "flame.obj" flame;
  sphere_obj "glass_sphere.obj" 1.0 0.0 0.0 0.9;
  sphere_obj "sphere_r.obj" 1.0 (-0.5) 2.0 0.45;
  sphere_obj "sphere_g.obj" 0.0 (-0.5) 2.0 0.45;
  sphere_obj "sphere_b.obj" (-1.0) (-0.5) 2.0 0.45;
  for x = -3 to 3 do
    for z = -3 to 3 do
      let m = new_mesh () in
      box m (float x *. 2.) (-1.01) (float z *. 2.) 2. 0.02 2.;
      write_obj (Printf.sprintf "tile_%s%d_%s%d.obj"
        (if x < 0 then "m" else "p") (abs x)
        (if z < 0 then "m" else "p") (abs z)) m
    done
  done;
  let paper = new_mesh () in
  box paper 0.0 0.5 (-3.0) 4.0 2.0 0.02;
  write_obj "paper.obj" paper
