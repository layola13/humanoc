(* Bevy examples/3d/orthographic.rs -> OBJ parts (MIT/Apache
   upstream). Semantics copied: Plane3d 5x5 srgb(0.3,0.5,0.3) on
   y=0, four Cuboid::default() (1x1x1) srgb(0.8,0.7,0.6) at
   (+-1.5, 0.5, +-1.5); PointLight (3,8,5) and the orthographic
   camera live in orthographic.humanoc. Bevy is y-up/z-toward-
   camera; bob is z-up/y-away, so vertices map (x,y,z)->(x,-z,y).
   The flat plane gets 0.02 thickness so bob sees a closed solid.
   Run: ocaml examples/orthographic/gen.ml (writes OBJs beside
   itself) *)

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

let () =
  let plane = new_mesh () in
  box plane 0. (-0.01) 0. 5. 0.02 5.;
  write_obj "plane.obj" plane;
  List.iter (fun (name, x, z) ->
    let m = new_mesh () in
    box m x 0.5 z 1. 1. 1.;
    write_obj name m)
    [ ("cube_px_pz.obj", 1.5, 1.5); ("cube_px_nz.obj", 1.5, -1.5);
      ("cube_nx_pz.obj", -1.5, 1.5); ("cube_nx_nz.obj", -1.5, -1.5) ]
