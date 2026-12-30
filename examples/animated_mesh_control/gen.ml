(* Generator for examples/animated_mesh_control:
   Bevy examples/animation/animated_mesh_control.rs
   (MIT/Apache bevy): skinned Fox.glb with Run/Walk/
   Survey clips in one blend graph, Run first on repeat,
   keyboard pause/speed/seek/repeat/clip-switch; green
   plane srgb(0.3,0.5,0.3), camera (100,100,150)->
   (0,20,0) cm units, ambient 2000, directional 10000 lux.
   2026-12-30 true-asset re-audit: the real Fox.glb (Fox model PixelMannen CC0-1.0; rigging/animation tomkranis
   CC-BY-4.0; glTF conversion AsoboStudio and scurest
   CC-BY-4.0; credit in docs/GLTF_ASSETS.md)
   is fetched pinned+verified (tools/bevy_asset.ml, same
   pin as gltf_gltf_extension_blend_graph), never
   committed; main.rt spawns node "fox" via preset=gltf.
   The former procedural ellipsoid proxy fox and its
   authored clip are removed, not kept as a stand-in.
   Ground is a generated GLB (hb_geometry).
   BLOCKED: bob load() imports no skin/clip (bind pose
   stands; upstream clips blocked, never claimed
   imported).
   Run: (cd examples/animated_mesh_control && ocaml gen.ml) *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/bevy_asset.ml";;

let () =
  Hb_geometry.box_scene "ground.glb" (0., 0., -0.025) (400., 400., 0.05) 0.;
  Bevy_asset.fetch "assets/models/animated"
    [ ("Fox.glb", 162852, "bb9a8a062c578f4e7531a979ab7d922d") ];
  print_endline "animated_mesh_control: ground.glb + Fox.glb ready"
