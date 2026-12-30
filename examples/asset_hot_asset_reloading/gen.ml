(* Bevy examples/asset/hot_asset_reloading.rs (MIT/Apache-2.0
   bevy): torus glTF scene hot-reloaded on file change.
   2026-12-30 asset audit C true-asset redo: both tori are the
   real upstream models/torus/torus.gltf (no CREDITS.md line,
   bevy repo MIT/Apache asset, licence docs/ASSET_AUDIT.md),
   fetched pinned+verified (tools/bevy_asset.ml), never
   committed; node Torus.001 preset=gltf. Orange (current) and
   grey+alpha 0.35 (ghost) are diagram colours baked as
   baseColorFactor (+alphaMode BLEND) into derived variants,
   anchor-checked; upstream torus has no material. Source
   slab / caption are generated GLB diagram parts.
   BLOCKED: AssetWatcher / live reload (offline render).
   Run: (cd examples/asset_hot_asset_reloading && ocaml gen.ml) *)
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

let variant out factor extra =
  let torus = read_file "torus.gltf" in
  let torus = replace_unique torus "\"indices\":3" "\"indices\":3,\"material\":0" in
  let torus = replace_unique torus "\"accessors\":["
    ("\"materials\":[{\"name\":\"diagram\"" ^ extra
     ^ ",\"pbrMetallicRoughness\":{\"baseColorFactor\":" ^ factor
     ^ ",\"metallicFactor\":0,\"roughnessFactor\":1}}],\"accessors\":[") in
  write_file out torus

let () =
  Bevy_asset.fetch "assets/models/torus"
    [ ("torus.gltf", 97080, "dfce5f3835d5e16ef8ffa23dc9f94fad") ];
  (* srgb(0.92,0.48,0.14) linear; ghost srgb(0.36,0.38,0.43) a=0.35 *)
  variant "torus_orange.gltf" "[0.829, 0.197, 0.016, 1.0]" "";
  variant "torus_ghost.gltf" "[0.107, 0.122, 0.158, 0.35]"
    ",\"alphaMode\":\"BLEND\"";
  Hb_geometry.box_scene "source_file.glb" (-0.25, 0., -1.55) (2.6, 0.9, 0.18) 0.;
  Hb_geometry.box_scene "caption_plate.glb" (0.000, -1.000, -1.500) (7.000, 0.160, 0.600) 0.;
  Stroke_scene.text "white" (-3.200, -1.120, -1.690) (0.3122, 0., 0.) (0., 0., 0.380) 0.035 "HOT RELOAD TORUS";
  print_endline "asset_hot_asset_reloading: true torus x2 + diagram parts ready"
