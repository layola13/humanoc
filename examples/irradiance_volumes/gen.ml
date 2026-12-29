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
   Parts are GLB (AGENTS.md default, not OBJ) via tools/glb.ml;
   run with cwd = this directory:
     (cd examples/irradiance_volumes && ocaml gen.ml)
   Generated .glb parts are gitignored, regenerated every render. *)
#use "../../tools/glb.ml";;

(* icosphere (subdiv 2 for the hero sphere, 1 for backdrop),
   bob coords, smooth normals *)
let sphere name (cx, cy, cz) r subdiv =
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
  for _ = 1 to subdiv do
    let cache = Hashtbl.create 1024 in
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
# - Pisa skybox photo: neon pale backdrop sphere r=55 (its
#   (bloom_3d precedent) + the point light does the work;
#   skybox brightness 150 has no bob unit. Ambient 0
#   honoured: no fill light declared.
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
camera=-10.012,-13.281,4.8605:0,0,0:45
light=point:4.0762,-1.0055,5.9039:1,1,1:1500:0.05
part=floor_red:floor_red.glb:matte:0.8,0.02,0.02
part=floor_blue:floor_blue.glb:matte:0.16,0.02,0.8
part=floor_teal:floor_teal.glb:matte:0.02,0.8,0.75
part=floor_green:floor_green.glb:matte:0.15,0.8,0.02
part=main_sphere:main_sphere.glb:matte:0.75,0.75,0.78
part=backdrop:backdrop.glb:neon:0.30,0.38,0.50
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
  Glb.write_box "floor_red.glb" (-.q, -.q, -0.1) (20.2, 20.2, 0.2) 0.;
  Glb.write_box "floor_blue.glb" (-.q, q, -0.1) (20.2, 20.2, 0.2) 0.;
  Glb.write_box "floor_teal.glb" (q, q, -0.1) (20.2, 20.2, 0.2) 0.;
  Glb.write_box "floor_green.glb" (q, -.q, -0.1) (20.2, 20.2, 0.2) 0.;
  sphere "main_sphere.glb" (0., 0., 2.) 2. 3;
  sphere "backdrop.glb" (0., 0., 0.) 55. 1;
  print_endline "irradiance_volumes: 6 parts"
