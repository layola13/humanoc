(* Bevy examples/3d/volumetric_fog.rs -> true glTF hall
   (MIT/Apache upstream bevy; attribution retained).
   2026-12-31 asset audit B (3d q-z): the real
   VolumetricFogExample.glb (single Cube mesh node, own
   material + wall normal map) is fetched pinned +
   size/MD5 verified (tools/bevy_asset.ml), never
   committed, and spawned preset=gltf in main.rt,
   replacing the measured procedural hall rebuild
   (thin-slat entrance fix of 2026-12-30). Light/fog
   calibration unchanged (sun 55 / fog 0.08 / spot 150 /
   point 5 / bloom 0.6 / exposure 0.2, docs/
   FOG_CALIBRATION.md); spp8 probe: entrance grid
   visible, shafts connect to the slat gaps, red halo
   present -- the true geometry does not re-block the
   light entrance. Licence: bevy MIT/Apache, no
   separate CREDITS line for this asset.
   Run with cwd = this directory:
     (cd examples/volumetric_fog && ocaml gen.ml) *)
#use "../../tools/bevy_asset.ml";;

let () =
  Bevy_asset.fetch "assets/models/VolumetricFogExample"
    [ ("VolumetricFogExample.glb", 2313272,
       "7adfff5ab092fec822b68c0454c284a4") ];
  print_endline "volumetric_fog: true VolumetricFogExample.glb ready"
