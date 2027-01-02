(* Bevy examples/asset/alter_mesh.rs (MIT/Apache-2.0 bevy):
   left/right Shape::Cube glTF primitives at x=-3/+3 sharing
   StandardMaterial srgb(0.6,0.8,0.6); left mesh vertices
   scaled x2 in the shown state (orange marker above, a
   generated GLB).
   2026-12-30 asset audit C true-asset redo: the real upstream
   models/cube/cube.gltf (no CREDITS.md line, bevy repo
   MIT/Apache asset, licence registry docs/ASSET_AUDIT.md) is
   fetched pinned+verified (tools/bevy_asset.ml), never
   committed; shared colour baked as pbr baseColorFactor
   (linear) into derived cube_shared.gltf, anchor-checked.
   Node Cube loads via preset=gltf in main.rt; x2 vertex scale
   is transform scale=2 (same visible result).
   BLOCKED: runtime vertex editing / space shape swap /
   AssetEvent / UI text (no bob surface).
   Run: (cd examples/asset_alter_mesh && ocaml gen.ml) *)
#use "../../tools/hb_geometry.ml";;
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

let () =
  Bevy_asset.fetch "assets/models/cube"
    [ ("cube.gltf", 2667, "4a4214c1df8810bd51c428bc18349c31");
      ("cube.bin", 840, "8296fd02e358f87c8ccbb13ab9e068ba") ];
  let grey =
    "\"baseColorFactor\" : [\n                    0.800000011920929,\n                    0.800000011920929,\n                    0.800000011920929,\n                    1\n                ]"
  in
  (* srgb(0.6,0.8,0.6) in linear space *)
  write_file "cube_shared.gltf"
    (replace_unique (read_file "cube.gltf") grey
       "\"baseColorFactor\" : [0.3185, 0.6038, 0.3185, 1.0]");
  Hb_geometry.box_scene "scale_marker.glb" (-3., 0., 2.6)
    (0.45, 0.45, 0.45) 0.;
  print_endline
    "asset_alter_mesh: cube true glTF + shared variant + marker ready"
