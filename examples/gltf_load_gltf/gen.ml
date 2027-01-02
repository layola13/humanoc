(* Generator for examples/gltf_load_gltf: Bevy
   examples/gltf/load_gltf.rs (MIT/Apache-2.0 bevy) loads
   models/FlightHelmet/FlightHelmet.gltf Scene(0) under a
   pisa EnvironmentMapLight (250) and a rotating
   DirectionalLight; camera (0.7,0.7,1.0)->(0,0.3,0).

   2026-12-30 gltf true-asset redo (line 3 A): the real
   FlightHelmet asset (CC0-1.0, Microsoft / Gary Hsu
   conversion, Khronos glTF Sample Assets; licence/credit
   registered in docs/GLTF_ASSETS.md and
   crates/hb_gltf/src/external_asset.rt) is fetched at a
   pinned bevy commit with size+MD5 verification
   (tools/bevy_asset.ml), never committed; main.rt spawns
   each node via preset=gltf so bob load(part=) keeps the
   node's own PBR material and textures. The procedural
   proxy helmet is retired.
   BLOCKED: env-map IBL (area fill), light rotation
   animation (frozen t=0), AssetServer label spawn.
   Run: (cd examples/gltf_load_gltf && ocaml gen.ml) *)
#use "../../tools/bevy_asset.ml";;

let () =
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
      ("FlightHelmet_Materials_LensesMat_OcclusionRoughMetal.png", 183549,
       "93c3f9c72b405c7cec78644757d55450");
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
  print_endline "gltf_load_gltf: FlightHelmet asset ready"
