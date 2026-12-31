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
#use "../../tools/bevy_asset.ml";;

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
# - TRUE asset (audit B flip): IrradianceVolumeExample.glb
#   Plane node (4 quadrant primitives) preset=gltf, pinned
#   fetch size+md5, never committed; quadrant slabs retired.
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
asset=IrradianceVolumeExample.bin
part=floor0:IrradianceVolumeExample_split.gltf@Plane_0:gltf:1,1,1
part=floor1:IrradianceVolumeExample_split.gltf@Plane_1:gltf:1,1,1
part=floor2:IrradianceVolumeExample_split.gltf@Plane_2:gltf:1,1,1
part=floor3:IrradianceVolumeExample_split.gltf@Plane_3:gltf:1,1,1
part=main_sphere:main_sphere.glb:steel:0.9,0.9,0.92
|}

(* bob load(node) takes only a node's first primitive; the
   upstream Plane node has 4 quadrant primitives. Derived
   split container: same buffers/geometry/materials, Plane
   split into Plane_0..3 each with one primitive, BIN chunk
   extracted beside it. Derived files never committed. *)
let split_plane () =
  let ic = open_in_bin "IrradianceVolumeExample.glb" in
  let s = really_input_string ic (in_channel_length ic) in
  close_in ic;
  let u32 i =
    Char.code s.[i] lor (Char.code s.[i + 1] lsl 8)
    lor (Char.code s.[i + 2] lsl 16)
    lor (Char.code s.[i + 3] lsl 24) in
  let json_len = u32 12 in
  let json = String.sub s 20 json_len in
  let bin_off = 20 + json_len + 8 in
  let bin_len = u32 (20 + json_len) in
  let oc = open_out_bin "IrradianceVolumeExample.bin" in
  output_string oc (String.sub s bin_off bin_len);
  close_out oc;
  let find sub from =
    let n = String.length sub in
    let rec go i =
      if i + n > String.length json then
        failwith ("split: not found " ^ sub)
      else if String.sub json i n = sub then i else go (i + 1) in
    go from in
  let replace_range a b repl =
    String.sub json 0 a ^ repl
    ^ String.sub json b (String.length json - b) in
  (* meshes: split the 4 primitives into 4 meshes *)
  let m0 = find "\"meshes\":[{\"name\":\"Plane\",\"primitives\":[" 0 in
  let prims_start = m0 + String.length
      "\"meshes\":[{\"name\":\"Plane\",\"primitives\":[" in
  let prims_end = find "]}]" prims_start in
  let prims = String.sub json prims_start (prims_end - prims_start) in
  let sep = "},{\"attributes\"" in
  let rec split acc from =
    let n = String.length sep in
    let rec go i =
      if i + n > String.length prims then None
      else if String.sub prims i n = sep then Some i
      else go (i + 1) in
    match go from with
    | None -> List.rev (String.sub prims from
                          (String.length prims - from) :: acc)
    | Some i ->
        split (String.sub prims from (i + 1 - from) :: acc) (i + 2) in
  let prim_list = split [] 0 in
  if List.length prim_list <> 4 then
    failwith "split: want 4 primitives";
  let meshes =
    "\"meshes\":["
    ^ String.concat ","
        (List.mapi
           (fun i p ->
              Printf.sprintf
                "{\"name\":\"Plane_%d\",\"primitives\":[%s]}" i
                p)
           prim_list)
    ^ "]" in
  let json = replace_range m0 (prims_end + 3) meshes in
  (* nodes: Plane -> Plane_0..3 (same scale), keep volume node *)
  let find2 sub =
    let n = String.length sub in
    let rec go i =
      if i + n > String.length json then
        failwith ("split: not found " ^ sub)
      else if String.sub json i n = sub then i else go (i + 1) in
    go 0 in
  let n0 = find2 "\"nodes\":[{\"mesh\"" in
  let n1 = find2 "],\"materials\"" in
  let scale = "\"scale\":[-20.200345993041992,-20.200345993041992,-20.200345993041992]" in
  let nodes =
    "\"nodes\":["
    ^ String.concat ","
        (List.init 4 (fun i ->
             Printf.sprintf "{\"mesh\":%d,\"name\":\"Plane_%d\",%s}"
               i i scale))
    ^ ",{\"name\":\"IrradianceVolume\",\"rotation\":[0,1,0,0],"
    ^ "\"scale\":[20.517589569091797,1.4820069074630737,21.625001907348633],"
    ^ "\"translation\":[0,1,0]}]" in
  let json =
    String.sub json 0 n0 ^ nodes
    ^ String.sub json (n1 + 1) (String.length json - n1 - 1) in
  let json =
    let needle = "\"buffers\":[{\"byteLength\":3264}]" in
    let n = String.length needle in
    let rec go i =
      if i + n > String.length json then
        failwith "split: buffers not found"
      else if String.sub json i n = needle then i else go (i + 1) in
    let i = go 0 in
    String.sub json 0 i
    ^ "\"buffers\":[{\"byteLength\":3264,\"uri\":\"IrradianceVolumeExample.bin\"}]"
    ^ String.sub json (i + n) (String.length json - i - n) in
  let json =
    let needle = "\"nodes\":[0,1]" in
    let n = String.length needle in
    let rec go i =
      if i + n > String.length json then failwith "split: scene nodes"
      else if String.sub json i n = needle then i else go (i + 1) in
    let i = go 0 in
    String.sub json 0 i ^ "\"nodes\":[0,1,2,3,4]"
    ^ String.sub json (i + n) (String.length json - i - n) in
  let oc = open_out_bin "IrradianceVolumeExample_split.gltf" in
  output_string oc json;
  close_out oc;
  print_endline "irradiance_volumes: split gltf derived (4 nodes)"

let () =
  Bevy_asset.fetch "assets/models/IrradianceVolumeExample"
    [ ("IrradianceVolumeExample.glb", 7712,
       "495dd283c0b0b0784d855712c298ddf9") ];
  split_plane ();
  let oc = open_out "irradiance_volumes.humanoc" in
  output_string oc (String.sub header 1 (String.length header - 1));
  close_out oc;
  (* quadrant slabs 20.2 x 20.2, top at z=0. Bevy quadrant
     (x sign, z sign) -> bob (x sign, y = -z sign):
     red   bevy x<0,z>0 -> bob x<0,y<0
     blue  bevy x<0,z<0 -> bob x<0,y>0
     teal  bevy x>0,z<0 -> bob x>0,y>0
     green bevy x>0,z>0 -> bob x>0,y<0 *)
  Hb_geometry.sphere_ico_scene "main_sphere.glb" (0., 0., 2.) 2. 3;
  print_endline "irradiance_volumes: true floor + sphere"
