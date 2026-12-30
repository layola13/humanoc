(* Generator for examples/tonemapping: Bevy
   examples/3d/tonemapping.rs semantic copy (MIT/Apache-2.0
   bevy). Upstream compares 9 Tonemapping methods (keys 1-9)
   with per-method ColorGrading across 3 scenes (Q/W/E):
   (1) TonemappingTest + FlightHelmet glTF models,
   DirectionalLight illuminance 15000 with cascade shadows,
   DistanceFog srgb(43,44,47) linear 1..8, pisa
   EnvironmentMapLight intensity 2000, HDR camera at Bevy
   (0.7,0.7,1) looking at (0,0.3,0); (2) a custom-shader
   colour-gradient quad; (3) a drag-and-drop HDR/EXR viewer.
   Redo 2026-12-30 line3 (similarity): the previous
   9-column patch chart scored 74 against the bevy.org
   preview, which is the scene-1 FlightHelmet close-up.
   The chart is retired; scene 1 is now the real
   FlightHelmet asset (CC0, Microsoft via Khronos; bevy
   assets/models/FlightHelmet) fetched at a pinned bevy
   commit with size+MD5 verification (tools/bevy_asset.ml,
   same asset list as contact_shadows), each glTF node
   spawned via host::spawn_part_gltf so bob load(part=)
   keeps the node's own PBR material and textures.
   Fetched files are gitignored, never committed.
   Approximations / blocked: bob/project form has one
   fixed display transform, so the 9 method toggles,
   ColorGrading keys, HDR pipeline, fog falloff, scene 2
   gradient shader, scene 3 viewer and UI text are
   blocked/excluded, not faked; fog colour srgb(43,44,47)
   is the flat background, pisa env map is a frontal area
   fill, directional 15000 lux -> sun 15.03 (15000/998).
   Run with cwd = this directory: (cd examples/tonemapping
   && ocaml gen.ml) *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/bevy_asset.ml";;

let dir = Filename.dirname Sys.argv.(0)
let path name = Filename.concat dir name

let header = {|# Bevy examples/3d/tonemapping.rs semantic copy
# (MIT/Apache-2.0 bevy): 9 Tonemapping methods compared
# over scene 1 (FlightHelmet glTF close-up, the bevy.org
# preview), DirectionalLight 15000, DistanceFog
# srgb(43,44,47), pisa EnvironmentMapLight 2000, HDR
# camera bevy (0.7,0.7,1)->(0,0.3,0). Bevy Y-up -> bob
# Z-up (x,y,z)->(x,-z,y): camera (0.7,-1,0.7)->(0,0,0.3),
# helmet nodes rot_z 180 as contact_shadows.
# Redo 2026-12-30 line3: real FlightHelmet asset (pinned
# fetch, size+md5, never committed) replaces the retired
# 9-column patch chart + proxy helmet (74 vs preview).
# Approximations / blocked: one fixed bob display
# transform, so method toggles (keys 1-9), ColorGrading,
# HDR pipeline, fog falloff, scene 2 gradient shader,
# scene 3 HDR viewer and UI are blocked/excluded; fog
# colour is the flat background (0.169,0.173,0.184:1.3),
# env map -> frontal area fill, sun 15.03 = 15000/998.
# Regenerate: (cd examples/tonemapping && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/tonemapping/tonemapping.humanoc \
#     --out build/examples/tonemapping --fast --size 854x480 \
#     --frames 150 --fps 30 --render tonemapping.gif
schema=humanoc-project/1
character_id=8
topology=bevy-tonemapping/1
params_hash=tonemapping
rig=none
ground=false
camera=0.55,-0.8,0.6:0,0,0.32:45
light=sun:-0.45,0.45,-0.77:1,1,1:15.03
light=area:0.9,-1.4,1.4:0,0,0.3:0.9,0.93,1:60:1.6,1
background=0.169,0.173,0.184:1.3
asset=FlightHelmet.bin
asset=FlightHelmet_Materials_GlassPlasticMat_BaseColor.png
asset=FlightHelmet_Materials_GlassPlasticMat_Normal.png
asset=FlightHelmet_Materials_GlassPlasticMat_OcclusionRoughMetal.png
asset=FlightHelmet_Materials_LeatherPartsMat_BaseColor.png
asset=FlightHelmet_Materials_LeatherPartsMat_Normal.png
asset=FlightHelmet_Materials_LeatherPartsMat_OcclusionRoughMetal.png
asset=FlightHelmet_Materials_LensesMat_BaseColor.png
asset=FlightHelmet_Materials_LensesMat_Normal.png
asset=FlightHelmet_Materials_LensesMat_OcclusionRoughMetal.png
asset=FlightHelmet_Materials_MetalPartsMat_BaseColor.png
asset=FlightHelmet_Materials_MetalPartsMat_Normal.png
asset=FlightHelmet_Materials_MetalPartsMat_OcclusionRoughMetal.png
asset=FlightHelmet_Materials_RubberWoodMat_BaseColor.png
asset=FlightHelmet_Materials_RubberWoodMat_Normal.png
asset=FlightHelmet_Materials_RubberWoodMat_OcclusionRoughMetal.png
part=ground:ground.glb:matte:0.08,0.08,0.09
part=hose_low:FlightHelmet.gltf@Hose_low:gltf:1,1,1
transform=hose_low;rot=0,0,180
part=rubber_wood_low:FlightHelmet.gltf@RubberWood_low:gltf:1,1,1
transform=rubber_wood_low;rot=0,0,180
part=glass_plastic_low:FlightHelmet.gltf@GlassPlastic_low:gltf:1,1,1
transform=glass_plastic_low;rot=0,0,180
part=metal_parts_low:FlightHelmet.gltf@MetalParts_low:gltf:1,1,1
transform=metal_parts_low;rot=0,0,180
part=leather_parts_low:FlightHelmet.gltf@LeatherParts_low:gltf:1,1,1
transform=leather_parts_low;rot=0,0,180
part=lenses_low:FlightHelmet.gltf@Lenses_low:gltf:1,1,1
transform=lenses_low;rot=0,0,180
|}

let () =
  (* dark ground disc under the helmet *)
  Hb_geometry.lathe_scene (path "ground.glb") (0., 0.)
    [ (0.0, -0.012); (0.8, -0.012); (0.8, 0.0); (0.0, 0.0) ] 72;
  Bevy_asset.fetch "assets/models/FlightHelmet"
    [ ("FlightHelmet.gltf", 18511, "4c28b942352dcfcf6c73fdd3d7023f7e");
      ("FlightHelmet.bin", 3227148, "df18920bf2ceeb0ebe12418cee17f805");
      ("FlightHelmet_Materials_GlassPlasticMat_BaseColor.png", 217227,
       "151577847c706bdc6013e2e2ef57ae80");
      ("FlightHelmet_Materials_GlassPlasticMat_Normal.png", 248241,
       "11ab59d7e0498410a5c7f2ca4ffcae05");
      ("FlightHelmet_Materials_GlassPlasticMat_OcclusionRoughMetal.png",
       289819, "ba8e0e0bc13c68fc7ae046b609d31278");
      ("FlightHelmet_Materials_LeatherPartsMat_BaseColor.png", 313659,
       "57608f440f2348720a058d9b0bfbb994");
      ("FlightHelmet_Materials_LeatherPartsMat_Normal.png", 365647,
       "7c8d21a0e4f7fbdd8a60fd0d2564a53d");
      ("FlightHelmet_Materials_LeatherPartsMat_OcclusionRoughMetal.png",
       335246, "9aba89fa197fbc49d0dc4f8eef6dbdf8");
      ("FlightHelmet_Materials_LensesMat_BaseColor.png", 244032,
       "1ecb9b0f5ffd8f622d2232663f082228");
      ("FlightHelmet_Materials_LensesMat_Normal.png", 1322,
       "4a3df689dfbc3581bce07631ac441e67");
      ("FlightHelmet_Materials_LensesMat_OcclusionRoughMetal.png",
       183549, "93c3f9c72b405c7cec78644757d55450");
      ("FlightHelmet_Materials_MetalPartsMat_BaseColor.png", 294185,
       "3f64bc62c864924468853a9171c8a219");
      ("FlightHelmet_Materials_MetalPartsMat_Normal.png", 297070,
       "67cfe304a454c44fcbbbecb859c1241c");
      ("FlightHelmet_Materials_MetalPartsMat_OcclusionRoughMetal.png",
       317273, "81d356505ce1cfb21c842f19fbabf965");
      ("FlightHelmet_Materials_RubberWoodMat_BaseColor.png", 255194,
       "194943aa67d8ebd204fcd9da78fbffe9");
      ("FlightHelmet_Materials_RubberWoodMat_Normal.png", 259025,
       "b4d62794316e542fecad706dbafed690");
      ("FlightHelmet_Materials_RubberWoodMat_OcclusionRoughMetal.png",
       301613, "fede4016ca9a2693d2c9aa7e357070b5") ];
  let oc = open_out (path "tonemapping.humanoc") in
  output_string oc header;
  close_out oc;
  print_endline "tonemapping: ground.glb + FlightHelmet asset ready"
