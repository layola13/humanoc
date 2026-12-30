(* Generator for examples/animated_mesh:
   Bevy examples/animation/animated_mesh.rs
   (MIT/Apache-2.0 bevy) plays glTF animation 2 ("run")
   on repeat on the skinned Fox.glb over a green plane
   srgb(0.3,0.5,0.3) (500000x500000), camera
   (100,100,150)->(0,20,0) in Fox centimetre units,
   GlobalAmbientLight 2000, DirectionalLight default
   10000 lux rotated EulerRot::ZYX (0, 1.0, -PI/4).

   2026-12-30 true-asset redo: the real Fox.glb (model
   PixelMannen CC0-1.0; rigging/animation tomkranis
   CC-BY-4.0; glTF conversion AsoboStudio and scurest
   CC-BY-4.0; credit in docs/GLTF_ASSETS.md) is fetched
   pinned+verified (tools/bevy_asset.ml, same pin as
   gltf_gltf_extension_blend_graph), never committed;
   main.rt spawns node "fox" via preset=gltf scaled
   0.01. The former procedural ellipsoid proxy fox and
   its authored run clip are removed, not kept as a
   stand-in. Ground plane is a generated GLB
   (hb_geometry), effectively infinite at this camera
   like upstream's 500000x500000.
   BLOCKED: bob load() imports no skin/clip (bind pose
   stands; upstream "run" cycle, WorldInstanceReady
   observer, AnimationPlayer search and BlendGraph
   blocked, never claimed imported). animated_ui.rs
   is UI, excluded per AGENTS.md.
   Run: (cd examples/animated_mesh && ocaml gen.ml) *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/bevy_asset.ml";;

let () =
  Hb_geometry.box_scene "ground.glb" (0., 0., -0.025) (400., 400., 0.05) 0.;
  Bevy_asset.fetch "assets/models/animated"
    [ ("Fox.glb", 162852, "bb9a8a062c578f4e7531a979ab7d922d") ];
  print_endline "animated_mesh: ground.glb + Fox.glb ready"
