(* Bevy examples/camera/pan_orbit_camera_custom_input_plugin.rs
   (MIT/Apache upstream): shared CustomInputPlugin module;
   host scene is the minimal example's PlaneEngine glTF.
   2026-12-30 asset audit C true-asset redo: real
   PlaneEngine/scene.gltf (46 primitives preset=gltf),
   fetched pinned+verified (tools/plane_engine_asset.ml),
   never committed; neon anchor sphere is a generated
   diagram marker. Licence: docs/ASSET_AUDIT.md.
   Run: (cd examples/pan_orbit_camera_custom_input_plugin && ocaml gen.ml) *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/plane_engine_asset.ml";;

let () =
  Plane_engine_asset.fetch ();
  let pi = 4.0 *. atan 1.0 in
  let a = pi /. 2. +. 2. *. pi /. 9. in
  Hb_geometry.sphere_scene "anchor.glb"
    (0.313 *. cos a, -0.055, 0.313 *. sin a) 0.028 18 12;
  print_endline
    "pan_orbit_camera_custom_input_plugin: PlaneEngine true glTF + anchor ready"
