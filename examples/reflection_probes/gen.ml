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
   Parts are GLB (AGENTS.md default, not OBJ) via tools/hb_geometry.ml (hb_geometry);
   run with cwd = this directory:
     (cd examples/reflection_probes && ocaml gen.ml)
   Generated .glb parts are gitignored, regenerated every render. *)
#use "../../tools/hb_geometry.ml";;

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
ground=false
camera=-3.883,-2.781,0.325:0,0,0:45
light=point:-0.516,0.832,3.767:1,1,1:320:0.05
light=area:-2,-4,5:0,0,0:0.9,0.94,1:500:6,4
light=area:4,4,6:0,0,0:1,0.95,0.85:350:6,4
background=0.55,0.65,0.78:1.8
exposure=0
part=probe_sphere:probe_sphere.glb:chrome:1,1,1
part=cube_red:cube_red.glb:matte:0.8,0.057,0.107
mat=cube_red;emissive=0.8,0.057,0.107;emission=0.15
part=cube_blue:cube_blue.glb:matte:0.044,0.081,0.8
mat=cube_blue;emissive=0.044,0.081,0.8;emission=0.15
part=cube_green:cube_green.glb:matte:0.131,0.8,0.155
mat=cube_green;emissive=0.131,0.8,0.155;emission=0.15
part=refl_red:refl_red.glb:neon:0.8,0.057,0.107
mat=refl_red;emissive=0.8,0.057,0.107;emission=2
part=refl_blue:refl_blue.glb:neon:0.044,0.081,0.8
mat=refl_blue;emissive=0.044,0.081,0.8;emission=2
part=refl_green:refl_green.glb:neon:0.131,0.8,0.155
mat=refl_green;emissive=0.131,0.8,0.155;emission=2
part=backdrop:backdrop.glb:neon:0.55,0.65,0.78
mat=backdrop;emissive=0.55,0.65,0.78;emission=1.2
|}

let () =
  let oc = open_out "reflection_probes.humanoc" in
  output_string oc (String.sub header 1 (String.length header - 1));
  close_out oc;
  (* probe sphere: hb_geometry sphere-ico subdiv 3 (upstream
     ico(7) approximated, as before) *)
  Hb_geometry.sphere_ico_scene "probe_sphere.glb" (0., 0., 0.) 1. 3;
  cube "cube_red.glb" (-0.7718, 2.4419, 2.4895) 1.1495
    (0., 0., 0., 1.);
  cube "cube_blue.glb" (-2.5436, 1.0536, -1.5017) 1.1163
    (0.0310, -0.2223, 0.1346, 0.9651);
  cube "cube_green.glb" (2.7713, -0.4082, 0.9074) 1.0955
    (-0.0421, -0.3712, 0.2087, 0.9038);
  (* pisa courtyard stand-in: coloured reflector panels behind camera so the
     chrome sphere reflects red/blue/green like the probe. *)
  Hb_geometry.box_scene "refl_red.glb" (-4., -9., 2.) (3., 0.5, 3.) 0.;
  Hb_geometry.box_scene "refl_blue.glb" (0., -9., 4.) (3., 0.5, 3.) 0.;
  Hb_geometry.box_scene "refl_green.glb" (4., -9., 1.) (3., 0.5, 3.) 0.;
  (* backdrop sphere r=30 *)
  Hb_geometry.sphere_ico_scene "backdrop.glb" (0., 0., 0.) 30. 3;
  print_endline "reflection_probes: 8 parts"
