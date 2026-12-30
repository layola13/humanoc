(* Generator for examples/gltf_edit_material_on_gltf:
   Bevy examples/gltf/edit_material_on_gltf.rs
   (MIT/Apache-2.0 bevy) spawns three FlightHelmet
   Scene(0) instances at x=-1.25/0/+1.25 and, via a
   WorldInstanceReady observer, replaces the
   LeatherPartsMat base_color with tailwind RED_300
   (#fca5a5, left) / GREEN_300 (#86efac, right); centre
   keeps original materials. Camera (0,1,2.5)->(0,0.25,0).

   2026-12-30 gltf true-asset redo (line 3 A): the real
   FlightHelmet asset (CC0-1.0, Microsoft / Gary Hsu
   conversion, Khronos glTF Sample Assets; licence/credit
   in docs/GLTF_ASSETS.md + external_asset.rt) is fetched
   pinned+verified (tools/bevy_asset.ml), never committed.
   Bevy's edit sets StandardMaterial.base_color, which
   multiplies the base-colour texture; the exact baked
   equivalent is glTF pbrMetallicRoughness
   .baseColorFactor in linear space, so this generator
   writes FlightHelmet_red.gltf / FlightHelmet_green.gltf
   copies with only that factor inserted into
   LeatherPartsMat (anchor-checked, fails loudly if the
   pinned asset shape changes). Geometry, textures and
   all other materials stay upstream bytes; main.rt loads
   every node via preset=gltf (bob load(part=)).
   BLOCKED: observer / GltfMaterialName query / runtime
   material clone -- result baked, not runtime editing.
   Run: (cd examples/gltf_edit_material_on_gltf && ocaml gen.ml) *)
#use "../../tools/bevy_asset.ml";;

let read_file f =
  let ic = open_in_bin f in
  let s = really_input_string ic (in_channel_length ic) in
  close_in ic; s

let write_file f s =
  let oc = open_out_bin f in output_string oc s; close_out oc

(* Insert [insert] before the unique [anchor]; loud on
   zero or multiple anchors (pinned asset changed). *)
let insert_before_unique src anchor insert =
  let la = String.length anchor and ls = String.length src in
  let rec find i acc =
    if i + la > ls then acc
    else if String.sub src i la = anchor then find (i + 1) (i :: acc)
    else find (i + 1) acc
  in
  match find 0 [] with
  | [ i ] ->
      String.sub src 0 i ^ insert
      ^ String.sub src i (ls - i)
  | hits ->
      failwith
        (Printf.sprintf "LeatherPartsMat anchor hits=%d (want 1)"
           (List.length hits))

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
  let src = read_file "FlightHelmet.gltf" in
  (* LeatherPartsMat is the material whose base-colour
     texture is index 11 in the pinned asset. *)
  let anchor =
    "\"baseColorTexture\": {\n                    \"index\": 11"
  in
  let variant file factor =
    write_file file
      (insert_before_unique src anchor
         ("\"baseColorFactor\": " ^ factor ^ ",\n                "))
  in
  (* RED_300 #fca5a5 and GREEN_300 #86efac, sRGB -> linear. *)
  variant "FlightHelmet_red.gltf" "[0.972, 0.376, 0.376, 1.0]";
  variant "FlightHelmet_green.gltf" "[0.238, 0.866, 0.409, 1.0]";
  print_endline
    "gltf_edit_material_on_gltf: FlightHelmet + red/green variants ready"
