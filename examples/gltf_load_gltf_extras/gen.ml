(* Generator for examples/gltf_load_gltf_extras: fetch the
   real upstream asset pinned+verified (tools/bevy_asset.ml);
   fetched file is gitignored, never committed. Scene and
   blocked register: gltf_load_gltf_extras.humanoc header.
   Run: (cd examples/gltf_load_gltf_extras && ocaml gen.ml) *)
#use "../../tools/bevy_asset.ml";;

let () =
  Bevy_asset.fetch "assets/models/extras"
    [ ("gltf_extras.glb", 2200, "b5cd9c654da3e06a594dbf6ba30dd519") ];
  print_endline "gltf_load_gltf_extras: gltf_extras.glb ready"
