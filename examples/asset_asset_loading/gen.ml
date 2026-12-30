(* Bevy examples/asset/asset_loading.rs (MIT/Apache-2.0 bevy):
   torus/cube/sphere glTF primitives at x=-3/0/+3 sharing
   StandardMaterial srgb(0.8,0.7,0.6).
   2026-12-30 asset audit C true-asset redo: the real upstream
   models (models/torus/torus.gltf, models/cube/cube.gltf,
   models/sphere/sphere.gltf; no CREDITS.md line, bevy repo
   MIT/Apache asset, licence registry docs/ASSET_AUDIT.md) are
   fetched pinned+verified (tools/bevy_asset.ml), never
   committed. Upstream replaces the material, so the shared
   colour is baked as pbr baseColorFactor (linear) into derived
   *_shared.gltf copies, anchor-checked; geometry and buffers
   stay upstream bytes. Nodes load via preset=gltf in main.rt.
   BLOCKED: async loading / LoadedFolder / AssetEvent /
   deduplication (no bob surface).
   Run: (cd examples/asset_asset_loading && ocaml gen.ml) *)
#use "../../tools/bevy_asset.ml";;

let read_file f =
  let ic = open_in_bin f in
  let s = really_input_string ic (in_channel_length ic) in
  close_in ic; s

let write_file f s =
  let oc = open_out_bin f in output_string oc s; close_out oc

(* Replace the unique [anchor]; loud on zero/multiple hits. *)
let replace_unique src anchor repl =
  let la = String.length anchor and ls = String.length src in
  let rec find i acc =
    if i + la > ls then acc
    else if String.sub src i la = anchor then find (i + 1) (i :: acc)
    else find (i + 1) acc
  in
  match find 0 [] with
  | [ i ] ->
      String.sub src 0 i ^ repl
      ^ String.sub src (i + la) (ls - i - la)
  | hits ->
      failwith
        (Printf.sprintf "anchor hits=%d (want 1): %s"
           (List.length hits) anchor)

(* srgb(0.8,0.7,0.6) in linear space *)
let factor = "[0.6038, 0.4479, 0.3185, 1.0]"

let () =
  Bevy_asset.fetch "assets/models/torus"
    [ ("torus.gltf", 97080, "dfce5f3835d5e16ef8ffa23dc9f94fad") ];
  Bevy_asset.fetch "assets/models/cube"
    [ ("cube.gltf", 2667, "4a4214c1df8810bd51c428bc18349c31");
      ("cube.bin", 840, "8296fd02e358f87c8ccbb13ab9e068ba") ];
  Bevy_asset.fetch "assets/models/sphere"
    [ ("sphere.gltf", 2152, "b3c7eed1d5922a742ba02237ff2450fc");
      ("sphere.bin", 92384, "ddbf8cd15cd356eb5c06ba217f49016c") ];
  (* torus.gltf has no material: add one + primitive index *)
  let torus = read_file "torus.gltf" in
  let torus =
    replace_unique torus "\"indices\":3"
      "\"indices\":3,\"material\":0"
  in
  let torus =
    replace_unique torus "\"accessors\":["
      ("\"materials\":[{\"name\":\"shared\",\"pbrMetallicRoughness\":"
       ^ "{\"baseColorFactor\":" ^ factor
       ^ ",\"metallicFactor\":0,\"roughnessFactor\":1}}],"
       ^ "\"accessors\":[")
  in
  write_file "torus_shared.gltf" torus;
  (* cube/sphere carry a grey material: swap its factor *)
  let grey =
    "\"baseColorFactor\" : [\n                    0.800000011920929,\n                    0.800000011920929,\n                    0.800000011920929,\n                    1\n                ]"
  in
  write_file "cube_shared.gltf"
    (replace_unique (read_file "cube.gltf") grey
       ("\"baseColorFactor\" : " ^ factor));
  (* sphere.gltf has no material either: add one *)
  let sphere = read_file "sphere.gltf" in
  let sphere =
    replace_unique sphere "\"indices\" : 3"
      "\"indices\" : 3, \"material\" : 0"
  in
  let sphere =
    replace_unique sphere "\"accessors\" : ["
      ("\"materials\" : [{\"name\":\"shared\",\"pbrMetallicRoughness\":"
       ^ "{\"baseColorFactor\":" ^ factor
       ^ ",\"metallicFactor\":0,\"roughnessFactor\":1}}],"
       ^ "\"accessors\" : [")
  in
  write_file "sphere_shared.gltf" sphere;
  print_endline
    "asset_asset_loading: torus/cube/sphere true glTF + shared variants ready"
