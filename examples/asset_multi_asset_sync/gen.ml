(* Bevy examples/asset/multi_asset_sync.rs (MIT/Apache-2.0
   bevy): wait for 100 instances cycling 5 glTF models
   (GolfBall, alien, cakeBirthday, FlightHelmet, torus), then
   spawn a 10x10 grid on a green plane.
   2026-12-30 asset audit C true-asset redo: all five models
   are the real upstream assets, fetched pinned+verified
   (tools/bevy_asset.ml), never committed; every primitive
   part loads preset=gltf in main.rt (bob part names probed:
   alien 18 primitives, cake slice..slice_29, helmet 6
   nodes). Licences: alien Kenney Space Kit CC0, cake Kenney
   Food Kit CC0, FlightHelmet CC0 (Microsoft/Gary Hsu),
   GolfBall/torus no CREDITS.md line (bevy repo MIT/Apache
   asset); registry docs/ASSET_AUDIT.md. Torus orange is a
   diagram colour baked baseColorFactor in torus_orange.gltf
   (upstream torus has no material). Grid reduced to one row
   of five at diagram scale; plane/caption generated GLB.
   BLOCKED: async wait_for_asset / loading state / UI text.
   Run: (cd examples/asset_multi_asset_sync && ocaml gen.ml) *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;
#use "../../tools/bevy_asset.ml";;

let read_file f =
  let ic = open_in_bin f in
  let s = really_input_string ic (in_channel_length ic) in
  close_in ic; s
let write_file f s =
  let oc = open_out_bin f in output_string oc s; close_out oc
let replace_unique src anchor repl =
  let la = String.length anchor and ls = String.length src in
  let rec find i acc =
    if i + la > ls then acc
    else if String.sub src i la = anchor then find (i + 1) (i :: acc)
    else find (i + 1) acc in
  match find 0 [] with
  | [ i ] -> String.sub src 0 i ^ repl ^ String.sub src (i + la) (ls - i - la)
  | hits -> failwith (Printf.sprintf "anchor hits=%d: %s" (List.length hits) anchor)

let () =
  Bevy_asset.fetch "assets/models/GolfBall"
    [ ("GolfBall.glb", 961552, "88fd45e8f97bebf70e95ecfde4b723e2") ];
  Bevy_asset.fetch "assets/models/AlienCake"
    [ ("alien.glb", 35852, "e00324449b120d683e26663fabd17055");
      ("cakeBirthday.glb", 99476, "1ff295d82f361e4ecb7e66aaae3e3035") ];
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
  Bevy_asset.fetch "assets/models/torus"
    [ ("torus.gltf", 97080, "dfce5f3835d5e16ef8ffa23dc9f94fad") ];
  (* srgb(0.92,0.48,0.14) in linear space *)
  let torus = read_file "torus.gltf" in
  let torus = replace_unique torus "\"indices\":3" "\"indices\":3,\"material\":0" in
  let torus = replace_unique torus "\"accessors\":["
    ("\"materials\":[{\"name\":\"diagram\",\"pbrMetallicRoughness\":"
     ^ "{\"baseColorFactor\":[0.829, 0.197, 0.016, 1.0]"
     ^ ",\"metallicFactor\":0,\"roughnessFactor\":1}}],\"accessors\":[") in
  write_file "torus_orange.gltf" torus;
  Hb_geometry.box_scene "plane.glb" (0., 0., -0.72) (9.2, 4.4, 0.16) 0.;
  Hb_geometry.box_scene "caption_plate.glb" (0.000, -2.450, -0.950) (8.600, 0.160, 0.600) 0.;
  Stroke_scene.text "white" (-3.800, -2.570, -1.140) (0.3115, 0., 0.) (0., 0., 0.380) 0.035 "MULTI ASSET SYNC OK";
  print_endline "asset_multi_asset_sync: 5 true models + diagram parts ready"
