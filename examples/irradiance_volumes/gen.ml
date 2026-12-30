(* Bevy examples/3d/irradiance_volumes.rs -> GLB parts
   (MIT/Apache upstream). Semantics copied, default state:
   IrradianceVolumeExample.glb coloured floor (four quadrant
   materials red / blue-violet / teal / green, plane scaled
   20.2 so quadrants span ~20 units each way), silver sphere
   (Sphere r=1, scale 2, centre bevy (0,2,0), material SILVER),
   PointLight bevy (4.0762,5.9039,1.0055) intensity 250000 with
   shadows, camera bevy (-10.012,4.8605,13.281) -> origin with
   pisa specular skybox brightness 150, GlobalAmbientLight
   brightness 0, IrradianceVolume intensity 1800 sampling
   Example.vxgi.ktx2 voxels (the indirect light source; Space
   toggles it against a flat ambient 0.06*1800). Voxel-cube
   visualisation and the animated fox start hidden.
   Floor quadrant colours/placement read from the upstream GLB
   materials + primitive bounds (scale -20.2 flips both axes):
   bevy x<0,z>0 red (0.80,0,0.004); x<0,z<0 blue-violet
   (0.16,0,0.80); x>0,z<0 teal (0,0.80,0.75); x>0,z>0 green
   (0.15,0.80,0). Rebuilt parametrically as four quadrant slabs.
   Equivalence: an irradiance volume is pre-baked indirect
   illumination sampled per-object; bob path tracing computes
   the same colour bleeding live -- the silver sphere picks up
   red/green/blue/teal bounce from the floor quadrants with no
   voxel texture. This script also writes
   irradiance_volumes.humanoc (bloom_3d precedent).
   Bevy Y-up -> bob Z-up: (x,y,z) -> (x,-z,y); parts below are
   already in bob scene coordinates (floor top at z=0, sphere
   centre (0,0,2) r=2, camera (-10.012,-13.281,4.8605)).
   Parts are GLB (AGENTS.md default, not OBJ) via hb_geometry (tools/hb_geometry.ml -> hb_cli geometry);
   run with cwd = this directory:
     (cd examples/irradiance_volumes && ocaml gen.ml)
   Generated .glb parts are gitignored, regenerated every render. *)
#use "../../tools/hb_geometry.ml";;

let header = {|
# Bevy examples/3d/irradiance_volumes.rs semantic copy
# (MIT/Apache bevy), default state: coloured quadrant floor
# (IrradianceVolumeExample.glb, ~20 units per quadrant: bevy
# x<0,z>0 red, x<0,z<0 blue-violet, x>0,z<0 teal, x>0,z>0
# green), silver sphere r=2 centre bevy (0,2,0), PointLight
# bevy (4.0762,5.9039,1.0055) intensity 250000 shadows on,
# camera bevy (-10.012,4.8605,13.281)->origin fov 45, pisa
# skybox brightness 150, GlobalAmbientLight brightness 0,
# IrradianceVolume intensity 1800 (Example.vxgi.ktx2 voxels).
# Bevy Y-up -> bob Z-up: (x,y,z)->(x,-z,y); geometry baked into
# GLB parts by gen.ml (which also writes this file).
# Equivalence / blocked, not faked:
# - Irradiance volume voxels (ktx2 3D texture, intensity
#   1800, world-from-voxel matrix): no voxel/light-probe
#   surface in the project form. bob path tracing computes
#   the same indirect light live: the sphere and floor pick
#   up quadrant colour bleeding directly, which is what the
#   volume pre-bakes. Space-toggle against flat ambient,
#   voxel-cube visualisation (custom shader), fox model +
#   animation, camera rotation, click-to-move, UI text:
#   static project, default state only, blocked.
# - Pisa skybox photo: flat sky-blue background (ssr
#   precedent 0.45,0.55,0.65:1.1) + camera-side area env
#   stand-in; skybox brightness 150 has no bob unit.
#   Redo 2026-12-30 line3B (72->): old near-black backdrop
#   sphere removed, point calibrated 250000/998=250.5W,
#   four quadrant-coloured area bounce lights stand in
#   for the irradiance-volume indirect term (intensity
#   1800) on the silver (steel) sphere, ground=false.
# - Floor asset is a subdivided plane with slight height
#   variation; rebuilt as four flat quadrant slabs (top z=0),
#   colours exact from the asset materials.
# Regenerate: (cd examples/irradiance_volumes && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/irradiance_volumes/irradiance_volumes.humanoc \
#     --out build/examples/irradiance_volumes --fast --size 854x480 \
#     --frames 150 --fps 30 --render irradiance_volumes.gif
schema=humanoc-project/1
character_id=21
topology=bevy-irradiance-volumes/1
params_hash=irradiance_volumes
rig=none
ground=false
camera=-10.012,-13.281,4.8605:0,0,0:45
light=point:4.0762,-1.0055,5.9039:1,1,1:250.5:0.05
light=area:-14,-10,16:0,0,1:0.95,0.98,1:1500:10,6
light=area:-5,-5,0.3:0,0,2:0.8,0.05,0.05:250:10,10
light=area:-5,5,0.3:0,0,2:0.16,0.05,0.8:250:10,10
light=area:5,5,0.3:0,0,2:0.02,0.8,0.75:250:10,10
light=area:5,-5,0.3:0,0,2:0.15,0.8,0.02:250:10,10
background=0.45,0.55,0.65:1.1
exposure=0.3
part=floor_red:floor_red.glb:matte:0.8,0.02,0.02
part=floor_blue:floor_blue.glb:matte:0.16,0.02,0.8
part=floor_teal:floor_teal.glb:matte:0.02,0.8,0.75
part=floor_green:floor_green.glb:matte:0.15,0.8,0.02
part=main_sphere:main_sphere.glb:steel:0.9,0.9,0.92
|}

let () =
  let oc = open_out "irradiance_volumes.humanoc" in
  output_string oc (String.sub header 1 (String.length header - 1));
  close_out oc;
  (* quadrant slabs 20.2 x 20.2, top at z=0. Bevy quadrant
     (x sign, z sign) -> bob (x sign, y = -z sign):
     red   bevy x<0,z>0 -> bob x<0,y<0
     blue  bevy x<0,z<0 -> bob x<0,y>0
     teal  bevy x>0,z<0 -> bob x>0,y>0
     green bevy x>0,z>0 -> bob x>0,y<0 *)
  let q = 10.1 in
  Hb_geometry.box_scene "floor_red.glb" (-.q, -.q, -0.1) (20.2, 20.2, 0.2) 0.;
  Hb_geometry.box_scene "floor_blue.glb" (-.q, q, -0.1) (20.2, 20.2, 0.2) 0.;
  Hb_geometry.box_scene "floor_teal.glb" (q, q, -0.1) (20.2, 20.2, 0.2) 0.;
  Hb_geometry.box_scene "floor_green.glb" (q, -.q, -0.1) (20.2, 20.2, 0.2) 0.;
  Hb_geometry.sphere_ico_scene "main_sphere.glb" (0., 0., 2.) 2. 3;
  print_endline "irradiance_volumes: 5 parts"
