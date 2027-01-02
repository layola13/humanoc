(* Generator for examples/contact_shadows: Bevy examples/3d/
   contact_shadows.rs semantic copy (MIT/Apache-2.0 bevy).
   Upstream: FlightHelmet glTF on a dark ground circle
   (srgb 0.06), camera (-0.8,0.6,-0.8) -> (0,0.35,0) with
   ContactShadows + TAA + SSAO + Bloom + Hdr + pisa skybox/env
   map + AcesFitted + MotionBlur; three lights (directional /
   point / spot, all shadow_maps + contact_shadows enabled) in a
   container at (-0.8,1.5,1.2) rotating around origin, point
   visible by default (VERY_LARGE_CINEMA_LIGHT * 0.4); feathers
   radio UI toggles contact shadows / shadow maps / rotation /
   light type / ground NotShadowReceiver; drag spins the model.
   Bevy Y-up (x,y,z) -> humanoc Z-up (x,-z,y).
   2026-12-30 P1 redo: the procedural proxy helmet is replaced
   by the real FlightHelmet asset (CC0, Microsoft via Khronos;
   bevy assets/models/FlightHelmet) fetched at a pinned bevy
   commit with size+MD5 verification (tools/bevy_asset.ml,
   same asset list as visibility_range); main.rt spawns each
   glTF node via host::spawn_part_gltf so bob load(part=)
   keeps the node's own PBR material and textures. Fetched
   files are gitignored, never committed. bob path tracing
   casts real contact shadows of its own; the screen-space
   ContactShadows pass itself is blocked, registered in
   contact_shadows.humanoc.
   Run: (cd examples/contact_shadows && ocaml gen.ml) *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/bevy_asset.ml";;

let dir = Filename.dirname Sys.argv.(0)
let path name = Filename.concat dir name

let () =
  (* dark ground circle (upstream Circle, srgb 0.06) *)
  Hb_geometry.lathe_scene (path "ground.glb") (0., 0.)
    [ (0.0, -0.012); (0.62, -0.012); (0.62, 0.0); (0.0, 0.0) ] 72;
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
  print_endline "contact_shadows: ground.glb + FlightHelmet asset ready"
