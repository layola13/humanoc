(* Bevy examples/3d/3d_scene.rs -> GLB parts (MIT/Apache upstream).
   Semantics copied: Circle::new(4.0) white base rotated -PI/2 about
   X (flat on ground), Cuboid::new(1,1,1) srgb(124,144,255) at
   (0,0.5,0); PointLight (4,8,4) and Camera3d (-2.5,4.5,9) looking
   at origin live in 3d_scene.humanoc. Bevy is y-up/z-toward-camera;
   bob is z-up/y-away, so vertices map (x,y,z) -> (x,-z,y).
   The flat circle gets 0.02 thickness so bob sees a closed solid.
   Parts are GLB (AGENTS.md default, not OBJ) via tools/glb.ml;
   run with cwd = this directory: (cd examples/3d_scene && ocaml gen.ml)
   Generated .glb parts are gitignored, regenerated every render. *)
#use "../../tools/glb.ml";;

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

(* GLB part via tools/glb.ml: same verts/faces the OBJ writer
   emitted, with normals averaged across faces meeting at <60
   degrees (smooth curved surfaces) and split at sharper creases
   (flat box/prism faces); degenerate faces (sphere poles, cone
   tip) fall back to the centroid direction for their normal. *)
let write_glb name m =
  orient m;
  let vs = Array.of_list (List.rev m.verts) in
  let nv = Array.length vs in
  let (cx, cy, cz) =
    let (sx, sy, sz) =
      Array.fold_left
        (fun (ax, ay, az) (x, y, z) -> (ax +. x, ay +. y, az +. z))
        (0., 0., 0.) vs in
    (sx /. float nv, sy /. float nv, sz /. float nv) in
  let sub (a, b, c) (d, e, f) = (a -. d, b -. e, c -. f) in
  let add (a, b, c) (d, e, f) = (a +. d, b +. e, c +. f) in
  let cross (a, b, c) (d, e, f) =
    (b *. f -. c *. e, c *. d -. a *. f, a *. e -. b *. d) in
  let dot (a, b, c) (d, e, f) = a *. d +. b *. e +. c *. f in
  let norm_or fallback v =
    let l = sqrt (dot v v) in
    if l < 1e-12 then fallback
    else let (x, y, z) = v in (x /. l, y /. l, z /. l) in
  let emitted = ref [] in (* (id, src idx, pos, normal sum), reversed *)
  let next_id = ref 0 in
  let corner idx fn =
    let rec find = function
      | [] ->
          let e = (!next_id, idx, vs.(idx - 1), ref fn) in
          incr next_id; emitted := e :: !emitted; e
      | ((_, i, _, sum) as e) :: _ when i = idx
          && dot (norm_or fn !sum) fn > 0.5 ->
          sum := add !sum fn; e
      | _ :: rest -> find rest in
    let (id, _, _, _) = find !emitted in id in
  let triangles =
    List.map
      (fun f -> match f with
         | [ a; b; c ] ->
             let fn =
               norm_or
                 (norm_or (0., 0., 1.) (sub vs.(a - 1) (cx, cy, cz)))
                 (cross (sub vs.(b - 1) vs.(a - 1))
                    (sub vs.(c - 1) vs.(a - 1))) in
             (corner a fn, corner b fn, corner c fn)
         | _ -> failwith ("write_glb " ^ name ^ ": non-triangle face"))
      (List.rev m.faces) in
  let vertices =
    List.map
      (fun (_, _, pos, sum) ->
         (pos, norm_or (norm_or (0., 0., 1.) (sub pos (cx, cy, cz))) !sum))
      (List.rev !emitted) in
  Glb.write (Filename.concat dir name) vertices triangles;
  Printf.printf "%s: %d verts %d faces\n" name nv (List.length m.faces)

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

(* flat disc (Circle r=4 on ground plane y=0), thin closed solid *)
let disc r =
  let m = new_mesh () in
  let n = 64 and t = 0.02 in
  let top = Array.init n (fun i ->
    let a = 2. *. pi *. float i /. float n in
    v m (r *. cos a, 0., r *. sin a)) in
  let bot = Array.init n (fun i ->
    let a = 2. *. pi *. float i /. float n in
    v m (r *. cos a, -.t, r *. sin a)) in
  let ct = v m (0., 0., 0.) and cb = v m (0., -.t, 0.) in
  for i = 0 to n - 1 do
    let j = (i + 1) mod n in
    face m [ ct; top.(j); top.(i) ];
    face m [ cb; bot.(i); bot.(j) ];
    quad m top.(i) top.(j) bot.(j) bot.(i)
  done;
  m

let () =
  write_glb "base.glb" (disc 4.0);
  write_glb "cube.glb" (box 0. 0.5 0. 1. 1. 1.)
