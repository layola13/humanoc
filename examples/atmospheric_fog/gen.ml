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
   Fog is WIRED, not baked: the project key fog=density[:height]
   (project.rt) lowers via pipe_writer to bob fog(amount=density).
   Calibration against from_visibility_colors(15, ...): bevy
   defines visibility as the distance where contrast falls to 5%
   (revised Koschmieder threshold), i.e. transmittance
   exp(-density * 15) = 0.05, so density = ln(20)/15 = 0.1997,
   emitted as fog=0.200. No height ceiling: bevy DistanceFog has
   none, so bob's unbounded height stands. Ridges/ground/sky keep
   their unfogged albedos and bob's volumetric fog (lit by the
   sun/area lights) does the distance blend per pixel; the old
   per-ridge baked mix(mountain, fog, 1-exp(-ln20/15*d)) colours
   are gone. Still BLOCKED (no bob fog() equivalent, registered
   not faked): the fog colour srgba(0.35,0.48,0.66,1) itself
   (world(fog_color=) exists but pipe_writer never emits world()
   for fog, it would replace the default world lighting), the
   per-channel extinction/inscattering split, and the
   directional_light_colour/exponent-30 lobe; bob's single scalar
   density is the visibility-matched compromise. Mountains.gltf
   asset is blocked, ridges are procedural heightfield solids.
   Parts are GLB via tools/glb.ml;
   run with cwd = this directory:
     (cd examples/atmospheric_fog && ocaml gen.ml) *)
#use "../../tools/hb_geometry.ml";;

let dir = Filename.dirname Sys.argv.(0)
let path name = Filename.concat dir name

let smoothstep a b x =
  let t = max 0. (min 1. ((x -. a) /. (b -. a))) in
  t *. t *. (3. -. (2. *. t))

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

(* (name, dist, width, depth, max height, seed) *)
let ridges =
  [ ("ridge_near", 4., 10., 2., 0.35, 0.7);
    ("ridge_mid", 7., 16., 3., 0.7, 2.9);
    ("ridge_far", 11., 24., 4., 1.15, 5.1);
    ("ridge_horizon", 16., 34., 5.5, 1.7, 8.3) ]

let () =
  let cx, cy = cam in
  List.iter
    (fun (name, dist, w, d, max_h, seed) ->
      let mx = cx +. (dist *. sq) and my = cy +. (dist *. sq) in
      let ox = mx -. (0.5 *. w *. sq) -. (0.5 *. d *. sq) in
      let oy = my +. (0.5 *. w *. sq) -. (0.5 *. d *. sq) in
      Hb_geometry.heightfield_scene (path (name ^ ".glb"))
        (ox, oy, 0.) (sq, -.sq) (sq, sq) w d 72 14 (-0.3)
        (ridge seed max_h w d))
    ridges;
  (* ground/valley floor, unfogged albedo (fog= does the rest) *)
  Hb_geometry.box_scene (path "ground.glb") (6., 6., -0.06)
    (46., 46., 0.1) 0.;
  (* sky backdrop bands at dist 22, rotated to face the camera
     (box x-axis along ridge axis U: -45 degrees about Z) *)
  let bx = cx +. (22. *. sq) and by = cy +. (22. *. sq) in
  for k = 0 to 11 do
    let z0 = -1. +. (1.1 *. float_of_int k) in
    Hb_geometry.box_scene
      (path (Printf.sprintf "sky_band%d.glb" k))
      (bx, by, z0 +. 0.55) (64., 0.5, 1.12) (-45.)
  done;
  Printf.printf "atmospheric_fog: 4 ridges + ground + 12 sky bands written\n"
