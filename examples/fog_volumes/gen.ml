(* Generator for examples/fog_volumes: Bevy examples/3d/
   fog_volumes.rs semantic copy (MIT/Apache-2.0 bevy).
   Upstream: a FogVolume with the voxelised Stanford bunny
   density texture (volumes/bunny.ktx2) at (0,0.5,0),
   density_factor 1, scattering 1 (scatter as much as
   possible), lit by a directional light at (1,1,-0.3) ->
   (0,0.5,0), illuminance 32000, shadow maps on, plus
   VolumetricLight; camera (-0.75,1,2) -> origin, Hdr,
   VolumetricFog step_count 64, ambient_intensity 0,
   GlobalAmbientLight::NONE; camera rotates 0.01 rad/frame
   around Y looking at (0,0.5,0), bunny brightening/darkening
   with scattering/absorption. Bevy Y-up (x,y,z) -> humanoc
   Z-up (x,-z,y): camera (-0.75,-2,1) -> origin, bunny centre
   z=0.5, sun direction bevy (-1,-0.5,0.3) -> humanoc
   (-1,-0.3,-0.5). The bunny is rebuilt procedurally from
   ellipsoids in a pale translucent-looking material inside
   a real bob fog layer (fog=0.12:1.4, scale height 1.4,
   background=0,0,0; docs/FOG_CALIBRATION.md) approximating
   the volume's scattering; the
   voxel density texture and raymarch parameters stay
   blocked (fog_volumes.humanoc registers them, nothing is
   faked as a density-textured FogVolume).
   Run: (cd examples/fog_volumes && ocaml gen.ml)
   Parts are GLB (AGENTS.md default) via hb_geometry
   (tools/hb_geometry.ml -> hb_cli geometry ellipsoid
   scale+euler tilt); each part
   is a single connected component (verify rejects multi). *)
#use "../../tools/hb_geometry.ml";;

let pi = acos (-1.)

(* Ellipsoid centred (cx,cy,cz), radii (rx,ry,rz), tilted
   [tilt] radians about the scene X axis: hb_geometry
   sphere-uv under --scale/--euler-deg (glue conversion). *)
let ellipsoid cx cy cz rx ry rz tilt segs rings path =
  Hb_geometry.ellipsoid_scene_tilt path (cx, cy, cz)
    (rx, ry, rz) segs rings (tilt *. 180. /. pi)

let () =
  let dir = Filename.dirname Sys.argv.(0) in
  let write name write_fn = write_fn (dir ^ "/" ^ name) in
  (* Stanford-bunny proportions, sitting, facing -y (camera):
     haunched body, chest, head + muzzle, long ears leaning
     back, front paws, round tail. Overall height ~1.05 with
     ears, centre of mass near z=0.5 as upstream. *)
  write "body.glb" (ellipsoid 0. 0.10 0.34 0.30 0.36 0.34 0.35 56 40);
  write "haunch_l.glb" (ellipsoid (-0.24) 0.16 0.20 0.15 0.24 0.20 0.2 40 28);
  write "haunch_r.glb" (ellipsoid 0.24 0.16 0.20 0.15 0.24 0.20 0.2 40 28);
  write "chest.glb" (ellipsoid 0. (-0.16) 0.42 0.22 0.20 0.28 (-0.25) 48 34);
  write "head.glb" (ellipsoid 0. (-0.20) 0.72 0.185 0.19 0.175 0. 56 40);
  write "muzzle.glb" (ellipsoid 0. (-0.35) 0.66 0.11 0.10 0.09 0. 40 28);
  write "ear_l.glb" (ellipsoid (-0.10) (-0.10) 1.02 0.055 0.045 0.24 0.38 36 28);
  write "ear_r.glb" (ellipsoid 0.10 (-0.08) 1.03 0.055 0.045 0.25 0.30 36 28);
  write "paw_l.glb" (ellipsoid (-0.13) (-0.30) 0.10 0.07 0.16 0.09 0. 36 26);
  write "paw_r.glb" (ellipsoid 0.13 (-0.30) 0.10 0.07 0.16 0.09 0. 36 26);
  write "tail.glb" (ellipsoid 0. 0.42 0.22 0.11 0.11 0.11 0. 36 26);
  (* dark backdrop sphere: upstream has no ground/sky, ambient
     NONE, black clear colour; bob's light world would wash
     the fog bunny out (bloom_3d shape) *)
  write "backdrop.glb" (ellipsoid 0. 0. 0.5 14. 14. 14. 0. 48 32);
  let oc = open_out (dir ^ "/fog_volumes.humanoc") in
  output_string oc
    "# Bevy examples/3d/fog_volumes.rs semantic copy\n\
     # (MIT/Apache-2.0 bevy): FogVolume Stanford bunny voxel\n\
     # density texture (volumes/bunny.ktx2) at bevy (0,0.5,0),\n\
     # density_factor 1, scattering 1; directional light bevy\n\
     # (1,1,-0.3)->(0,0.5,0) illuminance 32000, shadow maps +\n\
     # VolumetricLight; camera bevy (-0.75,1,2)->origin, Hdr,\n\
     # VolumetricFog step_count 64 ambient_intensity 0,\n\
     # GlobalAmbientLight::NONE, camera rotating 0.01 rad/frame\n\
     # about Y. Bevy Y-up -> humanoc Z-up (x,-z,y): camera\n\
     # (-0.75,-2,1)->(0,0,0.45), sun dir (-0.83,-0.25,-0.42)\n\
     # (normalised (-1,-0.3,-0.5)), bunny rebuilt procedurally\n\
     # from ellipsoids facing the camera, centre z~0.5.\n\
     # Approximations / blocked (project form = preset+colour,\n\
     # camera at/look/fov, sun/point/area lights, bloom=/fog=):\n\
     # - Fog: WIRED as approximation, calibrated (docs/\n\
     #   FOG_CALIBRATION.md). fog=0.12:1.4: bob height is a scale\n\
     #   height rho(z)=amount*exp(-z/height), not a ceiling, so\n\
     #   old 0.04:1.4 gave effective sigma ~0.023 at the bunny\n\
     #   sightline (z~0.8), ~5% intensity; 0.12 gives ~0.068,\n\
     #   ~14% at the bunny with the backdrop in the fog layer.\n\
     #   background=0,0,0 matches bevy ambient_intensity=0 /\n\
     #   black clear: fog is lit by sun/area only, no ambient\n\
     #   near-white wash (backdrop stays black, as upstream).\n\
     #   It is NOT the upstream\n\
     #   FogVolume: the voxel density texture, density_factor /\n\
     #   scattering / absorption parameters, VolumetricFog\n\
     #   raymarch (step_count 64) and VolumetricLight shafts\n\
     #   remain BLOCKED -- .humanoc / bob fog() has no density-\n\
     #   texture input or per-volume shape, so fog fills the\n\
     #   whole layer instead of just the bunny volume and internal\n\
     #   density variation is not faked. The bunny stays a pale\n\
     #   matte-preset solid inside the fog layer.\n\
     # - bunny.ktx2 voxel asset: texture/volume blocked,\n\
     #   Stanford-bunny proportions approximated procedurally.\n\
     # - Hdr, ambient=NONE / ambient_intensity 0: blocked;\n\
     #   dark backdrop sphere + faint cool fill stand in for\n\
     #   the black clear colour. Shadow maps: bob shadows are\n\
     #   geometric (path tracing), no shadow-map toggle.\n\
     # - camera rotation animation: static project, t=0 frame;\n\
     #   the brighten/darken-as-it-turns behaviour is blocked\n\
     #   (static camera, static fog layer). Sun power is bob\n\
     #   strength calibrated for illuminance 32000 at this scale.\n\
     # Regenerate: (cd examples/fog_volumes && ocaml gen.ml)\n\
     # Run (480p, 5 s video):\n\
     #   ocaml tools/humanoc.ml render --project examples/fog_volumes/fog_volumes.humanoc \\\n\
     #     --out build/examples/fog_volumes --fast --size 854x480 \\\n\
     #     --frames 150 --fps 30 --render fog_volumes.gif\n\
     schema=humanoc-project/1\n\
     character_id=13\n\
     topology=bevy-fog-volumes/1\n\
     params_hash=fog_volumes\n\
     rig=none\n\
     camera=-0.75,-2,1:0,0,0.45:45\n\
     light=sun:-0.83,-0.25,-0.42:1,0.98,0.94:3.2\n\
     light=area:-1.6,-2.2,1.8:0,0,0.5:0.85,0.9,1:42:2,1.4\n\
     fog=0.12:1.4\n\
     background=0,0,0\n\
     part=backdrop:backdrop.glb:matte:0.04,0.045,0.06\n\
     part=body:body.glb:matte:0.92,0.95,1\n\
     part=haunch_l:haunch_l.glb:matte:0.92,0.95,1\n\
     part=haunch_r:haunch_r.glb:matte:0.92,0.95,1\n\
     part=chest:chest.glb:matte:0.94,0.96,1\n\
     part=head:head.glb:matte:0.94,0.96,1\n\
     part=muzzle:muzzle.glb:matte:0.94,0.96,1\n\
     part=ear_l:ear_l.glb:matte:0.92,0.95,1\n\
     part=ear_r:ear_r.glb:matte:0.92,0.95,1\n\
     part=paw_l:paw_l.glb:matte:0.92,0.95,1\n\
     part=paw_r:paw_r.glb:matte:0.92,0.95,1\n\
     part=tail:tail.glb:matte:0.92,0.95,1\n";
  close_out oc;
  Printf.printf "fog_volumes: bunny + fog_volumes.humanoc written\n"
