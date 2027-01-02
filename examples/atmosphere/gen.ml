(* Generator for examples/atmosphere: Bevy examples/3d/atmosphere.rs
   semantic copy (MIT/Apache-2.0 bevy). Original: Earth atmosphere
   (ScatteringMedium::earth 256x256, Atmosphere::earth, Mars preset
   on key 4, LookupTexture/Raymarched on keys 1/2), camera bevy
   (-2.8,0.045,0) looking at origin, Exposure ev100 13, AcesFitted,
   Bloom::NATURAL, AtmosphereEnvironmentMapLight, VolumetricFog
   (ambient 0) + FogVolume 10x1x10 at y=0.5, sun DirectionalLight
   lux::RAW_SUNLIGHT from bevy (1,0.4,0) with SunDisk::EARTH +
   VolumetricLight, rotating about X at PI/10 rad/s (Enter pauses,
   arrows change exposure), terrain/terrain.glb at (-1,0,-0.5)
   scale 0.5 rotY 90deg, water plane scale 100 black roughness 0
   with animated ExtendedMaterial normal-map ripples, deferred
   renderer, TAA, SSR, Msaa::Off, ClearColor BLACK,
   GlobalAmbientLight::NONE.
   Bevy Y-up (x,y,z) -> humanoc Z-up (x,-z,y): camera (-2.8,0,0.045).
   bob/project form has no atmosphere scattering surface, so the
   sky is approximated (labelled, not faked) by horizontal gradient
   bands + a neon sun disk + sun/area lights calibrated by eye.
   Asset audit B (2026-12-31): terrain.glb TRUE glTF node +
   water_normals.png TRUE normal texture (bump=), pinned fetch
   size+md5, never committed (CREDITS.md no independent
   lines, bevy MIT/Apache); water wesl shader blocked.
   Full blocked list in atmosphere.humanoc.
   Parts are GLB via tools/glb.ml; run with cwd = this directory:
     (cd examples/atmosphere && ocaml gen.ml) *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/bevy_asset.ml";;

let dir = Filename.dirname Sys.argv.(0)
let path name = Filename.concat dir name

let () =
  Bevy_asset.fetch "assets/models/terrain"
    [ ("terrain.glb", 2896908, "ae9024484537ad8d01dd1bd3a1d809a0") ];
  Bevy_asset.fetch "assets/textures"
    [ ("water_normals.png", 480610,
       "1fd2e37e8fc4600080636d10142bc48d") ];
  (* water: bevy Plane3d scale 100 -> humanoc slab, top z=0 *)
  Hb_geometry.box_scene (path "water.glb") (10., 0., -0.05)
    (44., 60., 0.1) 0.;
  (* sun disk along bevy sun dir (1,0.4,0) -> humanoc
     (0.928,0,0.371), placed low so the disk stays in frame *)
  (* detail B: layered sun glow (outer glow / halo / disk)
     so the sun reads as a blooming disk, not a moon *)
  Hb_geometry.sphere_scene (path "sun_glow.glb") (21., 0., 5.6)
    0.55 32 24;
  Hb_geometry.sphere_scene (path "sun_halo.glb") (20., 0., 5.6)
    0.28 32 24;
  Hb_geometry.sphere_scene (path "sun_disk.glb") (19.6, 0., 5.6)
    0.14 32 24;
  for k = 0 to 47 do
    let z0 = -2. +. ((32. /. 48.) *. float_of_int k) in
    Hb_geometry.box_scene
      (path (Printf.sprintf "sky_band%d.glb" k))
      (32., 0., z0 +. (16. /. 48.)) (0.5, 90., 0.68) 0.
  done;
  Printf.printf "atmosphere: true terrain+water normals+sun+48 sky bands\n"
