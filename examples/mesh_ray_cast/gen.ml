(* Bevy examples/3d/mesh_ray_cast.rs -> GLB parts
   (MIT/Apache upstream). Semantics copied (Bevy coords,
   y-up; mapped to bob z-up (x,y,z)->(x,-z,y) at emission):
   - six Plane3d (1x1) facing inward at +-0.5 on each axis,
     gray alpha 0.01: a unit box trapping the laser;
   - automatic ray: t = cos(max(elapsed-4,0)*0.03)*PI,
     origin (sin t, 0.5 cos 3t, cos t)*0.5, direction
     toward origin; MeshRayCast bounces it MAX_BOUNCES=64
     times, reflecting off hit normals, drawn as a red
     linestrip_gradient (brightness 1+10*(1-i/64)) with a
     white gizmo sphere r=0.1 at the origin and r=0.005
     spheres at hits;
   - cursor ray (green) from RayMap, DirectionalLight
     euler XYZ (-0.1,0.2,0), Camera3d (1.5,1.5,1.5)->
     origin, TonyMcMapface + Bloom, ClearColor BLACK
     (camera/light/bloom/background in
     mesh_ray_cast.humanoc, written below).
   The bounce path below is really cast in this script:
   the six planes are exactly the faces of the cube
   [-0.5,0.5]^3, so MeshRayCast's first-hit + reflect
   loop is the analytic slab intersection computed here
   (hit points/normals asserted on a face, 64 bounces).
   Snapshot elapsed=31.96 s (t=2.10), registered: upstream
   LASER_SPEED 0.03 keeps t near PI for the whole first
   5 s window, where the ray is near-planar and its
   bounces retrace a short cycle; a representative later
   frame (generic 3D direction, diagonal web filling the
   box) is snapshotted instead. The path is really cast
   at that elapsed either way.
   BLOCKED / approximation (registered, not faked): bob /
   project form has no MeshRayCast/gizmo/cursor surface
   (green cursor ray absent). Alpha-0.01 walls are thin
   matte slabs with mat alpha=0.1 (faint box outline, no
   glass refraction streak). HDR gradient brightness
   11->1.16 is baked as neon red fade 1.0->0.25 plus
   emissive emission 5.0->0.15 along the bounce index
   (hit spheres brighter, upstream brightness*2);
   bloom=0.3 for Bloom::default, exposure=2 compensates
   TonyMcMapface/HDR-to-LDR loss. ClearColor BLACK is
   background=0,0,0 plus the matte-black backdrop sphere
   r=8. Gizmo 1px lines are 0.0044-section neon bars;
   the white gizmo sphere is three orthogonal wire rings
   r=0.1 (gizmos.sphere is wireframe, not solid); hit
   spheres r=0.0055 (upstream 0.005).
   Default part format is GLB, not OBJ (AGENTS.md), via
   hb_geometry primitives via tools/hb_geometry.ml (hb_cli
   geometry); run with cwd = this directory
   (tools/humanoc.ml does that on every build/render);
   generated .glb parts are gitignored, regenerated each
   run. Colour/emission values are integer milliunits
   (see milli below) so main.rt Extract matches exactly. *)
#use "../../tools/hb_geometry.ml";;

type vec3 = float * float * float
let add (a, b, c) (d, e, f) : vec3 = (a +. d, b +. e, c +. f)
let sub (a, b, c) (d, e, f) : vec3 = (a -. d, b -. e, c -. f)
let scale s (a, b, c) : vec3 = (s *. a, s *. b, s *. c)
let dot (a, b, c) (d, e, f) = a *. d +. b *. e +. c *. f
let normalize v =
  let l = sqrt (dot v v) in scale (1. /. l) v
let fmt f = Printf.sprintf "%.9g" f

(* Round to integer milliunits; main.rt computes the same
   milli values with the same formulas. *)
let milli x = int_of_float (x *. 1000. +. 0.5)
let fmt_milli m =
  if m mod 1000 = 0 then string_of_int (m / 1000)
  else
    let s = Printf.sprintf "%d.%03d" (m / 1000) (m mod 1000) in
    let rec trim s =
      if s.[String.length s - 1] = '0'
      then trim (String.sub s 0 (String.length s - 1))
      else s in
    trim s

(* Oriented box in Bevy coords: hb_geometry cuboid under
   the (u,v,w) basis. *)
let write_obox path centre (u, v, w) (ha, hb, hc) =
  Hb_geometry.geometry "cuboid" path
    (Some
       (Printf.sprintf "size=%s:%s:%s"
          (fmt (2. *. ha)) (fmt (2. *. hb)) (fmt (2. *. hc))))
    centre (Hb_geometry.basis_arg (u, v, w))
(* Square-section bar a->b in Bevy coords: hb_geometry tube. *)
let write_bar path a b h =
  (* Corner bounces can land pos~=hit (gseg_59): extend a
     near-zero segment to 0.01 so the tube has volume and
     hb_cli verify does not fail on a degenerate part. *)
  let d = sub b a in
  let len = sqrt (dot d d) in
  let b =
    if len < 0.01 then
      let dir =
        if len < 1e-9 then (1., 0., 0.) else scale (1. /. len) d
      in
      add a (scale 0.01 dir)
    else b
  in
  let pt (x, y, z) = fmt x ^ ":" ^ fmt y ^ ":" ^ fmt z in
  Hb_geometry.geometry "tube" path
    (Some
       (Printf.sprintf "points=%s|%s,half=%s,closed=0"
          (pt a) (pt b) (fmt h)))
    (0., 0., 0.) []
(* Closed wire ring in Bevy coords: tube through 24 points
   on the circle centre + r*(cos a * u + sin a * v). *)
let write_ring path centre u v r h =
  let pt (x, y, z) = fmt x ^ ":" ^ fmt y ^ ":" ^ fmt z in
  let pts =
    List.init 24 (fun i ->
      let a = 2. *. Float.pi *. float i /. 24. in
      pt (add centre
            (add (scale (r *. cos a) u) (scale (r *. sin a) v)))) in
  Hb_geometry.geometry "tube" path
    (Some
       (Printf.sprintf "points=%s,half=%s,closed=1"
          (String.concat "|" pts) (fmt h)))
    (0., 0., 0.) []
(* Icosphere (subdiv 1), centre + radius, Bevy coords. *)
let write_sphere path centre r =
  Hb_geometry.geometry "sphere-ico" path
    (Some (Printf.sprintf "radius=%s,subdivisions=1" (fmt r)))
    centre []

let max_bounces = 64

(* First hit of ray origin+dir*t (t>eps) with the inward
   faces of [-0.5,0.5]^3; returns (point, inward normal).
   Upstream hit.normal is the plane's facing normal. *)
let cast_ray origin dir =
  let o = match origin with (x, y, z) -> [| x; y; z |] in
  let d = match dir with (x, y, z) -> [| x; y; z |] in
  let best_t = ref 1e30 and best_axis = ref (-1) in
  for i = 0 to 2 do
    if abs_float d.(i) > 1e-12 then begin
      let wall = if d.(i) > 0. then 0.5 else -0.5 in
      let t = (wall -. o.(i)) /. d.(i) in
      if t > 1e-9 && t < !best_t then begin
        best_t := t; best_axis := i
      end
    end
  done;
  if !best_axis < 0 then failwith "mesh_ray_cast gen: ray escaped box";
  let point = add origin (scale !best_t dir) in
  let normal =
    let s = if d.(!best_axis) > 0. then -1. else 1. in
    match !best_axis with
    | 0 -> (s, 0., 0.) | 1 -> (0., s, 0.) | _ -> (0., 0., s) in
  (* assert the hit really lies on a box face, in bounds *)
  let (px, py, pz) = point in
  let on_face c = abs_float (abs_float c -. 0.5) < 1e-6 in
  if not (on_face px || on_face py || on_face pz)
     || abs_float px > 0.500001 || abs_float py > 0.500001
     || abs_float pz > 0.500001 then
    failwith
      (Printf.sprintf
         "mesh_ray_cast gen: hit off the box faces (%.6f,%.6f,%.6f)"
         px py pz);
  (point, normal)

let reflect dir normal = sub dir (scale (2. *. dot dir normal) normal)

let header = {|
# Bevy examples/3d/mesh_ray_cast.rs semantic copy
# (MIT/Apache-2.0 bevy): six inward 1x1 planes at +-0.5
# (gray alpha 0.01) trapping a laser; automatic ray
# t=cos(max(elapsed-4,0)*0.03)*PI, origin
# (sin t,0.5cos3t,cos t)*0.5 toward origin, MeshRayCast
# bounces MAX 64, red gradient linestrip, white origin
# gizmo sphere r=0.1, hit spheres r=0.005; cursor green
# ray; DirectionalLight euler (-0.1,0.2,0), Camera3d
# (1.5,1.5,1.5)->origin, TonyMcMapface + Bloom, black
# clear. Snapshot elapsed=31.96s t=2.10 (registered:
# LASER_SPEED 0.03 keeps the first 5s near-planar with
# retracing bounces; representative later frame used).
# Bevy Y-up -> bob Z-up: (x,y,z)->(x,-z,y); geometry
# baked into GLB parts by gen.ml (which also writes this
# file and really casts the 64-bounce path).
# BLOCKED / approximation (registered, not faked): no
# MeshRayCast/gizmo/cursor surface in bob/project form
# -- green cursor ray absent; alpha-0.01 walls are thin
# matte slabs with alpha=0.1 (faint box outline); HDR
# gradient brightness 11->1.16 baked as red fade
# 1.0->0.25 + emissive emission 5.0->0.15, bloom=0.3 for
# Bloom::default; TonyMcMapface blocked (exposure=2
# compensates); black clear = background=0,0,0 +
# matte-black backdrop sphere r=8. Gizmo lines are
# 0.0044-section neon bars, origin sphere is three wire
# rings r=0.1, hit spheres r=0.0055.
# Regenerate: (cd examples/mesh_ray_cast && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/mesh_ray_cast/mesh_ray_cast.humanoc \
#     --out build/examples/mesh_ray_cast --fast --size 854x480 \
#     --frames 150 --fps 30 --render mesh_ray_cast.gif
schema=humanoc-project/1
character_id=19
topology=bevy-mesh-ray-cast/1
params_hash=mesh_ray_cast
rig=none
ground=false
camera=1.5,-1.5,1.5:0,0,0:45
light=sun:0.199,0.975,-0.099:1,1,1:1
bloom=0.22
background=0,0,0
exposure=2
|}

let () =
  let oc = open_out "mesh_ray_cast.humanoc" in
  output_string oc (String.sub header 1 (String.length header - 1));
  (* six inward planes as thin alpha slabs just outside +-0.5 *)
  let walls =
    [ ("wall_px", (0.505, 0., 0.), (0.005, 0.5, 0.5));
      ("wall_nx", (-0.505, 0., 0.), (0.005, 0.5, 0.5));
      ("wall_py", (0., 0.505, 0.), (0.5, 0.005, 0.5));
      ("wall_ny", (0., -0.505, 0.), (0.5, 0.005, 0.5));
      ("wall_pz", (0., 0., 0.505), (0.5, 0.5, 0.005));
      ("wall_nz", (0., 0., -0.505), (0.5, 0.5, 0.005)) ] in
  List.iter
    (fun (name, centre, half) ->
       write_obox (name ^ ".glb") centre
         ((1., 0., 0.), (0., 1., 0.), (0., 0., 1.)) half;
       Printf.fprintf oc
         "part=%s:%s.glb:matte:0.5,0.5,0.5\nmat=%s;alpha=0.1\n"
         name name name)
    walls;
  write_sphere "backdrop.glb" (0., 0., 0.) 8.;
  output_string oc "part=backdrop:backdrop.glb:matte:0.008,0.008,0.01\n";
  (* automatic ray at elapsed = 31.96 s, t = 2.10 (see header) *)
  let elapsed = 31.955750 in
  let t = cos (max (elapsed -. 4.) 0. *. 0.03) *. Float.pi in
  let origin = scale 0.5 (sin t, 0.5 *. cos (3. *. t), cos t) in
  let dir = normalize (scale (-1.) origin) in
  Printf.printf "ray origin (%.4f,%.4f,%.4f) dir (%.4f,%.4f,%.4f) t=%.4f\n"
    (let (x, _, _) = origin in x) (let (_, y, _) = origin in y)
    (let (_, _, z) = origin in z) (let (x, _, _) = dir in x)
    (let (_, y, _) = dir in y) (let (_, _, z) = dir in z) t;
  (* white gizmo sphere r=0.1 as three orthogonal wire rings *)
  let rings =
    [ ("ray_origin_x", (0., 1., 0.), (0., 0., 1.));
      ("ray_origin_y", (1., 0., 0.), (0., 0., 1.));
      ("ray_origin_z", (1., 0., 0.), (0., 1., 0.)) ] in
  List.iter
    (fun (name, u, v) ->
       write_ring (name ^ ".glb") origin u v 0.1 0.0022;
       Printf.fprintf oc
         "part=%s:%s.glb:neon:1,1,1\n\
          mat=%s;emissive=1,1,1;emission=1.2\n"
         name name name)
    rings;
  (* bounce loop, upstream order: cast, record, reflect,
     nudge origin by dir*1e-6. Colour/emission milliunits:
     f = 1 - i/64; seg red = 0.25+0.75f, emission =
     0.15+4.85f^2; hit red = min(1, 0.42+0.78f), emission =
     0.3+6.7f^2 (upstream hit brightness*2). *)
  let rec bounce i pos dir =
    if i < max_bounces then begin
      let hit, normal = cast_ray pos dir in
      let f = 1. -. float i /. float max_bounces in
      let seg = Printf.sprintf "seg_%d" i in
      write_bar (seg ^ ".glb") pos hit 0.003;
      Printf.fprintf oc
        "part=%s:%s.glb:neon:%s,0.02,0.02\n\
         mat=%s;emissive=1,0.12,0.08;emission=%s\n"
        seg seg (fmt_milli (milli (0.25 +. 0.75 *. f)))
        seg (fmt_milli (milli (0.15 +. 4.85 *. f *. f)));
      let marker = Printf.sprintf "hit_%d" i in
      write_sphere (marker ^ ".glb") hit 0.0055;
      Printf.fprintf oc
        "part=%s:%s.glb:neon:%s,0.05,0.05\n\
         mat=%s;emissive=1,0.2,0.15;emission=%s\n"
        marker marker
        (fmt_milli (milli (min 1. (0.42 +. 0.78 *. f))))
        marker (fmt_milli (milli (0.3 +. 6.7 *. f *. f)));
      let dir' = normalize (reflect dir normal) in
      bounce (i + 1) (add hit (scale 1e-6 dir')) dir'
    end in
  bounce 0 origin dir;
  (* line3 redo 2026-12-31: green cursor ray (RayMap),
     representative cursor aimed at (0.15,0.1,-0.2) from
     the camera (1.5,1.5,1.5): segment from camera to the
     box entry face, then the same 64-bounce cast inside,
     green gradient like upstream css::GREEN. *)
  let cam = (1.5, 1.5, 1.5) in
  let gdir = normalize (sub (0.17, 0.08, -0.18) cam) in
  let (gx, gy, gz) = gdir and (cx, cy, cz) = cam in
  let near a c =
    if a > 0. then (-0.5 -. c) /. a else (0.5 -. c) /. a in
  let t_enter =
    max (near gx cx) (max (near gy cy) (near gz cz)) in
  let entry = add cam (scale t_enter gdir) in
  let (ex, ey, ez) = entry in
  let entry_normal =
    if abs_float (abs_float ex -. 0.5) < 1e-6 then
      (if ex > 0. then (1., 0., 0.) else (-1., 0., 0.))
    else if abs_float (abs_float ey -. 0.5) < 1e-6 then
      (if ey > 0. then (0., 1., 0.) else (0., -1., 0.))
    else if ez > 0. then (0., 0., 1.) else (0., 0., -1.) in
  let rec gbounce i pos dir =
    if i < max_bounces then begin
      let hit, normal = cast_ray pos dir in
      let f = 1. -. float i /. float max_bounces in
      let seg = Printf.sprintf "gseg_%d" i in
      write_bar (seg ^ ".glb") pos hit 0.003;
      Printf.fprintf oc
        "part=%s:%s.glb:neon:0.02,%s,0.02\n\
         mat=%s;emissive=0.12,1,0.12;emission=%s\n"
        seg seg (fmt_milli (milli ((0.25 +. 0.75 *. f) *. 0.5)))
        seg (fmt_milli (milli (0.06 +. 1.94 *. f *. f)));
      let marker = Printf.sprintf "ghit_%d" i in
      write_sphere (marker ^ ".glb") hit 0.0055;
      Printf.fprintf oc
        "part=%s:%s.glb:neon:0.05,%s,0.05\n\
         mat=%s;emissive=0.2,1,0.2;emission=%s\n"
        marker marker
        (fmt_milli (milli (min 1. (0.42 +. 0.78 *. f))))
        marker (fmt_milli (milli (0.12 +. 2.68 *. f *. f)));
      let dir' = normalize (reflect dir normal) in
      let (hx, hy, hz) = add hit (scale 1e-6 dir') in
      let clamp v = max (-0.499999) (min 0.499999 v) in
      gbounce (i + 1) (clamp hx, clamp hy, clamp hz) dir'
    end in
  (* inward-facing planes: the cursor ray passes the entry
     face (backface) and first hits a far inner wall, so
     the bounce cast starts at entry with the original
     direction. *)
  ignore entry_normal;
  gbounce 0 (add entry (scale 1e-6 gdir)) gdir;
  close_out oc;
  Printf.printf
    "mesh_ray_cast: 6 walls + backdrop + 3 origin rings + %d segments/hits\n"
    max_bounces
