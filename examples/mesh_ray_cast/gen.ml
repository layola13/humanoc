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
     (camera/light/bloom in mesh_ray_cast.humanoc, written
     below).
   The bounce path below is really cast in this script:
   the six planes are exactly the faces of the cube
   [-0.5,0.5]^3, so MeshRayCast's first-hit + reflect
   loop is the analytic slab intersection computed here
   (hit points/normals asserted on a face, 64 bounces).
   Snapshot elapsed=23.87 s (t=2.6), registered: upstream
   LASER_SPEED 0.03 keeps t near PI for the whole first
   5 s window, where the ray is near-planar and its
   bounces retrace a short cycle; a representative later
   frame (generic 3D direction) is snapshotted instead.
   The path is really cast at that elapsed either way.
   BLOCKED / approximation (registered, not faked): bob /
   project form has no MeshRayCast/gizmo surface, no
   cursor RayMap input (green cursor ray absent), no
   alpha-0.01 material (walls are thin glass slabs, real
   refraction, far more visible than upstream), no HDR
   gradient colours (segment red fades 1.0 -> 0.35 along
   the bounce index instead of brightness 11 -> 1.16;
   bloom=0.1 approximates Bloom::default), no
   TonyMcMapface tonemapping, no black clear colour
   (matte-black backdrop sphere r=8 stands in, bloom
   precedent). Gizmo 1px lines are 0.01-section neon
   bars; hit spheres r=0.009 (upstream 0.005, ~1px here).
   Default part format is GLB, not OBJ (AGENTS.md), via
   tools/glb.ml; run with cwd = this directory
   (tools/humanoc.ml does that on every build/render);
   generated .glb parts are gitignored, regenerated each run. *)
#use "../../tools/glb.ml";;

type vec3 = float * float * float

let add (a, b, c) (d, e, f) : vec3 = (a +. d, b +. e, c +. f)
let sub (a, b, c) (d, e, f) : vec3 = (a -. d, b -. e, c -. f)
let scale s (a, b, c) : vec3 = (s *. a, s *. b, s *. c)
let cross (a, b, c) (d, e, f) : vec3 =
  (b *. f -. c *. e, c *. d -. a *. f, a *. e -. b *. d)
let dot (a, b, c) (d, e, f) = a *. d +. b *. e +. c *. f

let normalize v =
  let l = sqrt (dot v v) in
  if l < 1e-12 then failwith "mesh_ray_cast gen: zero vector"
  else scale (1. /. l) v

(* Bevy y-up -> scene z-up *)
let map (x, y, z) : vec3 = (x, -.z, y)

(* Oriented box in Bevy coords (walls). *)
let write_obox path centre (u, v, w) (ha, hb, hc) =
  let corner (x, y, z) =
    add centre (add (scale (x *. ha) u)
                  (add (scale (y *. hb) v) (scale (z *. hc) w))) in
  let faces =
    [ (scale (-1.) w,
       [ (-.1., -.1., -.1.); (-.1., 1., -.1.); (1., 1., -.1.);
         (1., -.1., -.1.) ]);
      (w,
       [ (-.1., -.1., 1.); (1., -.1., 1.); (1., 1., 1.);
         (-.1., 1., 1.) ]);
      (scale (-1.) v,
       [ (-.1., -.1., -.1.); (1., -.1., -.1.); (1., -.1., 1.);
         (-.1., -.1., 1.) ]);
      (v,
       [ (-.1., 1., -.1.); (-.1., 1., 1.); (1., 1., 1.);
         (1., 1., -.1.) ]);
      (scale (-1.) u,
       [ (-.1., -.1., -.1.); (-.1., -.1., 1.); (-.1., 1., 1.);
         (-.1., 1., -.1.) ]);
      (u,
       [ (1., -.1., -.1.); (1., 1., -.1.); (1., 1., 1.);
         (1., -.1., 1.) ]) ] in
  let vertices =
    List.concat_map
      (fun (n, quad) ->
         List.map (fun p -> (map (corner p), map n)) quad)
      faces in
  let triangles =
    List.concat_map
      (fun f -> let b = 4 * f in
                [ (b, b + 1, b + 2); (b, b + 2, b + 3) ])
      [ 0; 1; 2; 3; 4; 5 ] in
  Glb.write path vertices triangles

(* Square-section bar (gizmo linestrip stand-in). *)
let write_bar path a b h =
  let u = normalize (sub b a) in
  let seed = if abs_float (dot u (0., 1., 0.)) < 0.9
             then (0., 1., 0.) else (1., 0., 0.) in
  let v = normalize (cross u seed) in
  let w = cross u v in
  let corner p sv sw =
    add p (add (scale (sv *. h) v) (scale (sw *. h) w)) in
  let faces =
    [ (scale (-1.) u,
       [ corner a (-1.) (-1.); corner a 1. (-1.);
         corner a 1. 1.; corner a (-1.) 1. ]);
      (u,
       [ corner b (-1.) (-1.); corner b (-1.) 1.;
         corner b 1. 1.; corner b 1. (-1.) ]);
      (scale (-1.) v,
       [ corner a (-1.) (-1.); corner a (-1.) 1.;
         corner b (-1.) 1.; corner b (-1.) (-1.) ]);
      (v,
       [ corner a 1. (-1.); corner b 1. (-1.);
         corner b 1. 1.; corner a 1. 1. ]);
      (scale (-1.) w,
       [ corner a (-1.) (-1.); corner b (-1.) (-1.);
         corner b 1. (-1.); corner a 1. (-1.) ]);
      (w,
       [ corner a (-1.) 1.; corner a 1. 1.;
         corner b 1. 1.; corner b (-1.) 1. ]) ] in
  let vertices =
    List.concat_map
      (fun (n, quad) -> List.map (fun p -> (map p, map n)) quad)
      faces in
  let triangles =
    List.concat_map
      (fun f -> let b0 = 4 * f in
                [ (b0, b0 + 2, b0 + 1); (b0, b0 + 3, b0 + 2) ])
      [ 0; 1; 2; 3; 4; 5 ] in
  Glb.write path vertices triangles

(* Icosphere (subdiv 1), centre + radius, Bevy coords. *)
let write_sphere path (cx, cy, cz) r =
  let t = (1. +. sqrt 5.) /. 2. in
  let raw =
    [ (-1., t, 0.); (1., t, 0.); (-1., -.t, 0.); (1., -.t, 0.);
      (0., -1., t); (0., 1., t); (0., -1., -.t); (0., 1., -.t);
      (t, 0., -1.); (t, 0., 1.); (-.t, 0., -1.); (-.t, 0., 1.) ] in
  let verts = ref (Array.of_list (List.map normalize raw)) in
  let faces = ref
    [ (0, 11, 5); (0, 5, 1); (0, 1, 7); (0, 7, 10); (0, 10, 11);
      (1, 5, 9); (5, 11, 4); (11, 10, 2); (10, 7, 6); (7, 1, 8);
      (3, 9, 4); (3, 4, 2); (3, 2, 6); (3, 6, 8); (3, 8, 9);
      (4, 9, 5); (2, 4, 11); (6, 2, 10); (8, 6, 7); (9, 8, 1) ] in
  let cache = Hashtbl.create 256 in
  let mid a b =
    let key = if a < b then (a, b) else (b, a) in
    match Hashtbl.find_opt cache key with
    | Some i -> i
    | None ->
        let p = normalize (scale 0.5 (add (!verts).(a) (!verts).(b))) in
        verts := Array.append !verts [| p |];
        let i = Array.length !verts - 1 in
        Hashtbl.add cache key i;
        i in
  faces := List.concat_map (fun (a, b, c) ->
    let ab = mid a b and bc = mid b c and ca = mid c a in
    [ (a, ab, ca); (b, bc, ab); (c, ca, bc); (ab, bc, ca) ]) !faces;
  let vertices =
    Array.to_list (Array.map
      (fun p -> (map (add (cx, cy, cz) (scale r p)), map p)) !verts) in
  Glb.write path vertices !faces

(* --- the ray cast itself (MeshRayCast semantics) --- *)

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
    failwith "mesh_ray_cast gen: hit off the box faces";
  (point, normal)

let reflect dir normal = sub dir (scale (2. *. dot dir normal) normal)

let header = {|
# Bevy examples/3d/mesh_ray_cast.rs semantic copy
# (MIT/Apache-2.0 bevy): six inward 1x1 planes at +-0.5
# (gray alpha 0.01) trapping a laser; automatic ray
# t=cos(max(elapsed-4,0)*0.03)*PI, origin
# (sin t,0.5cos3t,cos t)*0.5 toward origin, MeshRayCast
# bounces MAX 64, red gradient linestrip, white origin
# sphere r=0.1, hit spheres r=0.005; cursor green ray;
# DirectionalLight euler (-0.1,0.2,0), Camera3d
# (1.5,1.5,1.5)->origin, TonyMcMapface + Bloom, black
# clear. Snapshot elapsed=23.87s t=2.6 (registered:
# LASER_SPEED 0.03 keeps the first 5s near-planar with
# retracing bounces; representative later frame used).
# Bevy Y-up
# -> bob Z-up: (x,y,z)->(x,-z,y); geometry baked into GLB
# parts by gen.ml (which also writes this file and really
# casts the 64-bounce path against the box faces).
# BLOCKED / approximation (registered, not faked): no
# MeshRayCast/gizmo/cursor surface in bob/project form --
# green cursor ray absent; alpha-0.01 walls are thin
# glass slabs (more visible, real refraction); HDR
# gradient brightness 11->1.16 baked as red fade
# 1.0->0.35, bloom=0.1 for Bloom::default;
# TonyMcMapface blocked (exposure=2 compensates the
# HDR-to-LDR loss); black clear -> matte-black
# backdrop sphere r=8. Gizmo lines are 0.01 neon bars,
# hit spheres r=0.009.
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
bloom=0.1
exposure=2
|}

let () =
  let oc = open_out "mesh_ray_cast.humanoc" in
  output_string oc (String.sub header 1 (String.length header - 1));
  (* six inward planes as thin glass slabs just outside +-0.5 *)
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
       Printf.fprintf oc "part=%s:%s.glb:glass:0.85,0.85,0.9\n"
         name name)
    walls;
  write_sphere "backdrop.glb" (0., 0., 0.) 8.;
  output_string oc "part=backdrop:backdrop.glb:matte:0.008,0.008,0.01\n";
  (* automatic ray at elapsed = 23.87 s, t = 2.6 (see header) *)
  let elapsed = 23.8656 in
  let t = cos (max (elapsed -. 4.) 0. *. 0.03) *. Float.pi in
  let origin = scale 0.5 (sin t, 0.5 *. cos (3. *. t), cos t) in
  let dir = normalize (scale (-1.) origin) in
  Printf.printf "ray origin (%.4f,%.4f,%.4f) dir (%.4f,%.4f,%.4f)\n"
    (let (x, _, _) = origin in x) (let (_, y, _) = origin in y)
    (let (_, _, z) = origin in z) (let (x, _, _) = dir in x)
    (let (_, y, _) = dir in y) (let (_, _, z) = dir in z);
  write_sphere "ray_origin.glb" origin 0.1;
  output_string oc "part=ray_origin:ray_origin.glb:neon:1,1,1\n";
  (* bounce loop, upstream order: cast, record, reflect,
     nudge origin by dir*1e-6 *)
  let rec bounce i pos dir =
    if i < max_bounces then begin
      let hit, normal = cast_ray pos dir in
      let seg = Printf.sprintf "seg_%d" i in
      write_bar (seg ^ ".glb") pos hit 0.005;
      let fade = 0.35 +. 0.65 *. (1. -. float i /. float max_bounces) in
      Printf.fprintf oc "part=%s:%s.glb:neon:%.3f,0.02,0.02\n"
        seg seg fade;
      let marker = Printf.sprintf "hit_%d" i in
      write_sphere (marker ^ ".glb") hit 0.009;
      Printf.fprintf oc "part=%s:%s.glb:neon:%.3f,0.05,0.05\n"
        marker marker (min 1. (fade *. 1.2));
      let dir' = normalize (reflect dir normal) in
      bounce (i + 1) (add hit (scale 1e-6 dir')) dir'
    end in
  bounce 0 origin dir;
  close_out oc;
  Printf.printf "mesh_ray_cast: 6 walls + backdrop + origin + %d segments/hits\n"
    max_bounces
