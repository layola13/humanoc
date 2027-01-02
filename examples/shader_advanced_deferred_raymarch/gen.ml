(* Bevy examples/shader_advanced/deferred_raymarch.rs ->
   GLB parts (MIT/Apache upstream). Semantics copied:
   deferred pipeline; a fullscreen pass raymarches an
   SDF (deferred_raymarch.wesl: gyroid shell
   |dot(sin(5p+t),cos(5p.yzx+t))| = 0.14 clipped to ball
   r=1.3 at origin, base colour
   0.5+0.5cos(2pi(field*0.4+0.05t)+(0,0.8,1.6)),
   metallic 0.7, roughness 0.25) into the deferred
   gbuffer; ground Plane3d 20x20 srgb(0.3,0.5,0.3) at
   bevy y=-1.5; Cuboid(1.2) srgb(0.2,0.4,0.9) rough 0.4
   at (2.2,-0.9,0.5); DirectionalLight 8000 from
   (4,8,4), AmbientLight 200; Camera3d (4,3,6)->(0,0.2,0).
   Bevy Y-up -> bob Z-up (x,y,z)->(x,-z,y).
   BLOCKED / approximation (registered, not faked):
   - deferred gbuffer / raymarch pass / SDF shadow pass:
     no bob surface. The SDF zero set
     max(|field|-0.14, (r-1.3)*5) = 0 is polygonised on
     the CPU at t=0 by marching tetrahedra (grid step
     0.05, largest connected component kept so the part
     is one shell), steel preset ~ metallic 0.7/rough
     0.25, palette averaged into one tint. Shape is the
     real SDF surface; time animation (field phase +
     colour cycle) frozen.
   - FreeCamera interaction excluded; ambient 200 ->
     weak area fill; illuminance calibrated.
   Parts are GLB via tools/hb_geometry.ml (hb_geometry); cwd = this directory. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/glb.ml";; (* gyroid SDF mesh only: not a regular primitive *)

let dir = Filename.dirname Sys.argv.(0)
let pi = 4.0 *. atan 1.0

(* gyroid field at t=0, bevy coords (wesl GYROID_SCALE=5) *)
let field (x, y, z) =
  let qx = x *. 5. and qy = y *. 5. and qz = z *. 5. in
  sin qx *. cos qy +. sin qy *. cos qz +. sin qz *. cos qx

(* signed distance-ish: <0 inside the solid shell *)
let sdf (x, y, z) =
  let r = sqrt (x *. x +. y *. y +. z *. z) in
  max (abs_float (field (x, y, z)) -. 0.14) ((r -. 1.3) *. 5.)

(* outward normal: sign(field)*grad(field), or radial
   where the ball clip is the active constraint *)
let normal (x, y, z) =
  let r = sqrt (x *. x +. y *. y +. z *. z) in
  let f = field (x, y, z) in
  if (r -. 1.3) *. 5. > abs_float f -. 0.14 && r > 1e-9 then
    (x /. r, y /. r, z /. r)
  else
    let qx = x *. 5. and qy = y *. 5. and qz = z *. 5. in
    let gx = 5. *. (cos qx *. cos qy -. sin qz *. sin qx)
    and gy = 5. *. (cos qy *. cos qz -. sin qx *. sin qy)
    and gz = 5. *. (cos qz *. cos qx -. sin qy *. sin qz) in
    let s = if f >= 0. then 1. else -1. in
    let l = sqrt (gx *. gx +. gy *. gy +. gz *. gz) in
    if l < 1e-9 then (0., 0., 1.)
    else (s *. gx /. l, s *. gy /. l, s *. gz /. l)

(* shader palette: 0.5+0.5cos(2pi(field*0.4)+(0,0.8,1.6)) *)
let palette f =
  let base = 2. *. pi *. f *. 0.4 in
  ( 0.5 +. 0.5 *. cos base,
    0.5 +. 0.5 *. cos (base +. 0.8),
    0.5 +. 0.5 *. cos (base +. 1.6) )

(* Marching tetrahedra over [-1.35,1.35]^3. Returns
   (verts, tris, palette_sum, vert_count) in bob coords,
   largest connected component only. *)
let polygonise () =
  let step = 0.05 and lo = -1.35 in
  let n = int_of_float (2.7 /. step) in
  let pos i j k =
    ( lo +. float i *. step,
      lo +. float j *. step,
      lo +. float k *. step )
  in
  let gid i j k = (i * (n + 1) + j) * (n + 1) + k in
  let vals =
    Array.init ((n + 1) * (n + 1) * (n + 1)) (fun id ->
      let k = id mod (n + 1)
      and j = id / (n + 1) mod (n + 1)
      and i = id / ((n + 1) * (n + 1)) in
      sdf (pos i j k))
  in
  let cache = Hashtbl.create 8192 in
  let verts = ref [] and nv = ref 0 in
  let pos_of = Hashtbl.create 8192 in
  (* vertex on edge between grid points a,b (bevy coords),
     cached so adjacent tets share it (watertight) *)
  let edge_vert a b =
    let key = if a < b then (a, b) else (b, a) in
    match Hashtbl.find_opt cache key with
    | Some id -> id
    | None ->
        let decode id =
          ( id / ((n + 1) * (n + 1)),
            id / (n + 1) mod (n + 1),
            id mod (n + 1) )
        in
        let (ai, aj, ak) = decode a and (bi, bj, bk) = decode b in
        let (ax, ay, az) = pos ai aj ak
        and (bx, by, bz) = pos bi bj bk in
        let va = vals.(a) and vb = vals.(b) in
        let t = va /. (va -. vb) in
        let p =
          ( ax +. t *. (bx -. ax),
            ay +. t *. (by -. ay),
            az +. t *. (bz -. az) )
        in
        let (x, y, z) = p in
        let (nx, ny, nz) = normal p in
        (* bevy -> bob: (x,y,z)->(x,-z,y) *)
        verts := ((x, -.z, y), (nx, -.nz, ny)) :: !verts;
        Hashtbl.add pos_of !nv (x, -.z, y);
        Hashtbl.add cache key !nv;
        incr nv;
        !nv - 1
  in
  let tris = ref [] in
  let sub (a, b, c) (d, e, f) = (a -. d, b -. e, c -. f) in
  let cross (a, b, c) (d, e, f) =
    (b *. f -. c *. e, c *. d -. a *. f, a *. e -. b *. d)
  in
  let dot (a, b, c) (d, e, f) = a *. d +. b *. e +. c *. f in
  (* emit tri (grid-edge verts) wound away from [inside]
     bevy point; vertex positions are bob, so flip test
     uses bob-mapped inside point *)
  let emit inside (a, b, c) =
    let pa = Hashtbl.find pos_of a and pb = Hashtbl.find pos_of b
    and pc = Hashtbl.find pos_of c in
    let cen =
      let (ax, ay, az) = pa and (bx, by, bz) = pb
      and (cx, cy, cz) = pc in
      ((ax +. bx +. cx) /. 3., (ay +. by +. cy) /. 3.,
       (az +. bz +. cz) /. 3.)
    in
    let nrm = cross (sub pb pa) (sub pc pa) in
    let (ix, iy, iz) = inside in
    if dot nrm (sub cen (ix, -.iz, iy)) >= 0. then
      tris := (a, b, c) :: !tris
    else tris := (a, c, b) :: !tris
  in
  (* one tet: corners = grid ids *)
  let tet corners =
    let inside =
      List.filter (fun id -> vals.(id) < 0.) corners
    and outside =
      List.filter (fun id -> vals.(id) >= 0.) corners
    in
    let decode id =
      ( id / ((n + 1) * (n + 1)),
        id / (n + 1) mod (n + 1),
        id mod (n + 1) )
    in
    let centre ids =
      let (sx, sy, sz) =
        List.fold_left
          (fun (sx, sy, sz) id ->
            let (i, j, k) = decode id in
            let (x, y, z) = pos i j k in
            (sx +. x, sy +. y, sz +. z))
          (0., 0., 0.) ids
      in
      let c = float (List.length ids) in
      (sx /. c, sy /. c, sz /. c)
    in
    match (inside, outside) with
    | [ a ], [ b; c; d ] ->
        emit (centre [ a ])
          (edge_vert a b, edge_vert a c, edge_vert a d)
    | [ a; b; c ], [ d ] ->
        emit (centre [ a; b; c ])
          (edge_vert d a, edge_vert d b, edge_vert d c)
    | [ a; b ], [ c; d ] ->
        let ac = edge_vert a c and ad = edge_vert a d
        and bc = edge_vert b c and bd = edge_vert b d in
        emit (centre [ a; b ]) (ac, bc, bd);
        emit (centre [ a; b ]) (ac, bd, ad)
    | _ -> ()
  in
  for i = 0 to n - 1 do
    for j = 0 to n - 1 do
      for k = 0 to n - 1 do
        let c000 = gid i j k and c100 = gid (i + 1) j k
        and c010 = gid i (j + 1) k and c110 = gid (i + 1) (j + 1) k
        and c001 = gid i j (k + 1) and c101 = gid (i + 1) j (k + 1)
        and c011 = gid i (j + 1) (k + 1)
        and c111 = gid (i + 1) (j + 1) (k + 1) in
        (* 6 tets around the c000-c111 diagonal *)
        List.iter tet
          [ [ c000; c100; c110; c111 ];
            [ c000; c100; c101; c111 ];
            [ c000; c001; c101; c111 ];
            [ c000; c001; c011; c111 ];
            [ c000; c010; c011; c111 ];
            [ c000; c010; c110; c111 ] ]
      done
    done
  done;
  let varr = Array.of_list (List.rev !verts) in
  (* largest connected component (union-find over tris) *)
  let parent = Array.init !nv (fun i -> i) in
  let rec find x =
    if parent.(x) = x then x
    else begin
      parent.(x) <- find parent.(x);
      parent.(x)
    end
  in
  List.iter
    (fun (a, b, c) ->
      parent.(find a) <- find b;
      parent.(find a) <- find c)
    !tris;
  let counts = Hashtbl.create 64 in
  List.iter
    (fun (a, _, _) ->
      let r = find a in
      Hashtbl.replace counts r
        (1 + (try Hashtbl.find counts r with Not_found -> 0)))
    !tris;
  let best =
    Hashtbl.fold
      (fun r c acc -> if c > snd acc then (r, c) else acc)
      counts (-1, -1)
  in
  let kept =
    List.rev (List.fold_left (fun acc ((a, _, _) as t) -> if find a = fst best then t :: acc else acc) [] !tris)
  in
  (* remap to compact vertex list *)
  let remap = Hashtbl.create 8192 in
  let out_v = ref [] and out_n = ref 0 in
  let map id =
    match Hashtbl.find_opt remap id with
    | Some m -> m
    | None ->
        Hashtbl.add remap id !out_n;
        out_v := varr.(id) :: !out_v;
        incr out_n;
        !out_n - 1
  in
  let out_t =
    List.rev_map (fun (a, b, c) -> (map a, map b, map c)) kept
  in
  let out_v = List.rev !out_v in
  let sum =
    List.fold_left
      (fun (sr, sg, sb) ((x, y, z), _) ->
        (* bob -> bevy for field: (x,-z,y) inverse *)
        let (r, g, b) = palette (field (x, z, -.y)) in
        (sr +. r, sg +. g, sb +. b))
      (0., 0., 0.) out_v
  in
  (out_v, out_t, sum, List.length out_v)

let header = {|# Bevy examples/shader_advanced/deferred_raymarch.rs
# semantic copy (MIT/Apache bevy): deferred pipeline,
# fullscreen raymarch of gyroid-shell SDF clipped to
# ball r=1.3 (metallic 0.7, rough 0.25, palette colour)
# written into gbuffer; ground 20x20 srgb(0.3,0.5,0.3)
# at bevy y=-1.5; Cuboid(1.2) srgb(0.2,0.4,0.9) at
# (2.2,-0.9,0.5); DirectionalLight 8000 from (4,8,4),
# AmbientLight 200; Camera3d (4,3,6)->(0,0.2,0). Bevy
# Y-up -> bob Z-up (x,y,z)->(x,-z,y).
# BLOCKED / approximation (registered, not faked):
# - deferred gbuffer/raymarch/SDF-shadow passes: no
#   bob surface. SDF zero set polygonised CPU-side at
#   t=0 (marching tetrahedra, step 0.05, largest
#   component), steel part, palette averaged: real
#   SDF surface, time animation frozen.
# - FreeCamera excluded; ambient -> area fill.
# Regenerate: (cd examples/shader_advanced_deferred_raymarch && ocaml gen.ml)
# Similarity redo (2026-12-30, docs/SIMILARITY.md):
# flat ClearColor background, sun 3 (8000 lux
# calibration with tonemap compensation), area
# ambient fill, gyroid plastic (palette lift).
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/shader_advanced_deferred_raymarch/shader_advanced_deferred_raymarch.humanoc \
#     --out build/examples/shader_advanced_deferred_raymarch --fast --size 854x480 \
#     --frames 150 --fps 30 --render shader_advanced_deferred_raymarch.gif
schema=humanoc-project/1
character_id=707
topology=bevy-shader-advanced-deferred-raymarch/1
params_hash=shader_advanced_deferred_raymarch
rig=none
ground=false
camera=3.4,-5.2,2.7:0.6,0,0.1:45
light=sun:-0.408,0.408,-0.816:1,1,1:3
light=area:0,-7,5:0,0,0:0.9,0.95,1:300:8,5
background=0.169,0.173,0.184:1.35
part=ground:ground.glb:matte:0.3,0.5,0.3
part=cube:cube.glb:plastic:0.2,0.4,0.9
|}

let () =
  Hb_geometry.box_scene (Filename.concat dir "ground.glb")
    (0., 0., -1.51) (20., 20., 0.02) 0.;
  Hb_geometry.box_scene (Filename.concat dir "cube.glb")
    (2.2, -0.5, -0.9) (1.2, 1.2, 1.2) 0.;
  let (verts, tris, (sr, sg, sb), cnt) = polygonise () in
  Glb.write (Filename.concat dir "gyroid.glb") verts tris;
  let oc =
    open_out
      (Filename.concat dir
         "shader_advanced_deferred_raymarch.humanoc")
  in
  output_string oc header;
  let c = float cnt in
  Printf.fprintf oc "part=gyroid:gyroid.glb:plastic:%.4f,%.4f,%.4f\n"
    (sr /. c) (sg /. c) (sb /. c);
  close_out oc;
  Printf.printf
    "shader_advanced_deferred_raymarch: %d verts %d tris\n" cnt
    (List.length tris)
