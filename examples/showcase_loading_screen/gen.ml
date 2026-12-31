(* Bevy examples/showcase/loading_screen.rs (MIT/Apache
   upstream): level 1 Fox.glb, level 2 FlightHelmet.gltf,
   loading bar. 2026-12-30 asset audit C true-asset redo:
   Fox (PixelMannen CC0; rigging/animation tomkranis
   CC-BY-4.0; conversion AsoboStudio/scurest CC-BY-4.0) and
   FlightHelmet (CC0, Microsoft/Gary Hsu) are the real
   upstream assets, fetched pinned+verified
   (tools/bevy_asset.ml), never committed; preset=gltf in
   main.rt, licence docs/ASSET_AUDIT.md. Ground disc /
   loading bar / LOADING stroke label are generated GLB
   diagram parts. Both levels side by side (upstream
   switches; registered deviation).
   BLOCKED/excluded: loading UI/text, asset/pipeline
   tracking, level keys, fox skin/clip (bind pose).
   Run: (cd examples/showcase_loading_screen && ocaml gen.ml) *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;
#use "../../tools/bevy_asset.ml";;

let () =
  Bevy_asset.fetch "assets/models/animated"
    [ ("Fox.glb", 162852, "bb9a8a062c578f4e7531a979ab7d922d") ];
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
  Hb_geometry.cylinder_scene "ground.glb" (-1.9, 0., -0.06) 1.7 0.12 24;
  Hb_geometry.box_scene "loading_track.glb" (0., -0.4, -0.75) (5.6, 0.18, 0.34) 0.;
  Hb_geometry.box_scene "loading_fill.glb" (-1.05, -0.52, -0.75) (3.5, 0.1, 0.22) 0.;
  Stroke_scene.text "lbl" (-0.86, -0.7, -1.55) (0.19, 0., 0.) (0., 0., 0.3)
    (0.3 *. 0.16) "LOADING";
  print_endline "showcase_loading_screen: Fox+FlightHelmet true assets + diagram parts ready"
