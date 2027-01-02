(* Generator for examples/atmospheric_fog: Bevy
   examples/3d/atmospheric_fog.rs semantic copy (MIT/Apache-2.0
   bevy). Original: camera bevy (-1,0.1,1) looking at origin with
   DistanceFog color srgba(0.35,0.48,0.66,1), directional_light_
   color srgba(1,0.95,0.85,0.5), directional_light_exponent 30,
   falloff FogFalloff::from_visibility_colors(15, extinction
   srgb(0.35,0.5,0.66), inscattering srgb(0.8,0.844,1)); sun
   DirectionalLight srgb(0.98,0.95,0.82) shadows on, looking from
   origin toward bevy (-0.15,-0.05,0.25), cascade shadow config
   first bound 0.3 / max 3.0 (mesh units are km); terrain
   models/terrain/Mountains.gltf; sky Cuboid(2,1,1) scale 20
   unlit srgba 888888 cull None NotShadowCaster; Space toggles fog
   alpha, S toggles directional-light fog influence, UI text.
   Bevy Y-up (x,y,z) -> humanoc Z-up (x,-z,y): camera (-1,-1,0.1),
   sun travel direction (-0.51,-0.85,-0.17).
   2026-12-30 P1 redo: procedural ridges/sky bands replaced by
   the real Mountains asset fetched at a pinned bevy commit
   with size+MD5 verification (tools/bevy_asset.ml); main.rt
   spawns both glTF nodes (Grid, Grid.001) via
   host::spawn_part_gltf, own green material intact. Fetched
   files are gitignored, never committed. Fog stays WIRED and
   calibrated (docs/FOG_CALIBRATION.md): fog=0.11 is the
   from_visibility_colors(15) luminance extinction, background
   carries the fog colour compensation; per-channel extinction/
   inscattering split and the directional-light lobe remain
   blocked, registered in atmospheric_fog.humanoc. Sky cuboid
   approximated by background colour/strength. Sun power 10 =
   default 10000 lux / 998 calibration.
   Run: (cd examples/atmospheric_fog && ocaml gen.ml) *)
#use "../../tools/bevy_asset.ml";;

let () =
  Bevy_asset.fetch "assets/models/terrain"
    [ ("Mountains.gltf", 3425, "1c01841aa9e0456f789f1d30d779d46d");
      ("Mountains.bin", 286752, "c7a0b30bf664b1be47b49c29f37250df") ];
  print_endline "atmospheric_fog: Mountains asset ready"
