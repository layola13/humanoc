(* Bevy examples/3d/blend_modes.rs -> OBJ parts (MIT/Apache).
   Semantics copied: five Sphere(r=0.9) at x=-4,-2,0,2,4, y=0,
   base srgb(0.9,0.2,0.3), AlphaMode Opaque / Blend /
   Premultiplied / Add / Multiply left to right; 7x7 chessboard
   Plane3d 2x2 tiles at y=-1, x/z in -6..6 step 2. Icosphere
   ico(7) -> UV sphere approx; flat planes -> 0.02-thick boxes
   (bob verify needs closed volume).
   Bevy y-up -> bob z-up: (x,y,z)->(x,-z,y).
   Run: ocaml examples/blend_modes/gen.ml *)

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

let box m cx cy cz sx sy sz =
  let x0 = cx -. sx /. 2. and x1 = cx +. sx /. 2. in
  let y0 = cy -. sy /. 2. and y1 = cy +. sy /. 2. in
  let z0 = cz -. sz /. 2. and z1 = cz +. sz /. 2. in
  let a = v m (x0, y0, z0) and b = v m (x1, y0, z0) in
  let c = v m (x1, y0, z1) and d = v m (x0, y0, z1) in
  let e = v m (x0, y1, z0) and f = v m (x1, y1, z0) in
  let g = v m (x1, y1, z1) and h = v m (x0, y1, z1) in
  quad m e f g h; quad m b a d c; quad m a b f e;
  quad m c d h g; quad m b c g f; quad m d a e h

let sphere_obj name cx cy cz r =
  let m = new_mesh () in
  let nu = 48 and nv = 32 in
  let rows = Array.init (nv + 1) (fun j ->
    let phi = pi *. float j /. float nv in
    Array.init nu (fun i ->
      let th = 2. *. pi *. float i /. float nu in
      v m (cx +. r *. sin phi *. cos th,
           cy +. r *. cos phi,
           cz +. r *. sin phi *. sin th))) in
  for j = 0 to nv - 1 do
    for i = 0 to nu - 1 do
      let k = (i + 1) mod nu in
      quad m rows.(j).(i) rows.(j).(k) rows.(j + 1).(k) rows.(j + 1).(i)
    done
  done;
  write_obj name m

let () =
  List.iter (fun (name, x) -> sphere_obj name x 0.0 0.0 0.9)
    [ ("sphere_opaque.obj", -4.0); ("sphere_blend.obj", -2.0);
      ("sphere_premultiplied.obj", 0.0); ("sphere_add.obj", 2.0);
      ("sphere_multiply.obj", 4.0) ];
  for x = -3 to 3 do
    for z = -3 to 3 do
      let m = new_mesh () in
      box m (float x *. 2.) (-1.01) (float z *. 2.) 2. 0.02 2.;
      write_obj (Printf.sprintf "tile_%s%d_%s%d.obj"
        (if x < 0 then "m" else "p") (abs x)
        (if z < 0 then "m" else "p") (abs z)) m
    done
  done
