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
   sun travel direction (-0.15,-0.25,-0.05) normalised.
   The project form has no fog surface (same registration as
   examples/fog), so DistanceFog itself is BLOCKED; the labelled
   approximation bakes the visibility-15 extinction/inscattering
   blend into four procedural mountain ridges at increasing
   distance: colour = mix(mountain, fog, 1-exp(-ln(20)/15 * d)),
   i.e. 5% contrast left at d=15 exactly as from_visibility_
   colors defines it. Mountains.gltf asset is blocked, ridges are
   procedural heightfield solids. Parts are GLB via tools/glb.ml;
   run with cwd = this directory:
     (cd examples/atmospheric_fog && ocaml gen.ml) *)
#use "../../tools/glb.ml";;

let dir = Filename.dirname Sys.argv.(0)

type vec = float * float * float

let sub (a, b, c) (d, e, f) : vec = (a -. d, b -. e, c -. f)

let cross (a, b, c) (d, e, f) : vec =
  ((b *. f) -. (c *. e), (c *. d) -. (a *. f), (a *. e) -. (b *. d))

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

(* Closed heightfield solid, origin + u*U + v*V (U x V = +Z). *)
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

(* View frame: camera (-1,-1,0.1) looking at origin, so view dir
   d=(.707,.707), ridge axis U=(.707,-.707), depth axis V=d. *)
let sq = sqrt 0.5
let cam = (-1., -1.)

(* One ridge strip centred [dist] from the camera: peaks along U,
   falling to the ground at both depth edges and strip ends. *)
let ridge seed max_h w d u v =
  let peak cx amp sigma =
    let du = u -. cx in
    amp *. exp (-.(du *. du) /. (2. *. sigma *. sigma))
  in
  let h =
    peak (0.30 *. w) 0.85 (0.16 *. w)
    +. peak (0.55 *. w) 1.0 (0.20 *. w)
    +. peak (0.78 *. w) 0.72 (0.14 *. w)
    +. 0.18 *. (1. -. abs_float (sin ((u *. 1.4) +. seed)))
    +. 0.08 *. (1. -. abs_float (sin ((u *. 3.9) -. seed)))
  in
  let across = smoothstep 0. (0.38 *. d) v *. smoothstep d (0.62 *. d) v in
  let ends = smoothstep 0. (0.10 *. w) u *. smoothstep w (0.90 *. w) u in
  max 0. ((max_h *. (h ** 1.5) *. across *. ends) -. 0.03)

(* Fog bake: visibility 15 -> transmittance exp(-ln20/15 * dist);
   fog colour = mean of extinction (0.35,0.5,0.66) and
   inscattering (0.8,0.844,1), warmed toward the directional
   light colour (1,0.95,0.85) at alpha 0.5 as in the original. *)
let fog_colour dist =
  let t = 1. -. exp (-.(log 20. /. 15.) *. dist) in
  let fr = 0.62 and fg = 0.70 and fb = 0.86 in
  let mr = 0.16 and mg = 0.24 and mb = 0.20 in
  ( mr +. ((fr -. mr) *. t),
    mg +. ((fg -. mg) *. t),
    mb +. ((fb -. mb) *. t) )

(* (name, dist, width, depth, max height, seed) *)
let ridges =
  [ ("ridge_near", 4., 10., 2., 0.35, 0.7);
    ("ridge_mid", 7., 16., 3., 0.7, 2.9);
    ("ridge_far", 11., 24., 4., 1.15, 5.1);
    ("ridge_horizon", 16., 34., 5.5, 1.7, 8.3) ]

let sky_stops =
  [| (0.62, 0.70, 0.86); (0.55, 0.66, 0.88); (0.42, 0.58, 0.85);
     (0.32, 0.50, 0.80) |]

let () =
  let cx, cy = cam in
  List.iter
    (fun (name, dist, w, d, max_h, seed) ->
      let mx = cx +. (dist *. sq) and my = cy +. (dist *. sq) in
      let ox = mx -. (0.5 *. w *. sq) -. (0.5 *. d *. sq) in
      let oy = my +. (0.5 *. w *. sq) -. (0.5 *. d *. sq) in
      let verts, faces =
        heightfield (ox, oy, 0.) (sq, -.sq) (sq, sq) w d 72 14 (-0.3)
          (ridge seed max_h w d)
      in
      write_mesh (dir ^ "/" ^ name ^ ".glb") verts faces)
    ridges;
  (* ground/valley floor, fog-tinted *)
  Glb.write_box (dir ^ "/ground.glb") (6., 6., -0.06) (46., 46., 0.1) 0.;
  (* sky backdrop bands at dist 22, rotated to face the camera
     (box x-axis along ridge axis U: -45 degrees about Z) *)
  let bx = cx +. (22. *. sq) and by = cy +. (22. *. sq) in
  for k = 0 to 11 do
    let t = float_of_int k /. 11. *. 3. in
    let _ = t in
    let z0 = -1. +. (1.1 *. float_of_int k) in
    Glb.write_box
      (Printf.sprintf "%s/sky_band%d.glb" dir k)
      (bx, by, z0 +. 0.55) (64., 0.5, 1.12) (-45.)
  done;
  let oc = open_out (dir ^ "/atmospheric_fog.humanoc") in
  output_string oc
    "# Bevy examples/3d/atmospheric_fog.rs semantic copy\n\
     # (MIT/Apache-2.0 bevy): atmospheric DistanceFog over mountain\n\
     # terrain. Camera bevy (-1,0.1,1) looking at origin (fov 45\n\
     # default); DistanceFog colour srgba(0.35,0.48,0.66,1),\n\
     # directional_light_colour srgba(1,0.95,0.85,0.5), exponent 30,\n\
     # falloff from_visibility_colors(15, extinction\n\
     # srgb(0.35,0.5,0.66), inscattering srgb(0.8,0.844,1)); sun\n\
     # DirectionalLight srgb(0.98,0.95,0.82) shadows on toward bevy\n\
     # (-0.15,-0.05,0.25); Mountains.gltf terrain; sky cuboid scale\n\
     # 20 unlit 888888. Bevy Y-up mapped to humanoc Z-up:\n\
     # (x,y,z)->(x,-z,y); camera (-1,-1,0.1), sun travel direction\n\
     # (-0.51,-0.85,-0.17).\n\
     # Approximations / blocked:\n\
     # - DistanceFog itself: BLOCKED, the project form / pipe_writer\n\
     #   has no fog surface (same registration as examples/fog).\n\
     #   Labelled approximation: the visibility-15 blend is baked\n\
     #   into ridge colours, mix(mountain, fog, 1-exp(-ln20/15*d))\n\
     #   at d=4/7/11/16, fog colour = extinction/inscattering\n\
     #   mean warmed by the directional-light colour. No per-pixel\n\
     #   fog, no directional exponent-30 lobe, no alpha toggle.\n\
     # - Mountains.gltf asset: BLOCKED; four procedural ridge\n\
     #   heightfield solids stand in. CascadeShadowConfig (0.3/3.0)\n\
     #   and NotShadowCaster: BLOCKED, bob shadows are its own.\n\
     # - Sky cuboid unlit/cull-none: gradient sky bands stand in\n\
     #   (matte, lit; unlit has no project form).\n\
     # - Space/S fog toggles + UI instructions: input/UI excluded.\n\
     # Regenerate: (cd examples/atmospheric_fog && ocaml gen.ml)\n\
     # Run (480p, 5 s video):\n\
     #   ocaml tools/humanoc.ml render --project examples/atmospheric_fog/atmospheric_fog.humanoc \\\n\
     #     --out build/examples/atmospheric_fog --fast --size 854x480 \\\n\
     #     --frames 150 --fps 30 --render atmospheric_fog.gif\n\
     schema=humanoc-project/1\n\
     character_id=12\n\
     topology=bevy-atmospheric-fog/1\n\
     params_hash=atmospheric_fog\n\
     rig=none\n\
     camera=-1,-1,0.1:0,0,0:45\n\
     light=sun:-0.51,-0.85,-0.17:0.98,0.95,0.82:3.2\n\
     light=area:2,2,9:2,2,0:0.62,0.72,0.95:200:18,14\n\
     part=ground:ground.glb:matte:0.30,0.40,0.36\n";
  List.iter
    (fun (name, dist, _, _, _, _) ->
      let r, g, b = fog_colour dist in
      Printf.fprintf oc "part=%s:%s.glb:matte:%.3f,%.3f,%.3f\n" name name r
        g b)
    ridges;
  for k = 0 to 11 do
    let t = float_of_int k /. 11. *. 3. in
    let i = min 2 (int_of_float t) in
    let f = t -. float_of_int i in
    let r0, g0, b0 = sky_stops.(i) and r1, g1, b1 = sky_stops.(i + 1) in
    Printf.fprintf oc
      "part=sky_band%d:sky_band%d.glb:matte:%.3f,%.3f,%.3f\n" k k
      (r0 +. ((r1 -. r0) *. f))
      (g0 +. ((g1 -. g0) *. f))
      (b0 +. ((b1 -. b0) *. f))
  done;
  close_out oc;
  Printf.printf "atmospheric_fog: 4 ridges + ground + 12 sky bands written\n"
