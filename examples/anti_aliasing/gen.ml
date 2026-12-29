(* Bevy examples/3d/anti_aliasing.rs -> OBJ parts (MIT/Apache
   upstream). Semantics copied: Plane3d 20x20 srgb(0.1,0.2,0.1),
   five Cuboid(0.25^3) at (i*0.25-1, 0.125, -i*0.5) i=0..4 with
   the 8-colour uv_debug_texture palette, FlightHelmet glTF at
   origin, DirectionalLight FULL_DAYLIGHT + pisa environment
   map, Camera3d (0.7,0.7,1.0) looking at (0,0.3,0).
   Approximations (see anti_aliasing.humanoc): uv_debug texture
   -> one palette colour per cube (3d_shapes precedent);
   FlightHelmet asset (6.9MB glTF+textures, not copied) -> a
   labelled proxy: leather dome + dark glass visor + metal rim
   at the helmet's place/scale, NOT the asset.
   Bevy y-up -> bob z-up: (x,y,z) -> (x,-z,y). The flat plane
   gets 0.02 thickness so bob sees a closed solid.
   Run: ocaml examples/anti_aliasing/gen.ml (OBJs beside itself) *)

let pi = 4.0 *. atan 1.0
let dir = Filename.dirname Sys.argv.(0)

type mesh = { mutable verts : (float * float * float) list;
              mutable faces : int list list;
              mutable nverts : int }

let new_mesh () = { verts = []; faces = []; nverts = 0 }

let v m (x, y, z) =
  m.verts <- (x, -.z, y) :: m.verts;
  m.nverts <- m.nverts + 1;
  m.nverts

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
  Printf.printf "%s: %d verts %d faces\n" name m.nverts
    (List.length m.faces)

(* axis-aligned box, centre + full size, Bevy coords *)
let box cx cy cz sx sy sz =
  let m = new_mesh () in
  let x0 = cx -. sx /. 2. and x1 = cx +. sx /. 2. in
  let y0 = cy -. sy /. 2. and y1 = cy +. sy /. 2. in
  let z0 = cz -. sz /. 2. and z1 = cz +. sz /. 2. in
  let a = v m (x0, y0, z0) and b = v m (x1, y0, z0) in
  let c = v m (x1, y0, z1) and d = v m (x0, y0, z1) in
  let e = v m (x0, y1, z0) and f = v m (x1, y1, z0) in
  let g = v m (x1, y1, z1) and h = v m (x0, y1, z1) in
  quad m e f g h; quad m b a d c; quad m a b f e;
  quad m c d h g; quad m b c g f; quad m d a e h;
  m

(* ellipsoid (helmet dome proxy), centre + radii, Bevy coords *)
let ellipsoid cx cy cz rx ry rz =
  let m = new_mesh () in
  let lat = 24 and lon = 32 in
  let pt i j =
    let theta = pi *. float i /. float lat in
    let phi = 2. *. pi *. float j /. float lon in
    v m (cx +. rx *. sin theta *. cos phi,
         cy +. ry *. cos theta,
         cz +. rz *. sin theta *. sin phi) in
  let grid = Array.init (lat + 1) (fun i ->
    Array.init lon (fun j -> pt i j)) in
  for i = 0 to lat - 1 do
    for j = 0 to lon - 1 do
      let j1 = (j + 1) mod lon in
      quad m grid.(i).(j) grid.(i).(j1) grid.(i + 1).(j1) grid.(i + 1).(j)
    done
  done;
  m

(* torus ring (helmet rim proxy), in Bevy XZ plane at height cy *)
let ring cx cy cz big_r small_r =
  let m = new_mesh () in
  let seg = 40 and tube = 10 in
  let pt i j =
    let a = 2. *. pi *. float i /. float seg in
    let b = 2. *. pi *. float j /. float tube in
    let rr = big_r +. small_r *. cos b in
    v m (cx +. rr *. cos a, cy +. small_r *. sin b, cz +. rr *. sin a) in
  let grid = Array.init seg (fun i -> Array.init tube (fun j -> pt i j)) in
  for i = 0 to seg - 1 do
    for j = 0 to tube - 1 do
      let i1 = (i + 1) mod seg and j1 = (j + 1) mod tube in
      quad m grid.(i).(j) grid.(i1).(j) grid.(i1).(j1) grid.(i).(j1)
    done
  done;
  m

let () =
  write_obj "plane.obj" (box 0. (-0.01) 0. 20. 0.02 20.);
  for i = 0 to 4 do
    write_obj (Printf.sprintf "cube%d.obj" i)
      (box (float i *. 0.25 -. 1.) 0.125 (-. float i *. 0.5)
         0.25 0.25 0.25)
  done;
  (* FlightHelmet proxy at origin, ~0.35 tall like the asset *)
  write_obj "helmet_dome.obj" (ellipsoid 0. 0.17 0. 0.15 0.18 0.16);
  write_obj "helmet_visor.obj" (box 0. 0.20 0.145 0.20 0.11 0.05);
  write_obj "helmet_rim.obj" (ring 0. 0.045 0. 0.155 0.018)
