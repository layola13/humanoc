(* Generator for examples/animation_masks:
   Bevy examples/animation/animation_masks.rs
   (MIT/Apache bevy): Fox.glb scale 0.07 on green
   Circle(7), Camera3d (-15,10,20)->(0,1,0), point
   light (-4,8,13) intensity 1e7, ambient 100;
   idle/walk/run additive blend with six mask groups,
   radio UI default all Run.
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
   Run: (cd examples/animation_masks && ocaml gen.ml) *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/bevy_asset.ml";;

let () =
  Hb_geometry.disc_scene "ground.glb" (0., 0., -0.01) 7. 0.02 64;
  Bevy_asset.fetch "assets/models/animated"
    [ ("Fox.glb", 162852, "bb9a8a062c578f4e7531a979ab7d922d") ];
  print_endline "animation_masks: ground.glb + Fox.glb ready"
