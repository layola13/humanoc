(* Bevy examples/camera/pan_orbit_camera_minimal.rs (MIT/Apache upstream).
   2026-12-30 asset audit C true-asset redo: the subject is
   the real PlaneEngine/scene.gltf from
   bevyengine/bevy_asset_files (46 primitives Object_2..47,
   preset=gltf in main.rt), fetched pinned+verified
   (tools/plane_engine_asset.ml), never committed. No
   licence file found in that repo (docs/ASSET_AUDIT.md).
   pisa ktx2 environment maps remain blocked.
   Run: (cd examples/pan_orbit_camera_minimal && ocaml gen.ml) *)
#use "../../tools/plane_engine_asset.ml";;

let () =
  Plane_engine_asset.fetch ();
  print_endline "pan_orbit_camera_minimal: PlaneEngine true glTF ready"
