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
   a real bob fog layer (fog=0.04:1.4 -> fog(amount=0.04,
   height=1.4)) approximating the volume's scattering; the
   voxel density texture and raymarch parameters stay
   blocked (fog_volumes.humanoc registers them, nothing is
   faked as a density-textured FogVolume).
   Run: (cd examples/fog_volumes && ocaml gen.ml)
   Parts are GLB (AGENTS.md default) via tools/glb.ml; each part
   is a single connected component (verify rejects multi). *)
#use "../../tools/glb.ml";;

let pi = acos (-1.)

type vec = float * float * float

let sub (a, b, c) (d, e, f) : vec = (a -. d, b -. e, c -. f)

let cross (a, b, c) (d, e, f) : vec =
  ((b *. f) -. (c *. e), (c *. d) -. (a *. f), (a *. e) -. (b *. d))

let write_mesh path verts faces =
  let nv = Array.length verts in
  let normals = Array.make nv (0., 0., 0.) in
  List.iter
    (fun (a, b, c) ->
      let n = cross (sub verts.(b) verts.(a)) (sub verts.(c) verts.(a)) in
      List.iter
        (fun i ->
          let x, y, z = normals.(i) in
          let nx, ny, nz = n in
          normals.(i) <- (x +. nx, y +. ny, z +. nz))
        [ a; b; c ])
    faces;
  let vertices =
    Array.to_list
      (Array.mapi
         (fun i p ->
           let x, y, z = normals.(i) in
           let l = sqrt ((x *. x) +. (y *. y) +. (z *. z)) in
           let l = if l < 1e-12 then 1. else l in
           (p, (x /. l, y /. l, z /. l)))
         verts)
  in
  Glb.write path vertices faces

let grid rows segs point flip =
  let verts = ref [] in
  for j = 0 to rows - 1 do
    for i = 0 to segs - 1 do
      verts := point j i :: !verts
    done
  done;
  let verts = Array.of_list (List.rev !verts) in
  let idx i j = (j * segs) + (i mod segs) in
  let faces = ref [] in
  for j = 0 to rows - 2 do
    for i = 0 to segs - 1 do
      let a = idx i j and b = idx i (j + 1) in
      let c = idx (i + 1) (j + 1) and d = idx (i + 1) j in
      if flip then faces := (a, c, b) :: (a, d, c) :: !faces
      else faces := (a, b, c) :: (a, c, d) :: !faces
    done
  done;
  (verts, List.rev !faces)

(* Ellipsoid centred (cx,cy,cz), radii (rx,ry,rz), tilted
   [tilt] radians about the X axis through its centre (ears
   leaning back, body pitched). Positive-volume winding. *)
let ellipsoid cx cy cz rx ry rz tilt segs rings =
  let ct = cos tilt and st = sin tilt in
  grid (rings + 1) segs
    (fun j i ->
      let phi = pi *. float_of_int j /. float_of_int rings in
      let th = 2. *. pi *. float_of_int i /. float_of_int (segs - 1) in
      let lx = rx *. sin phi *. sin th in
      let ly = ry *. sin phi *. cos th in
      let lz = rz *. cos phi in
      (cx +. lx, cy +. ((ly *. ct) -. (lz *. st)), cz +. ((ly *. st) +. (lz *. ct))))
    true

let () =
  let dir = Filename.dirname Sys.argv.(0) in
  let write name m =
    let verts, faces = m in
    write_mesh (dir ^ "/" ^ name) verts faces
  in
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
     # - Fog: WIRED as approximation. fog=0.04:1.4 below lowers\n\
     #   to bob fog(amount=0.04, height=1.4) via FogSpec /\n\
     #   pipe_writer (project key fog=density[:height]): a real\n\
     #   volumetric scattering layer, ceiling 1.4 just above the\n\
     #   ear tips (~1.27) so it envelops the bunny; density was\n\
     #   probed 0.02-0.4 and 0.04 keeps the silhouette while the\n\
     #   fog is plainly visible. It is NOT the upstream\n\
     #   FogVolume: the voxel density texture, density_factor /\n\
     #   scattering / absorption parameters, VolumetricFog\n\
     #   raymarch (step_count 64) and VolumetricLight shafts\n\
     #   remain BLOCKED -- .humanoc / bob fog() has no density-\n\
     #   texture input or per-volume shape, so fog fills the\n\
     #   whole layer instead of just the bunny volume (backdrop\n\
     #   lifts to grey haze vs upstream black) and internal\n\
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
     fog=0.04:1.4\n\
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
