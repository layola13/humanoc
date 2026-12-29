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
#use "../../tools/glb.ml";;

let pi = acos (-1.)
let dir = Filename.dirname Sys.argv.(0)

type vec = float * float * float

let sub (a, b, c) (d, e, f) : vec = (a -. d, b -. e, c -. f)

let cross (a, b, c) (d, e, f) : vec =
  ((b *. f) -. (c *. e), (c *. d) -. (a *. f), (a *. e) -. (b *. d))

(* Write a triangulated closed mesh, per-vertex averaged normals;
   flip winding if the signed volume says it points inward. *)
let write_mesh path verts faces =
  let vol =
    List.fold_left
      (fun acc (a, b, c) ->
        let ax, ay, az = verts.(a) and bx, by, bz = verts.(b) in
        let cx, cy, cz = verts.(c) in
        acc
        +. (ax *. ((by *. cz) -. (bz *. cy))
           -. ay *. ((bx *. cz) -. (bz *. cx))
           +. az *. ((bx *. cy) -. (by *. cx)))
           /. 6.)
      0. faces
  in
  let faces =
    if vol < 0. then List.map (fun (a, b, c) -> (a, c, b)) faces else faces
  in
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

let smoothstep a b x =
  let t = max 0. (min 1. ((x -. a) /. (b -. a))) in
  t *. t *. (3. -. (2. *. t))

(* Closed heightfield solid over [0,w]x[0,d] in local (u,v), placed
   by origin + u*U + v*V (U x V = +Z), top z=height, base z=base. *)
let heightfield origin (ux, uy) (vx, vy) w d nx ny base height =
  let ox, oy, oz = origin in
  let top = Array.make ((nx + 1) * (ny + 1)) (0., 0., 0.) in
  let bot = Array.make ((nx + 1) * (ny + 1)) (0., 0., 0.) in
  for j = 0 to ny do
    for i = 0 to nx do
      let u = w *. float_of_int i /. float_of_int nx in
      let v = d *. float_of_int j /. float_of_int ny in
      let x = ox +. (u *. ux) +. (v *. vx) in
      let y = oy +. (u *. uy) +. (v *. vy) in
      let k = (j * (nx + 1)) + i in
      top.(k) <- (x, y, oz +. height u v);
      bot.(k) <- (x, y, oz +. base)
    done
  done;
  let verts = Array.append top bot in
  let n = (nx + 1) * (ny + 1) in
  let t i j = (j * (nx + 1)) + i in
  let faces = ref [] in
  for j = 0 to ny - 1 do
    for i = 0 to nx - 1 do
      let a = t i j and b = t (i + 1) j in
      let c = t (i + 1) (j + 1) and e = t i (j + 1) in
      faces := (a, b, c) :: (a, c, e) :: !faces;
      faces := (a + n, c + n, b + n) :: (a + n, e + n, c + n) :: !faces
    done
  done;
  let side a b = faces := (b, a, a + n) :: (b, a + n, b + n) :: !faces in
  for i = 0 to nx - 1 do
    side (t i 0) (t (i + 1) 0);
    side (t (i + 1) ny) (t i ny)
  done;
  for j = 0 to ny - 1 do
    side (t nx j) (t nx (j + 1));
    side (t 0 (j + 1)) (t 0 j)
  done;
  (verts, List.rev !faces)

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

let sphere cx cy cz r segs rings =
  let verts = ref [] in
  for j = 0 to rings do
    let phi = pi *. float_of_int j /. float_of_int rings in
    for i = 0 to segs - 1 do
      let th = 2. *. pi *. float_of_int i /. float_of_int segs in
      verts :=
        ( cx +. (r *. sin phi *. cos th),
          cy +. (r *. sin phi *. sin th),
          cz +. (r *. cos phi) )
        :: !verts
    done
  done;
  let verts = Array.of_list (List.rev !verts) in
  let idx i j = (j * segs) + (i mod segs) in
  let faces = ref [] in
  for j = 0 to rings - 1 do
    for i = 0 to segs - 1 do
      let a = idx i j and b = idx i (j + 1) in
      let c = idx (i + 1) (j + 1) and e = idx (i + 1) j in
      faces := (a, b, c) :: (a, c, e) :: !faces
    done
  done;
  (verts, List.rev !faces)

(* Sky gradient bands (atmosphere approximation): horizon pale
   warm -> zenith deep blue, 8 stacked boxes at x=32. *)
let sky_stops =
  [| (0.98, 0.85, 0.68); (0.80, 0.82, 0.85); (0.42, 0.62, 0.90);
     (0.15, 0.35, 0.75); (0.08, 0.24, 0.62) |]

let sky_bands =
  List.init 16 (fun k ->
      let t = float_of_int k /. 15. *. 4. in
      let i = min 3 (int_of_float t) in
      let f = t -. float_of_int i in
      let r0, g0, b0 = sky_stops.(i) and r1, g1, b1 = sky_stops.(i + 1) in
      ( r0 +. ((r1 -. r0) *. f),
        g0 +. ((g1 -. g0) *. f),
        b0 +. ((b1 -. b0) *. f) ))

let () =
  let verts, faces =
    heightfield (0.5, -9., 0.) (1., 0.) (0., 1.) 16. 18. 64 72 (-0.4)
      terrain_height
  in
  write_mesh (dir ^ "/terrain.glb") verts faces;
  (* water: bevy Plane3d scale 100 -> humanoc slab, top z=0 *)
  Glb.write_box (dir ^ "/water.glb") (10., 0., -0.05) (44., 60., 0.1) 0.;
  (* sun disk along bevy sun dir (1,0.4,0) -> humanoc (0.928,0,0.371),
     placed low so the disk stays in frame (approx) *)
  let verts, faces = sphere 19.5 0. 7.6 0.5 32 24 in
  write_mesh (dir ^ "/sun_disk.glb") verts faces;
  List.iteri
    (fun k _ ->
      let z0 = -2. +. (2. *. float_of_int k) in
      Glb.write_box
        (Printf.sprintf "%s/sky_band%d.glb" dir k)
        (32., 0., z0 +. 1.) (0.5, 90., 2.02) 0.)
    sky_bands;
  let oc = open_out (dir ^ "/atmosphere.humanoc") in
  output_string oc
    "# Bevy examples/3d/atmosphere.rs semantic copy (MIT/Apache-2.0\n\
     # bevy): Earth pbr atmosphere over terrain + water. Camera bevy\n\
     # (-2.8,0.045,0) looking at origin (fov 45 default), sun\n\
     # DirectionalLight lux::RAW_SUNLIGHT from bevy (1,0.4,0) with\n\
     # SunDisk::EARTH, Exposure ev100 13, AcesFitted, Bloom::NATURAL,\n\
     # AtmosphereEnvironmentMapLight, VolumetricFog + FogVolume\n\
     # 10x1x10, terrain.glb scale 0.5, black roughness-0 water plane\n\
     # scale 100 with animated ripple material. Bevy Y-up mapped to\n\
     # humanoc Z-up: (x,y,z)->(x,-z,y); sun travel direction\n\
     # (-0.928,0,-0.371).\n\
     # Approximations / blocked (project form = preset+colour+lights\n\
     # only; bob has no scattering surface reachable from here):\n\
     # - Atmosphere/ScatteringMedium earth+mars, AtmosphereSettings\n\
     #   lookup/raymarched modes, AtmosphereEnvironmentMapLight IBL:\n\
     #   BLOCKED. Sky gradient bands + neon sun disk + sun/area\n\
     #   lights are a labelled approximation of the scattered sky,\n\
     #   not scattering; no aerial perspective on the terrain.\n\
     # - VolumetricFog/VolumetricLight/FogVolume: BLOCKED, no fog\n\
     #   geometry faked. Bloom, TAA, SSR, deferred renderer,\n\
     #   Msaa::Off, Hdr/AcesFitted, Exposure ev100: BLOCKED;\n\
     #   brightness calibrated via light intensities instead.\n\
     # - terrain.glb asset: BLOCKED (no asset copy); procedural\n\
     #   heightfield solid stands in at the same shore position.\n\
     # - Water ExtendedMaterial shader + water_normals.png ripples:\n\
     #   BLOCKED; chrome-tinted dark plane = black roughness-0 base.\n\
     # - Sun rotation PI/10 rad/s, keys 1/2/3/4/Enter/arrows,\n\
     #   FreeCamera: static t=0 scene, input BLOCKED/excluded.\n\
     # - GlobalAmbientLight::NONE / ClearColor BLACK: bob world\n\
     #   lighting is not project-controllable, area fill is the\n\
     #   labelled IBL stand-in above.\n\
     # Regenerate: (cd examples/atmosphere && ocaml gen.ml)\n\
     # Run (480p, 5 s video):\n\
     #   ocaml tools/humanoc.ml render --project examples/atmosphere/atmosphere.humanoc \\\n\
     #     --out build/examples/atmosphere --fast --size 854x480 \\\n\
     #     --frames 150 --fps 30 --render atmosphere.gif\n\
     schema=humanoc-project/1\n\
     character_id=11\n\
     topology=bevy-atmosphere/1\n\
     params_hash=atmosphere\n\
     rig=none\n\
     camera=-2.8,0,0.045:0,0,0:45\n\
     light=sun:-0.928,0,-0.371:1,0.95,0.88:3.6\n\
     light=area:4,0,12:4,0,0:0.65,0.75,1:260:24,18\n\
     part=water:water.glb:chrome:0.10,0.19,0.28\n\
     part=terrain:terrain.glb:matte:0.30,0.37,0.28\n\
     part=sun_disk:sun_disk.glb:neon:1,0.93,0.78\n";
  List.iteri
    (fun k (r, g, b) ->
      Printf.fprintf oc "part=sky_band%d:sky_band%d.glb:matte:%.3f,%.3f,%.3f\n"
        k k r g b)
    sky_bands;
  close_out oc;
  Printf.printf "atmosphere: terrain+water+sun+16 sky bands written\n"
