(* Bevy examples/window/multiple_windows.rs (MIT/Apache
   upstream): torus glTF viewed by two Camera3d in two windows.
   2026-12-30 asset audit C true-asset redo: torus is the real
   upstream models/torus/torus.gltf (no CREDITS.md line, bevy
   repo MIT/Apache asset, licence docs/ASSET_AUDIT.md),
   fetched pinned+verified, never committed; node Torus.001
   preset=gltf, orange diagram colour baked baseColorFactor
   in torus_orange.gltf (upstream has no material). Window
   panels / floor / caption are generated GLB diagram parts.
   BLOCKED/EXCLUDED: second OS window, winit surface, UI text.
   Run: (cd examples/window_multiple_windows && ocaml gen.ml) *)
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
  Bevy_asset.fetch "assets/models/torus"
    [ ("torus.gltf", 97080, "dfce5f3835d5e16ef8ffa23dc9f94fad") ];
  (* srgb(0.95,0.55,0.15) in linear space *)
  let torus = read_file "torus.gltf" in
  let torus = replace_unique torus "\"indices\":3" "\"indices\":3,\"material\":0" in
  let torus = replace_unique torus "\"accessors\":["
    ("\"materials\":[{\"name\":\"diagram\",\"pbrMetallicRoughness\":"
     ^ "{\"baseColorFactor\":[0.89, 0.263, 0.02, 1.0]"
     ^ ",\"metallicFactor\":0,\"roughnessFactor\":1}}],\"accessors\":[") in
  write_file "torus_orange.gltf" torus;
  Hb_geometry.box_scene "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Hb_geometry.box_scene "first_window_view.glb" (-2.7, 0.5, 1.9) (2.4, 0.16, 2.6) 0.;
  Hb_geometry.box_scene "second_window_view.glb" (2.7, 0.5, 1.9) (2.4, 0.16, 2.6) 0.;
  Hb_geometry.box_scene "caption_plate.glb" (0.000, -1.900, 0.320) (7.900, 0.160, 0.560) 0.;
  Stroke_scene.text "white" (-3.650, -2.020, 0.140) (0.3349, 0., 0.) (0., 0., 0.380) 0.035 "2 WINDOWS 1 TORUS";
  print_endline "window_multiple_windows: true torus + diagram parts ready"
