(* Generator for examples/gltf_gltf_extension_blend_graph:
   Bevy examples/gltf/gltf_extension_blend_graph.rs
   (MIT/Apache-2.0 bevy) plays the Fox.glb "Run" clip via
   a GltfExtensionHandler-built BlendGraph over a green
   plane srgb(0.3,0.5,0.3); camera (100,100,150)->(0,20,0)
   in Fox centimetre units, ambient 2000, directional
   light 10000 lux.

   2026-12-30 gltf true-asset redo (line 3 A): the real
   Fox.glb (model PixelMannen CC0-1.0; rigging/animation
   tomkranis CC-BY-4.0; glTF conversion AsoboStudio and
   scurest CC-BY-4.0; credit in docs/GLTF_ASSETS.md +
   external_asset.rt) is fetched pinned+verified
   (tools/bevy_asset.ml), never committed; main.rt spawns
   node "fox" via preset=gltf scaled 0.01. Ground plane
   is a generated GLB (hb_geometry), effectively infinite
   at this camera like upstream's 500000x500000.
   BLOCKED: bob load() imports no skin/clip (bind pose;
   Run cycle, extension hooks, particles blocked).
   Run: (cd examples/gltf_gltf_extension_blend_graph && ocaml gen.ml) *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/bevy_asset.ml";;

let () =
  Hb_geometry.box_scene "ground.glb" (0., 0., -0.025) (400., 400., 0.05) 0.;
  Bevy_asset.fetch "assets/models/animated"
    [ ("Fox.glb", 162852, "bb9a8a062c578f4e7531a979ab7d922d") ];
  print_endline "gltf_gltf_extension_blend_graph: ground.glb + Fox.glb ready"
