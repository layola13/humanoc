(* Generator for examples/visibility_range: Bevy
   examples/3d/visibility_range.rs (MIT/Apache-2.0 bevy).
   Upstream loads the real FlightHelmet glTF (high-poly,
   VisibilityRange end 3..4) and FlightHelmetLowPoly
   (start 3..4, end 8..9) over a 50x50 plane
   srgb(0.1,0.2,0.1); camera (0.7,0.7,1)->(0,0.3,0),
   DirectionalLight FULL_DAYLIGHT, pisa env light 150.
   Default camera distance ~1.28 < 3, so the default frame
   shows ONLY the high-poly helmet; the low-poly model is
   range-hidden and omitted here -- the correct default
   frame, not a missing asset.

   2026-12-30 GLB audit redo: the previous version rendered
   a procedural box/ellipsoid proxy helmet because the
   external glTF asset was never vendored. Now gen.ml
   fetches the real FlightHelmet asset (CC0, Microsoft via
   Khronos; bevy assets/models/FlightHelmet) at a pinned
   bevy commit with size+MD5 verification
   (tools/bevy_asset.ml), and main.rt spawns each glTF node
   via host::spawn_part_gltf so bob load(part=) keeps the
   node's own PBR material and textures (no mat() override,
   which drops the pictures). Fetched files are gitignored,
   never committed.
   PIPELINE BLOCKED, not faked: bob project form has no
   VisibilityRange/HLOD cross-fade, camera-distance
   switching, CPU/GPU culling mode, or prepass toggle, and
   no interactive camera -- zooming out past 3..4
   (low-poly) or 8..9 (culled) cannot happen here; pisa
   env-map IBL is approximated by sun+area+world fill.
   Run: (cd examples/visibility_range && ocaml gen.ml) *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/bevy_asset.ml";;

let () =
  Hb_geometry.box_scene "plane.glb" (0., 0., -0.025) (50., 50., 0.05) 0.;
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
  print_endline "visibility_range: plane.glb + FlightHelmet asset ready"
