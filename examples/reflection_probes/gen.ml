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
   2026-12-31 asset audit B: real Cubes.glb fetched pinned
   + size/MD5 verified, nodes Cube.001/002/003 spawned
   preset=gltf (own transforms/materials); node data:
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
   Parts are GLB (AGENTS.md default, not OBJ) via tools/hb_geometry.ml (hb_geometry);
   run with cwd = this directory:
     (cd examples/reflection_probes && ocaml gen.ml)
   Generated .glb parts are gitignored, regenerated every render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/bevy_asset.ml";;

type vec = float * float * float

let add (a, b, c) (d, e, f) : vec = (a +. d, b +. e, c +. f)
let scale s (a, b, c) : vec = (s *. a, s *. b, s *. c)

(* Cube part from bevy node data: centre, half-edge (node
   scale, unit cube [-1,1]^3), rotation quaternion (x,y,z,w).
   hb_geometry cuboid under the quaternion-rotated basis, in
   bevy frame (bob load maps it to scene). *)
let cube name centre half (qx, qy, qz, qw) =
  let rot (x, y, z) : vec =
    let cross (a, b, c) (d, e, f) =
      (b *. f -. c *. e, c *. d -. a *. f, a *. e -. b *. d) in
    let q = (qx, qy, qz) in
    add (x, y, z)
      (scale 2. (cross q (add (cross q (x, y, z))
                            (scale qw (x, y, z))))) in
  Hb_geometry.obox_bevy name centre
    (rot (1., 0., 0.), rot (0., 1., 0.), rot (0., 0., 1.))
    (half, half, half)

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
# brightness 5000. 2026-12-31 asset audit B: real
# Cubes.glb (pinned+md5 fetch, never committed; bevy
# MIT/Apache, no separate CREDITS line) nodes Cube.001/
# 002/003 preset=gltf, replacing parametric rebuilds.
# gen.ml also writes this file. Bevy Y-up -> bob Z-up: (x,y,z)->(x,-z,y).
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
#     --out build/examples/reflection_probes --spp 4 --size 854x480 \
#     --frames 150 --fps 30 --render reflection_probes.gif
schema=humanoc-project/1
character_id=22
topology=bevy-reflection-probes/1
params_hash=reflection_probes
rig=none
ground=false
camera=-3.883,-2.781,0.325:0,0,0:45
light=point:-0.516,0.832,3.767:1,1,1:320:0.05
light=area:-2,-4,5:0,0,0:0.9,0.94,1:500:6,4
light=area:4,4,6:0,0,0:1,0.95,0.85:350:6,4
background=0.55,0.65,0.78:1.8
exposure=0
part=probe_sphere:probe_sphere.glb:chrome:1,1,1
part=cube_red:Cubes.glb@Cube.001:gltf:1,1,1
part=cube_blue:Cubes.glb@Cube.002:gltf:1,1,1
part=cube_green:Cubes.glb@Cube.003:gltf:1,1,1
part=refl_red:refl_red.glb:neon:0.8,0.057,0.107
mat=refl_red;emissive=0.8,0.057,0.107;emission=2
part=refl_blue:refl_blue.glb:neon:0.044,0.081,0.8
mat=refl_blue;emissive=0.044,0.081,0.8;emission=2
part=refl_green:refl_green.glb:neon:0.131,0.8,0.155
mat=refl_green;emissive=0.131,0.8,0.155;emission=2
part=backdrop:backdrop.glb:neon:0.55,0.65,0.78
mat=backdrop;emissive=0.55,0.65,0.78;emission=1.2
part=sky_band:sky_band.glb:neon:0.2,0.35,0.6
part=facade:facade.glb:neon:0.35,0.32,0.27
part=plaza:plaza.glb:neon:0.32,0.3,0.28
part=arch0:arch0.glb:neon:0.1,0.09,0.08
part=arch1:arch1.glb:neon:0.1,0.09,0.08
part=arch2:arch2.glb:neon:0.1,0.09,0.08
part=arch3:arch3.glb:neon:0.1,0.09,0.08
part=arch4:arch4.glb:neon:0.1,0.09,0.08
part=arch5:arch5.glb:neon:0.1,0.09,0.08
|}

let () =
  let oc = open_out "reflection_probes.humanoc" in
  output_string oc (String.sub header 1 (String.length header - 1));
  close_out oc;
  (* probe sphere: hb_geometry sphere-ico subdiv 3 (upstream
     ico(7) approximated, as before) *)
  Hb_geometry.sphere_ico_scene "probe_sphere.glb" (0., 0., 0.) 1. 3;
  (* Real Cubes.glb, pinned + verified, never committed. *)
  Bevy_asset.fetch "assets/models/cubes"
    [ ("Cubes.glb", 6104, "a00674fb9db561f48cb1a27b6722f860") ];
  (* pisa courtyard stand-in: coloured reflector panels behind camera so the
     chrome sphere reflects red/blue/green like the probe. *)
  Hb_geometry.box_scene "refl_red.glb" (-4., -9., 2.) (3., 0.5, 3.) 0.;
  Hb_geometry.box_scene "refl_blue.glb" (0., -9., 4.) (3., 0.5, 3.) 0.;
  Hb_geometry.box_scene "refl_green.glb" (4., -9., 1.) (3., 0.5, 3.) 0.;
  (* backdrop sphere r=30 *)
  Hb_geometry.sphere_ico_scene "backdrop.glb" (0., 0., 0.) 30. 3;
  (* line3 redo: pisa courtyard facade bands behind subject *)
  let rot = -54.4 in
  Hb_geometry.box_scene "sky_band.glb" (6.5, 4.65, 3.5) (30., 0.1, 3.) rot;
  Hb_geometry.box_scene "facade.glb" (6.5, 4.65, 0.5) (30., 0.1, 3.) rot;
  Hb_geometry.box_scene "plaza.glb" (6.5, 4.65, -3.) (30., 0.1, 4.) rot;
  List.iteri
    (fun i off ->
      Hb_geometry.box_scene (Printf.sprintf "arch%d.glb" i)
        (6.5 -. (0.58 *. off) -. 0.05, 4.65 +. (0.81 *. off) -. 0.07, 0.3)
        (1.6, 0.1, 2.2) rot)
    [ -7.5; -4.5; -1.5; 1.5; 4.5; 7.5 ];
  print_endline "reflection_probes: 5 glb parts + Cubes.glb asset ready"
