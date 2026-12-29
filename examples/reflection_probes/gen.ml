(* Bevy examples/3d/reflection_probes.rs -> GLB parts (MIT/
   Apache upstream). Semantics copied, default state
   (ReflectionMode::ReflectionProbe, rotating = false, sphere
   roughness 0.2): white metallic sphere Sphere r=1 ico(7),
   metallic 1.0, perceptual_roughness 0.2 at origin; camera
   bevy (-3.883,0.325,2.781) -> origin, Hdr, Exposure ev100
   11.0, Tonemapping::AcesFitted; Cubes.glb scene (three
   coloured cubes + KHR_lights_punctual point light) reflected
   in the sphere via a pre-generated EnvironmentMapLight probe
   (pisa diffuse + cubes_reflection_probe specular, intensity
   5000, ParallaxCorrection::None, probe volume scale 2
   enclosing the sphere) plus a camera EnvironmentMapLight
   (pisa diffuse/specular, intensity 5000) and pisa Skybox
   brightness 5000. Space cycles probe / generated / env-map
   modes, Enter toggles rotation, Up/Down change roughness.
   Cube transforms/colours and the point light read from the
   upstream Cubes.glb nodes/materials/extensions and rebuilt
   parametrically:
     Cube.001 red   (0.800,0.057,0.107) scale 1.1495
       at bevy (-0.772,2.442,2.490), no rotation
     Cube.002 blue  (0.044,0.081,0.800) scale 1.1163
       at bevy (-2.544,1.054,-1.502),
       quat (0.031,-0.222,0.135,0.965)
     Cube.003 green (0.131,0.800,0.155) scale 1.0955
       at bevy (2.771,-0.408,0.907),
       quat (-0.042,-0.371,0.209,0.904)
     Point light bevy (-0.516,3.767,-0.832), intensity 79.58
   (unit cube mesh spans [-1,1]^3, so edge = 2*scale).
   Equivalence: a reflection probe is a pre-baked cubemap of
   the surroundings sampled by the metal sphere; bob path
   tracing reflects the actual cubes/environment in the chrome
   sphere live -- same reflected image, no cubemap, and
   parallax is exact rather than disabled. This script also
   writes reflection_probes.humanoc (bloom_3d precedent).
   Bevy Y-up -> bob Z-up: (x,y,z) -> (x,-z,y) (proper rotation,
   winding preserved); cube corners are rotated in bevy space
   by their node quaternion, then mapped.
   Parts are GLB (AGENTS.md default, not OBJ) via tools/glb.ml;
   run with cwd = this directory:
     (cd examples/reflection_probes && ocaml gen.ml)
   Generated .glb parts are gitignored, regenerated every render. *)
#use "../../tools/glb.ml";;

type vec = float * float * float

let add (a, b, c) (d, e, f) : vec = (a +. d, b +. e, c +. f)
let scale s (a, b, c) : vec = (s *. a, s *. b, s *. c)
(* bevy Y-up -> bob Z-up *)
let to_bob (x, y, z) : vec = (x, -.z, y)

(* icosphere (subdiv 3), bob coords, smooth normals *)
let sphere name (cx, cy, cz) r =
  let t = (1. +. sqrt 5.) /. 2. in
  let raw =
    [ (-1., t, 0.); (1., t, 0.); (-1., -.t, 0.); (1., -.t, 0.);
      (0., -1., t); (0., 1., t); (0., -1., -.t); (0., 1., -.t);
      (t, 0., -1.); (t, 0., 1.); (-.t, 0., -1.); (-.t, 0., 1.) ] in
  let norm (x, y, z) =
    let l = sqrt (x *. x +. y *. y +. z *. z) in
    (x /. l, y /. l, z /. l) in
  let verts = ref (Array.of_list (List.map norm raw)) in
  let faces = ref
    [ (0, 11, 5); (0, 5, 1); (0, 1, 7); (0, 7, 10); (0, 10, 11);
      (1, 5, 9); (5, 11, 4); (11, 10, 2); (10, 7, 6); (7, 1, 8);
      (3, 9, 4); (3, 4, 2); (3, 2, 6); (3, 6, 8); (3, 8, 9);
      (4, 9, 5); (2, 4, 11); (6, 2, 10); (8, 6, 7); (9, 8, 1) ] in
  for _ = 1 to 3 do
    let cache = Hashtbl.create 4096 in
    let mid a b =
      let key = if a < b then (a, b) else (b, a) in
      match Hashtbl.find_opt cache key with
      | Some i -> i
      | None ->
          let (ax, ay, az) = (!verts).(a)
          and (bx, by, bz) = (!verts).(b) in
          let p = norm ((ax +. bx) /. 2., (ay +. by) /. 2.,
                        (az +. bz) /. 2.) in
          verts := Array.append !verts [| p |];
          let i = Array.length !verts - 1 in
          Hashtbl.add cache key i; i in
    faces := List.concat_map (fun (a, b, c) ->
      let ab = mid a b and bc = mid b c and ca = mid c a in
      [ (a, ab, ca); (b, bc, ab); (c, ca, bc); (ab, bc, ca) ]) !faces
  done;
  let vertices =
    Array.to_list (Array.map (fun (x, y, z) ->
      ((cx +. r *. x, cy +. r *. y, cz +. r *. z), (x, y, z))) !verts) in
  Glb.write name vertices !faces

(* Cube part from bevy node data: centre, half-edge (node
   scale, unit cube [-1,1]^3), rotation quaternion (x,y,z,w).
   Corners rotated in bevy space, then mapped to bob. *)
let cube name centre half (qx, qy, qz, qw) =
  let rot (x, y, z) : vec =
    (* v' = v + 2 * cross(q.xyz, cross(q.xyz, v) + qw * v) *)
    let cross (a, b, c) (d, e, f) =
      (b *. f -. c *. e, c *. d -. a *. f, a *. e -. b *. d) in
    let q = (qx, qy, qz) in
    add (x, y, z)
      (scale 2. (cross q (add (cross q (x, y, z))
                            (scale qw (x, y, z))))) in
  let corner sx sy sz =
    to_bob (add centre (rot (sx *. half, sy *. half, sz *. half))) in
  let normal n = to_bob (rot n) in
  let faces =
    [ ((0., 0., -1.),
       [ (-1., -1., -1.); (-1., 1., -1.); (1., 1., -1.); (1., -1., -1.) ]);
      ((0., 0., 1.),
       [ (-1., -1., 1.); (1., -1., 1.); (1., 1., 1.); (-1., 1., 1.) ]);
      ((0., -1., 0.),
       [ (-1., -1., -1.); (1., -1., -1.); (1., -1., 1.); (-1., -1., 1.) ]);
      ((0., 1., 0.),
       [ (-1., 1., -1.); (-1., 1., 1.); (1., 1., 1.); (1., 1., -1.) ]);
      ((-1., 0., 0.),
       [ (-1., -1., -1.); (-1., -1., 1.); (-1., 1., 1.); (-1., 1., -1.) ]);
      ((1., 0., 0.),
       [ (1., -1., -1.); (1., 1., -1.); (1., 1., 1.); (1., -1., 1.) ]) ] in
  let vertices =
    List.concat_map
      (fun (n, quad) ->
         List.map (fun (sx, sy, sz) -> (corner sx sy sz, normal n)) quad)
      faces in
  let triangles =
    List.concat_map
      (fun f -> let b = 4 * f in [ (b, b + 1, b + 2); (b, b + 2, b + 3) ])
      [ 0; 1; 2; 3; 4; 5 ] in
  Glb.write name vertices triangles

let header = {|
# Bevy examples/3d/reflection_probes.rs semantic copy
# (MIT/Apache bevy), default mode ReflectionProbe, rotation
# paused, roughness 0.2: white metallic sphere r=1 at origin
# (metallic 1, perceptual_roughness 0.2); camera bevy
# (-3.883,0.325,2.781)->origin fov 45, Hdr, Exposure ev100
# 11, AcesFitted tonemapping; Cubes.glb scene (red/blue/green
# cubes + point light bevy (-0.516,3.767,-0.832) intensity
# 79.58) reflected via EnvironmentMapLight probe (pisa
# diffuse + cubes specular cubemaps, intensity 5000,
# ParallaxCorrection::None) + camera env map + pisa skybox
# brightness 5000. Cube transforms/colours from the asset
# nodes, rebuilt parametrically by gen.ml (which also writes
# this file). Bevy Y-up -> bob Z-up: (x,y,z)->(x,-z,y).
# Equivalence / blocked, not faked:
# - Reflection probe / env-map cubemaps (ktx2, intensity
#   5000, generated-env-map mode): no cubemap/light-probe
#   surface in the project form. bob path tracing reflects
#   the actual cubes and environment in the chrome sphere
#   live -- the same reflected image the probe pre-bakes,
#   with exact parallax instead of ParallaxCorrection::None.
# - Pisa skybox photo: neon pale backdrop sphere r=30 (its
#   emission is the env/skybox light the chrome reflects);
#   an area fill from above-front stands in for env-map
#   diffuse intensity. Metallic/roughness 1.0/0.2 -> bob
#   chrome preset (no numeric PBR knobs in project form).
# - Hdr/Exposure/AcesFitted, Space mode cycling, Enter
#   rotation, Up/Down roughness, UI text: static project,
#   default state, blocked.
# Regenerate: (cd examples/reflection_probes && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/reflection_probes/reflection_probes.humanoc \
#     --out build/examples/reflection_probes --fast --size 854x480 \
#     --frames 150 --fps 30 --render reflection_probes.gif
schema=humanoc-project/1
character_id=22
topology=bevy-reflection-probes/1
params_hash=reflection_probes
rig=none
camera=-3.883,-2.781,0.325:0,0,0:45
light=point:-0.516,0.832,3.767:1,1,1:90:0.05
light=area:-2,-4,5:0,0,0:0.9,0.94,1:120:6,4
part=probe_sphere:probe_sphere.glb:chrome:1,1,1
part=cube_red:cube_red.glb:matte:0.8,0.057,0.107
part=cube_blue:cube_blue.glb:matte:0.044,0.081,0.8
part=cube_green:cube_green.glb:matte:0.131,0.8,0.155
part=backdrop:backdrop.glb:neon:0.32,0.4,0.52
|}

let () =
  let oc = open_out "reflection_probes.humanoc" in
  output_string oc (String.sub header 1 (String.length header - 1));
  close_out oc;
  sphere "probe_sphere.glb" (0., 0., 0.) 1.;
  cube "cube_red.glb" (-0.7718, 2.4419, 2.4895) 1.1495
    (0., 0., 0., 1.);
  cube "cube_blue.glb" (-2.5436, 1.0536, -1.5017) 1.1163
    (0.0310, -0.2223, 0.1346, 0.9651);
  cube "cube_green.glb" (2.7713, -0.4082, 0.9074) 1.0955
    (-0.0421, -0.3712, 0.2087, 0.9038);
  (* backdrop reuses the sphere writer at subdiv 3; r=30 *)
  sphere "backdrop.glb" (0., 0., 0.) 30.;
  print_endline "reflection_probes: 5 parts"
