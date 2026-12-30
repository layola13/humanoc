(* Generator for examples/gltf_gltf_skinned_mesh:
   Bevy examples/gltf/gltf_skinned_mesh.rs
   (MIT/Apache-2.0 bevy) loads models/SimpleSkin/
   SimpleSkin.gltf Scene(0) (Khronos glTF tutorial
   SimpleSkin: 1x2 strip, two joints) and rotates the
   second joint FRAC_PI_2*sin(t); camera
   (-2,2.5,5)->(0,1,0), ambient 750.

   2026-12-30 gltf true-asset redo (line 3 A): the real
   SimpleSkin.gltf (bevy repo asset MIT OR Apache-2.0;
   the pinned file has no asset.copyright field --
   verified in its bytes, credit bevyengine/bevy assets;
   registered in docs/GLTF_ASSETS.md +
   external_asset.rt) is fetched pinned+verified
   (tools/bevy_asset.ml), never committed. Buffers are
   embedded data URIs, so no sidecars. main.rt loads the
   unnamed mesh node via preset=gltf bound to the
   bend0..bend3 chain (fragmentation fix 2026-12-30,
   see .humanoc header); bob pose()/bind() skins it.
   BLOCKED: exact skin weights/inverse-bind + asset
   animation not imported by bob load() (automatic
   weights grade the bend instead).
   Run: (cd examples/gltf_gltf_skinned_mesh && ocaml gen.ml) *)
#use "../../tools/bevy_asset.ml";;

let () =
  Bevy_asset.fetch "assets/models/SimpleSkin"
    [ ("SimpleSkin.gltf", 2982, "b54c62670274adfe252df1be5d5bda8a") ];
  print_endline "gltf_gltf_skinned_mesh: SimpleSkin.gltf ready"
