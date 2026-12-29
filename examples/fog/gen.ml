(* Bevy examples/3d/fog.rs -> OBJ parts (MIT/Apache upstream).
   Semantics copied: stone srgba 28221B pillars Cuboid(1,3,1) at
   (+-1.5, 1.5, +-1.5), orb Sphere::default() (r=0.5) scaled 1.75
   (r=0.875) at (0,4,0), 50 pyramid steps Cuboid(2*half, 0.5,
   2*half), half=i/2+3, centre y=-i/2+0.25 for i=0..49. Each
   pillar/step is its own OBJ part (bob verify requires one piece
   per part); the sky cuboid (scale 1e6, unlit, cull none), point
   light, orbiting fog camera live in / are registered blocked in
   fog.humanoc. Bevy y-up -> bob z-up: (x,y,z)->(x,-z,y).
   Run: ocaml examples/fog/gen.ml (writes OBJs beside itself) *)

let pi = 4.0 *. atan 1.0
let dir = Filename.dirname Sys.argv.(0)

type mesh = { mutable verts : (float * float * float) list;
              mutable faces : int list list }

let new_mesh () = { verts = []; faces = [] }

(* add a Bevy-space vertex, stored mapped to bob space; 1-based idx *)
let v m (x, y, z) =
  m.verts <- (x, -.z, y) :: m.verts;
  List.length m.verts

let face m idxs = m.faces <- idxs :: m.faces
let quad m a b c d = face m [ a; b; c ]; face m [ a; c; d ]

(* closed solids must wind outward (bob verify: volume > 0);
   flip all faces if the signed volume says otherwise *)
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

(* axis-aligned box, centre + full size, Bevy coords *)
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

(* UV sphere, centre + radius, Bevy coords (y-up poles) *)
let sphere m cx cy cz r nu nv =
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
  done

let () =
  List.iter (fun (name, x, z) ->
    let m = new_mesh () in
    box m x 1.5 z 1. 3. 1.;
    write_obj name m)
    [ ("pillar_nx_nz.obj", -1.5, -1.5); ("pillar_px_nz.obj", 1.5, -1.5);
      ("pillar_px_pz.obj", 1.5, 1.5); ("pillar_nx_pz.obj", -1.5, 1.5) ];
  let orb = new_mesh () in
  sphere orb 0. 4. 0. 0.875 48 32;
  write_obj "orb.obj" orb;
  for i = 0 to 49 do
    let half = float i /. 2. +. 3. in
    let m = new_mesh () in
    box m 0. (-. float i /. 2. +. 0.25) 0.
      (2. *. half) 0.5 (2. *. half);
    write_obj (Printf.sprintf "step%02d.obj" i) m
  done
