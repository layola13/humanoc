(* Generator for examples/blend_graph:
   Bevy examples/animation/blend_graph.rs (MIT/Apache
   bevy): BlendGraph root <- Idle w1.0 + blend node
   w0.5 <- Walk w1.0, Run w1.0, all repeat, on Fox.glb
   scale 0.07; green Circle(7) srgb(0.3,0.5,0.3),
   Camera3d (-10,5,13)->(0,1,0), PointLight (-4,8,13)
   intensity 1e7, ambient 100; graph also loaded from
   blend_graphs/Fox.blendgraph.ron.
   2026-12-30 true-asset re-audit: the real Fox.glb (Fox
   model PixelMannen CC0-1.0; rigging/animation
   tomkranis CC-BY-4.0; glTF conversion AsoboStudio and
   scurest CC-BY-4.0; credit in docs/GLTF_ASSETS.md) and
   Fox.blendgraph.ron (bevy repo asset, MIT/Apache) are
   fetched pinned+verified (tools/bevy_asset.ml), never
   committed; main.rt spawns node "fox" via preset=gltf
   at upstream scale. The ron is fetched+verified as
   the upstream graph asset; bob has no blend-graph
   surface to execute it (registered blocked, not
   parsed-and-faked). Former procedural proxy fox and
   its baked blended clip are removed.
   BLOCKED: bob load() imports no skin/clip (bind pose;
   Idle/Walk/Run blend, feathers UI weight dragging,
   ron load/save execution blocked).
   Run: (cd examples/blend_graph && ocaml gen.ml) *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/bevy_asset.ml";;

let () =
  Hb_geometry.disc_scene "ground.glb" (0., 0., -0.01) 7. 0.02 64;
  Bevy_asset.fetch "assets/models/animated"
    [ ("Fox.glb", 162852, "bb9a8a062c578f4e7531a979ab7d922d") ];
  Bevy_asset.fetch "assets/blend_graphs"
    [ ("Fox.blendgraph.ron", 986, "39e2ea35408aa6be2ff6fe4636cc444d") ];
  print_endline "blend_graph: ground.glb + Fox.glb + Fox.blendgraph.ron ready"
