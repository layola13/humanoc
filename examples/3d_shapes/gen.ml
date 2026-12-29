(* Bevy examples/3d/3d_shapes.rs -> GLB parts (MIT/Apache upstream).
   Semantics copied: 9 default 3D shapes (Cuboid, Tetrahedron,
   Capsule3d, Torus, Cylinder, Cone, ConicalFrustum, Sphere ico,
   Sphere uv) in a row x in [-7,7], y=2, z=+2.5; 7 Extrusion::new(_,
   1.) of default 2D shapes (Rectangle, Capsule2d, Annulus, Circle,
   Ellipse, RegularPolygon, Triangle2d) at x in [-8,8], y=2, z=-2.5;
   every shape rotated -PI/4 about X; Plane3d 50x50 SILVER ground;
   PointLight (8,16,8) intensity 10_000_000 and Camera3d (0,7,14)
   looking at (0,1,0) live in 3d_shapes.humanoc. Bevy y-up maps to
   bob z-up via (x,y,z) -> (x,-z,y). Default primitive sizes follow
   bevy_math defaults (half extents / radii 0.5 unless noted).
   Blocked upstream bits (no bob/project surface): uv_debug_texture
   material (approximated by distinct matte colours per part),
   space-key wireframe toggle + its UI text.
   Parts are GLB (AGENTS.md default, not OBJ) via tools/glb.ml;
   run with cwd = this directory: (cd examples/3d_shapes && ocaml gen.ml)
   Generated .glb parts are gitignored, regenerated every render. *)
#use "../../tools/glb.ml";;

let pi = 4.0 *. atan 1.0
let dir = Filename.dirname Sys.argv.(0)

type mesh = { mutable verts : (float * float * float) list;
              mutable faces : int list list;
              pos : float * float * float; rotx : float }

let new_mesh pos rotx = { verts = []; faces = []; pos; rotx }

(* Bevy local -> rotX -> translate -> bob (x,-z,y); 1-based idx *)
let v m (x, y, z) =
  let c = cos m.rotx and s = sin m.rotx in
  let y = y *. c -. z *. s and z = y *. s +. z *. c in
  let (px, py, pz) = m.pos in
  m.verts <- (x +. px, -.(z +. pz), y +. py) :: m.verts;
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

let ring m n r y =
  Array.init n (fun i ->
    let a = 2. *. pi *. float i /. float n in
    v m (r *. cos a, y, r *. sin a))

(* capped tube along Y: radius bottom/top, half height *)
let tube m n rb rt hh =
  let bot = ring m n rb (-.hh) and top = ring m n rt hh in
  let cb = v m (0., -.hh, 0.) and ct = v m (0., hh, 0.) in
  for i = 0 to n - 1 do
    let j = (i + 1) mod n in
    quad m bot.(i) bot.(j) top.(j) top.(i);
    face m [ cb; bot.(j); bot.(i) ];
    face m [ ct; top.(i); top.(j) ]
  done

let box m sx sy sz =
  let x = sx /. 2. and y = sy /. 2. and z = sz /. 2. in
  let a = v m (-.x, -.y, -.z) and b = v m (x, -.y, -.z) in
  let c = v m (x, -.y, z) and d = v m (-.x, -.y, z) in
  let e = v m (-.x, y, -.z) and f = v m (x, y, -.z) in
  let g = v m (x, y, z) and h = v m (-.x, y, z) in
  quad m e f g h; quad m b a d c; quad m a b f e;
  quad m c d h g; quad m b c g f; quad m d a e h

let sphere m r nu nv =
  let rows = Array.init (nv + 1) (fun j ->
    let phi = pi *. float j /. float nv in
    ring m nu (r *. sin phi) (r *. cos phi)) in
  for j = 0 to nv - 1 do
    for i = 0 to nu - 1 do
      let k = (i + 1) mod nu in
      quad m rows.(j).(i) rows.(j).(k) rows.(j + 1).(k) rows.(j + 1).(i)
    done
  done

let capsule m r half_len =
  let n = 32 and seg = 10 in
  let rows = ref [] in
  for j = 0 to seg do (* top hemisphere, pole to equator *)
    let phi = (pi /. 2.) *. float j /. float seg in
    rows := ring m n (r *. sin phi) (half_len +. r *. cos phi) :: !rows
  done;
  for j = 1 to seg do (* bottom hemisphere, equator to pole *)
    let phi = (pi /. 2.) *. float j /. float seg in
    rows := ring m n (r *. cos phi) (-.half_len -. r *. sin phi) :: !rows
  done;
  let rows = Array.of_list (List.rev !rows) in
  for j = 0 to Array.length rows - 2 do
    for i = 0 to n - 1 do
      let k = (i + 1) mod n in
      quad m rows.(j).(i) rows.(j).(k) rows.(j + 1).(k) rows.(j + 1).(i)
    done
  done

let torus m major minor =
  let nu = 40 and nv = 20 in
  let grid = Array.init nu (fun i ->
    let a = 2. *. pi *. float i /. float nu in
    Array.init nv (fun j ->
      let b = 2. *. pi *. float j /. float nv in
      let r = major +. minor *. cos b in
      v m (r *. cos a, minor *. sin b, r *. sin a))) in
  for i = 0 to nu - 1 do
    for j = 0 to nv - 1 do
      quad m grid.(i).(j) grid.((i + 1) mod nu).(j)
        grid.((i + 1) mod nu).((j + 1) mod nv) grid.(i).((j + 1) mod nv)
    done
  done

let tetrahedron m =
  (* regular tetrahedron, circumradius ~0.61 (bevy default scale) *)
  let a = v m (0.5, 0.5, 0.5) and b = v m (0.5, -0.5, -0.5) in
  let c = v m (-0.5, 0.5, -0.5) and d = v m (-0.5, -0.5, 0.5) in
  face m [ a; b; c ]; face m [ a; d; b ];
  face m [ a; c; d ]; face m [ b; d; c ]

(* extrude a convex 2D polygon (XY) by depth 1 along Z *)
let prism m pts =
  let n = List.length pts in
  let front = Array.of_list (List.map (fun (x, y) -> v m (x, y, 0.5)) pts) in
  let back = Array.of_list (List.map (fun (x, y) -> v m (x, y, -0.5)) pts) in
  let cf = v m (0., 0., 0.5) and cb = v m (0., 0., -0.5) in
  for i = 0 to n - 1 do
    let j = (i + 1) mod n in
    face m [ cf; front.(i); front.(j) ];
    face m [ cb; back.(j); back.(i) ];
    quad m front.(i) back.(i) back.(j) front.(j)
  done

let annulus_prism m ri ro =
  let n = 48 in
  let ringz r z = Array.init n (fun i ->
    let a = 2. *. pi *. float i /. float n in
    v m (r *. cos a, r *. sin a, z)) in
  let fo = ringz ro 0.5 and fi = ringz ri 0.5 in
  let bo = ringz ro (-0.5) and bi = ringz ri (-0.5) in
  for i = 0 to n - 1 do
    let j = (i + 1) mod n in
    quad m fo.(i) fo.(j) fi.(j) fi.(i);
    quad m bo.(j) bo.(i) bi.(i) bi.(j);
    quad m fo.(i) bo.(i) bo.(j) fo.(j);
    quad m fi.(j) bi.(j) bi.(i) fi.(i)
  done

let ngon n r phase =
  List.init n (fun i ->
    let a = phase +. 2. *. pi *. float i /. float n in
    (r *. cos a, r *. sin a))

let capsule2d_pts r half_len =
  let seg = 16 in
  let top = List.init (seg + 1) (fun i ->
    let a = pi *. float i /. float seg in
    (r *. cos a, half_len +. r *. sin a)) in
  let bot = List.init (seg + 1) (fun i ->
    let a = pi +. pi *. float i /. float seg in
    (r *. cos a, -.half_len +. r *. sin a)) in
  top @ bot

let ellipse_pts a b =
  List.init 48 (fun i ->
    let t = 2. *. pi *. float i /. 48. in (a *. cos t, b *. sin t))

let () =
  let rot = -.pi /. 4. in
  let shape_x i = -7. +. float i /. 8. *. 14. in
  let extr_x i = -8. +. float i /. 6. *. 16. in
  let at x z = new_mesh (x, 2., z) rot in
  (* ground: Plane3d 50x50, thin solid, top at y=0, no rotation *)
  let g = new_mesh (0., -0.01, 0.) 0. in
  box g 50. 0.02 50.; write_glb "ground.glb" g;
  let m = at (shape_x 0) 2.5 in box m 1. 1. 1.; write_glb "cuboid.glb" m;
  let m = at (shape_x 1) 2.5 in tetrahedron m; write_glb "tetrahedron.glb" m;
  let m = at (shape_x 2) 2.5 in capsule m 0.5 0.5; write_glb "capsule3d.glb" m;
  let m = at (shape_x 3) 2.5 in torus m 0.5 0.25; write_glb "torus.glb" m;
  let m = at (shape_x 4) 2.5 in tube m 48 0.5 0.5 0.5; write_glb "cylinder.glb" m;
  let m = at (shape_x 5) 2.5 in tube m 48 0.5 0.0 0.5; write_glb "cone.glb" m;
  let m = at (shape_x 6) 2.5 in tube m 48 0.5 0.25 0.5;
  write_glb "conical_frustum.glb" m;
  let m = at (shape_x 7) 2.5 in sphere m 0.5 12 8; write_glb "sphere_ico.glb" m;
  let m = at (shape_x 8) 2.5 in sphere m 0.5 32 18; write_glb "sphere_uv.glb" m;
  let m = at (extr_x 0) (-2.5) in
  prism m [ (-0.5, -0.5); (0.5, -0.5); (0.5, 0.5); (-0.5, 0.5) ];
  write_glb "extr_rectangle.glb" m;
  let m = at (extr_x 1) (-2.5) in prism m (capsule2d_pts 0.5 0.5);
  write_glb "extr_capsule2d.glb" m;
  let m = at (extr_x 2) (-2.5) in annulus_prism m 0.25 0.5;
  write_glb "extr_annulus.glb" m;
  let m = at (extr_x 3) (-2.5) in prism m (ngon 48 0.5 0.);
  write_glb "extr_circle.glb" m;
  let m = at (extr_x 4) (-2.5) in prism m (ellipse_pts 0.5 0.25);
  write_glb "extr_ellipse.glb" m;
  let m = at (extr_x 5) (-2.5) in prism m (ngon 6 0.5 (pi /. 2.));
  write_glb "extr_regular_polygon.glb" m;
  let m = at (extr_x 6) (-2.5) in
  prism m [ (-0.5, -0.5); (0.5, -0.5); (0., 0.5) ];
  write_glb "extr_triangle2d.glb" m
