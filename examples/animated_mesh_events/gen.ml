(* Generator for examples/animated_mesh_events:
   Bevy examples/animation/animated_mesh_events.rs
   (MIT/Apache bevy): Fox.glb run clip (animation 2)
   with Step events on each foot target (0/0.125/0.5/
   0.625 s) spawning 14 white particles per step; green
   plane, camera (100,100,150)->(0,20,0) cm, ambient
   2000, directional 10000 lux.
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
   Run: (cd examples/animated_mesh_events && ocaml gen.ml) *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/bevy_asset.ml";;

let () =
  Hb_geometry.box_scene "ground.glb" (0., 0., -0.025) (400., 400., 0.05) 0.;
  Bevy_asset.fetch "assets/models/animated"
    [ ("Fox.glb", 162852, "bb9a8a062c578f4e7531a979ab7d922d") ];
  print_endline "animated_mesh_events: ground.glb + Fox.glb ready"
