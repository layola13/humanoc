(* Generator for examples/gltf_query_gltf_primitives: fetch
   the real upstream asset pinned+verified
   (tools/bevy_asset.ml); fetched file is gitignored, never
   committed. Scene/blocked: .humanoc header.
   Line4 residual 2026-12-31: camera 0.55x + sun 7 in
   .humanoc/main.rt (subject was tiny).
   Run: (cd examples/gltf_query_gltf_primitives && ocaml gen.ml) *)
#use "../../tools/bevy_asset.ml";;

let () =
  Bevy_asset.fetch "assets/models/GltfPrimitives"
    [ ("gltf_primitives.glb", 4316, "fe24bacbde0714cf5fb3b5c409b86850") ];
  print_endline "gltf_query_gltf_primitives: gltf_primitives.glb ready"
