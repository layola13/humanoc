(* Bevy examples/3d/post_processing.rs -> true glTF assets
   (MIT/Apache upstream). Camera bevy (0.7,0.7,1.0)->(0,0.3,0)
   fov45 Hdr DistanceFog srgb_u8(43,44,47) linear 1..8, pisa
   env 2000, directional 15000 euler ZYX(0,-0.15pi,-0.15pi);
   ChromaticAberration/Vignette/LensDistortion defaults;
   TonemappingTest scene + FlightHelmet bevy (0.5,0,-0.5)
   rot_y(-0.15pi).
   Asset audit B (3d i-p) flip: TonemappingTest.gltf nodes
   Plane/Cube/Sphere (6-primitive colour sphere) and
   FlightHelmet.gltf 6 nodes are TRUE upstream assets
   (pinned fetch size+md5 via tools/bevy_asset.ml, never
   committed; FlightHelmet CC0 Microsoft/Gary Hsu per
   CREDITS, TonemappingTest bevy MIT/Apache), preset=gltf,
   retiring colour-ball chart + helmet dome/visor proxy.
   Blocked: LensDistortion geometric distortion (bob lens=
   vignette/fringe/grain only), separate CA/vignette params,
   pisa ktx2 env (area fill), Hdr/TonyMcMapface, UI excluded.
   Fog fog=0.035 volumetric approx of linear 1..8.
   Run with cwd = this directory; fetched assets gitignored. *)
#use "../../tools/bevy_asset.ml";;

let header = {|
# Bevy examples/3d/post_processing.rs semantic copy
# (MIT/Apache bevy): camera (0.7,0.7,1.0)->(0,0.3,0) fov45
# Hdr DistanceFog srgb_u8(43,44,47) linear 1..8, pisa env
# 2000, directional 15000; CA/Vignette/LensDistortion
# defaults; TonemappingTest + FlightHelmet (0.5,0,-0.5)
# rot_y(-0.15pi). Bevy Y-up -> bob Z-up (x,y,z)->(x,-z,y):
# camera (0.7,-1,0.7)->(0,0,0.3), helmet bob (0.5,0.5,0).
# TRUE assets (audit B flip): TonemappingTest.gltf
# Plane/Cube/Sphere + FlightHelmet.gltf 6 nodes, pinned
# fetch size+md5, never committed, preset=gltf; colour-ball
# chart + helmet proxy retired. FlightHelmet CC0.
# WIRED lens=0.85 -> bob vignette/fringes/grain (CA+vignette
# merged, grain bob-extra). Blocked: LensDistortion
# geometric distortion, separate CA/vignette params, pisa
# ktx2 env (area fill), Hdr, UI excluded. Fog=0.02 approx.
# Regenerate: (cd examples/post_processing && ocaml gen.ml)
schema=humanoc-project/1
character_id=43
topology=bevy-post-processing/1
params_hash=post_processing
rig=none
camera=0.65,-0.95,0.65:0,0,0.28:45
light=sun:0.45,0.45,-1:1,1,1:4
light=area:-1.5,-2,2.5:0,0,0.3:0.95,0.98,1:100:2,1.2
background=0.169,0.173,0.184:1.4
lens=0.85
fog=0.035
ground=false
exposure=0
asset=TonemappingTest.bin
asset=TestPattern.png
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
part=tt_plane:TonemappingTest.gltf@Plane:gltf:1,1,1
part=tt_cube:TonemappingTest.gltf@Cube:gltf:1,1,1
part=tt_sphere:TonemappingTest.gltf@Sphere:gltf:1,1,1
part=hose_low:FlightHelmet.gltf@Hose_low:gltf:1,1,1
transform=hose_low;pos=0.5,0.5,0;rot=0,0,207
part=rubber_wood_low:FlightHelmet.gltf@RubberWood_low:gltf:1,1,1
transform=rubber_wood_low;pos=0.5,0.5,0;rot=0,0,207
part=glass_plastic_low:FlightHelmet.gltf@GlassPlastic_low:gltf:1,1,1
transform=glass_plastic_low;pos=0.5,0.5,0;rot=0,0,207
part=metal_parts_low:FlightHelmet.gltf@MetalParts_low:gltf:1,1,1
transform=metal_parts_low;pos=0.5,0.5,0;rot=0,0,207
part=leather_parts_low:FlightHelmet.gltf@LeatherParts_low:gltf:1,1,1
transform=leather_parts_low;pos=0.5,0.5,0;rot=0,0,207
part=lenses_low:FlightHelmet.gltf@Lenses_low:gltf:1,1,1
transform=lenses_low;pos=0.5,0.5,0;rot=0,0,207
|}

let () =
  Bevy_asset.fetch "assets/models/TonemappingTest"
    [ ("TonemappingTest.gltf", 9676,
       "4f166a2cf41bba63c0820c96959674a9");
      ("TonemappingTest.bin", 130868,
       "a7466a707256b9dc970f09419eb154b2");
      ("TestPattern.png", 361,
       "759fbcf79bc67d1280e18c8565772c3d") ];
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
  let oc = open_out "post_processing.humanoc" in
  output_string oc (String.sub header 1 (String.length header - 1));
  close_out oc;
  print_endline
    "post_processing: TonemappingTest + FlightHelmet true assets ready"
