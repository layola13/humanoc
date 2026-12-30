(* Bevy examples/camera/projection_zoom.rs (MIT/Apache
   upstream): Plane3d 5x5 srgb(0.3,0.5,0.3), Fox.glb at origin
   scaled 0.025, PointLight Bevy (3,8,5), ortho camera (5,5,5).
   2026-12-30 asset audit C true-asset redo: Fox is the real
   upstream models/animated/Fox.glb (model PixelMannen CC0;
   rigging/animation tomkranis CC-BY-4.0; conversion
   AsoboStudio/scurest CC-BY-4.0; licence docs/ASSET_AUDIT.md),
   fetched pinned+verified, never committed; node fox
   preset=gltf scale 0.025 in main.rt. Plane is a generated
   GLB thin box. BLOCKED: skin/clip import (bind pose),
   ortho/persp switch + zoom input (replay in .humanoc).
   Run: (cd examples/projection_zoom && ocaml gen.ml) *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/bevy_asset.ml";;

let () =
  Hb_geometry.box_scene "plane.glb" (0., 0., -0.01) (5., 5., 0.02) 0.;
  Bevy_asset.fetch "assets/models/animated"
    [ ("Fox.glb", 162852, "bb9a8a062c578f4e7531a979ab7d922d") ];
  print_endline "projection_zoom: plane.glb + Fox.glb ready"
