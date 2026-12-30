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
   bands + a neon sun disk + sun/area lights calibrated by eye;
   terrain glTF asset is blocked and replaced by a procedural
   heightfield solid; water ripples/shader blocked, glossy dark
   plane stands in. Full blocked list in atmosphere.humanoc.
   Parts are GLB via tools/glb.ml; run with cwd = this directory:
     (cd examples/atmosphere && ocaml gen.ml) *)
#use "../../tools/hb_geometry.ml";;

let dir = Filename.dirname Sys.argv.(0)
let path name = Filename.concat dir name

let smoothstep a b x =
  let t = max 0. (min 1. ((x -. a) /. (b -. a))) in
  t *. t *. (3. -. (2. *. t))

(* Procedural stand-in for terrain.glb: gaussian peaks + ridged
   sine detail, falling to water level at every border. *)
let terrain_height u v =
  let peak cx cy amp sigma =
    let du = u -. cx and dv = v -. cy in
    amp *. exp (-.((du *. du) +. (dv *. dv)) /. (2. *. sigma *. sigma))
  in
  let h =
    peak 7. 9. 2.6 2.2 +. peak 11. 5. 2.1 1.9 +. peak 5. 13. 1.8 1.8
    +. peak 12.5 12. 2.9 2.6 +. peak 3.5 6. 1.1 1.3
    +. 0.55 *. (1. -. abs_float (sin (u *. 1.9 +. (v *. 1.15))))
    +. 0.30 *. (1. -. abs_float (sin (u *. 3.7 -. (v *. 2.6))))
    +. 0.16 *. sin (u *. 7.1) *. cos (v *. 5.3)
  in
  let edge =
    smoothstep 0. 2.5 u *. smoothstep 16. 13.5 u *. smoothstep 0. 2.5 v
    *. smoothstep 18. 15.5 v
  in
  max 0. ((0.62 *. h *. edge) -. 0.05)

let () =
  Hb_geometry.heightfield_scene (path "terrain.glb")
    (0.5, -9., 0.) (1., 0.) (0., 1.) 16. 18. 64 72 (-0.4)
    terrain_height;
  (* water: bevy Plane3d scale 100 -> humanoc slab, top z=0 *)
  Hb_geometry.box_scene (path "water.glb") (10., 0., -0.05)
    (44., 60., 0.1) 0.;
  (* sun disk along bevy sun dir (1,0.4,0) -> humanoc
     (0.928,0,0.371), placed low so the disk stays in frame *)
  Hb_geometry.sphere_scene (path "sun_halo.glb") (20.5, 0., 7.6)
    0.85 32 24;
  Hb_geometry.sphere_scene (path "sun_disk.glb") (19.5, 0., 7.6)
    0.5 32 24;
  for k = 0 to 47 do
    let z0 = -2. +. ((32. /. 48.) *. float_of_int k) in
    Hb_geometry.box_scene
      (path (Printf.sprintf "sky_band%d.glb" k))
      (32., 0., z0 +. (16. /. 48.)) (0.5, 90., 0.68) 0.
  done;
  Printf.printf "atmosphere: terrain+water+sun+48 sky bands written\n"
