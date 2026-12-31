(* Generator for examples/fog_volumes: Bevy examples/3d/
   fog_volumes.rs semantic copy (MIT/Apache-2.0 bevy).
   Upstream: a FogVolume with the voxelised Stanford bunny
   density texture (volumes/bunny.ktx2) at (0,0.5,0),
   density_factor 1, scattering 1, lit by a directional
   light at (1,1,-0.3) -> (0,0.5,0), illuminance 32000,
   plus VolumetricLight; camera (-0.75,1,2) -> origin, Hdr,
   VolumetricFog step_count 64, ambient_intensity 0,
   GlobalAmbientLight::NONE; camera rotates 0.01 rad/frame.
   REBUILT 2026-12-30 against the bevy.org preview (see
   fog_volumes.humanoc header): procedural ellipsoid bunny
   with subsurface material inside real bob fog, finite
   black backdrop plane behind it capping the global fog
   path so the background stays black (the old r=14 backdrop
   sphere shadowed the sun out and read as a lit gradient).
   Line3 2026-12-31: area 65->82 + exposure 0.35->0.45
   (bunny was grey-solid; density shells/point cloud
   probed and rejected -- darker/mottled at spp2, not
   shipped). Voxel density texture / raymarch stay
   blocked, registered
   in fog_volumes.humanoc, not faked.
   Run: (cd examples/fog_volumes && ocaml gen.ml)
   Parts are GLB (AGENTS.md default) via hb_geometry; each
   part is a single connected component (verify rejects
   multi). *)
#use "../../tools/hb_geometry.ml";;

let pi = acos (-1.)
let dir = Filename.dirname Sys.argv.(0)
let path name = Filename.concat dir name

let ellipsoid cx cy cz rx ry rz tilt segs rings out =
  Hb_geometry.ellipsoid_scene_tilt out (cx, cy, cz)
    (rx, ry, rz) segs rings (tilt *. 180. /. pi)

let () =
  (* Stanford-bunny proportions, sitting, facing -y (camera):
     haunched body, chest, head + muzzle, long ears leaning
     back, front paws, round tail. Overall height ~1.05 with
     ears, centre of mass near z=0.5 as upstream. *)
  ellipsoid 0. 0.10 0.34 0.33 0.36 0.34 0.35 56 40 (path "body.glb");
  ellipsoid (-0.24) 0.16 0.20 0.15 0.24 0.20 0.2 40 28 (path "haunch_l.glb");
  ellipsoid 0.24 0.16 0.20 0.15 0.24 0.20 0.2 40 28 (path "haunch_r.glb");
  ellipsoid 0. (-0.16) 0.42 0.22 0.20 0.28 (-0.25) 48 34 (path "chest.glb");
  ellipsoid 0. (-0.20) 0.72 0.185 0.19 0.175 0. 56 40 (path "head.glb");
  ellipsoid 0. (-0.32) 0.68 0.08 0.07 0.06 0. 40 28 (path "muzzle.glb");
  ellipsoid (-0.10) (-0.10) 0.95 0.07 0.045 0.19 0.38 36 28 (path "ear_l.glb");
  ellipsoid 0.10 (-0.08) 0.96 0.07 0.045 0.20 0.30 36 28 (path "ear_r.glb");
  ellipsoid (-0.13) (-0.28) 0.08 0.07 0.13 0.09 0. 36 26 (path "paw_l.glb");
  ellipsoid 0.13 (-0.28) 0.08 0.07 0.13 0.09 0. 36 26 (path "paw_r.glb");
  ellipsoid 0. 0.42 0.22 0.11 0.11 0.11 0. 36 26 (path "tail.glb");
  (* finite black backdrop plane behind the bunny, rotated to
     face the camera: caps the global bob fog path so the
     background stays black like the original clear colour *)
  Hb_geometry.box_scene (path "backdrop.glb") (-0.64, 2.6, 0.5)
    (11., 0.3, 8.) (-20.);
  print_endline "fog_volumes: bunny + backdrop written"
