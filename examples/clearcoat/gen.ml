(* Generator for examples/clearcoat: Bevy examples/3d/clearcoat.rs
   semantic copy (MIT/Apache-2.0 bevy). Four r=0.9 spheres in a
   2x2 grid: blue car paint (clearcoat 1, cc-rough 0.1, metallic
   0.9, rough 0.5, BlueNoise normal map), coated glass bubble
   (clearcoat 1, metallic 0.5, rough 0.1, srgba 0.9,0.9,0.9,0.3
   AlphaMode::Blend), golf ball (GolfBall.glb, KHR_materials_
   clearcoat, clearcoat+main normal maps), scratched gold
   (clearcoat 1, cc-rough 0.3, metallic 0.9, rough 0.1, GOLD,
   ScratchedGold clearcoat normal map). Camera bevy (0,0,10)
   fov 27deg, Hdr + AcesFitted, pisa skybox/env-map, white point
   light intensity 100000 orbiting, spheres rotating 0.8 rad/s.
   Bevy Y-up (x,y,z) -> humanoc Z-up (x,-z,y): grid in XZ plane
   at y=0, camera on -Y. Run:
     (cd examples/clearcoat && ocaml gen.ml)
   Project form carries only material preset+colour, so the
   clearcoat layer itself is expressed by glossy presets (chrome
   tinted blue = metallic car paint under a glossy coat, glass =
   coated bubble, ceramic = golf ball, gold = scratched gold);
   golf dimples are baked into the geometry. Numeric clearcoat /
   clearcoat_perceptual_roughness, normal textures, glTF asset,
   skybox/env-map ktx2, HDR/ACES and the UI light toggle are
   blocked / excluded, registered in clearcoat.humanoc. Parts
   are GLB (AGENTS.md default), written via tools/glb.ml; run
   with cwd = this directory. *)
#use "../../tools/glb.ml";;

let pi = acos (-1.)

type vec = float * float * float

let sub (a, b, c) (d, e, f) : vec = (a -. d, b -. e, c -. f)

let cross (a, b, c) (d, e, f) : vec =
  ((b *. f) -. (c *. e), (c *. d) -. (a *. f), (a *. e) -. (b *. d))

(* Write a triangulated mesh with per-vertex averaged normals. *)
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

(* UV sphere centred (cx,0,cz); [radius_of_dir] lets the golf ball
   bake dimples in. Winding chosen for outward normals. *)
let sphere cx cz radius_of_dir segs rings =
  let verts = ref [] in
  for j = 0 to rings do
    let phi = pi *. float_of_int j /. float_of_int rings in
    for i = 0 to segs - 1 do
      let th = 2. *. pi *. float_of_int i /. float_of_int segs in
      let nx = sin phi *. cos th and ny = sin phi *. sin th in
      let nz = cos phi in
      let r = radius_of_dir (nx, ny, nz) in
      verts := (cx +. (r *. nx), r *. ny, cz +. (r *. nz)) :: !verts
    done
  done;
  let verts = Array.of_list (List.rev !verts) in
  let idx i j = (j * segs) + (i mod segs) in
  let faces = ref [] in
  for j = 0 to rings - 1 do
    for i = 0 to segs - 1 do
      let a = idx i j and b = idx i (j + 1) in
      let c = idx (i + 1) (j + 1) and d = idx (i + 1) j in
      faces := (a, b, c) :: (a, c, d) :: !faces
    done
  done;
  (verts, List.rev !faces)

(* Golf dimples: ~140 fibonacci centres, radius pulled in near
   each centre (smoothstep falloff), like the glTF normal map's
   dimple pattern expressed as geometry. *)
let dimple_centres =
  let n = 140 in
  let golden = pi *. (3. -. sqrt 5.) in
  Array.init n (fun k ->
      let y = 1. -. (2. *. (float_of_int k +. 0.5) /. float_of_int n) in
      let r = sqrt (max 0. (1. -. (y *. y))) in
      let th = golden *. float_of_int k in
      (r *. cos th, r *. sin th, y))

let golf_radius (nx, ny, nz) =
  let best = ref (-2.) in
  Array.iter
    (fun (cx, cy, cz) ->
      let d = (nx *. cx) +. (ny *. cy) +. (nz *. cz) in
      if d > !best then best := d)
    dimple_centres;
  (* angular distance to nearest dimple centre *)
  let ang = acos (max (-1.) (min 1. !best)) in
  let dimple_r = 0.16 in
  if ang >= dimple_r then 0.9
  else
    let t = ang /. dimple_r in
    0.9 -. (0.035 *. (0.5 +. (0.5 *. cos (pi *. t))))

(* Backdrop quad behind the grid (pisa skybox stand-in): a large
   pale panel at y=3 facing the camera (-Y). *)
let backdrop () =
  (* thin closed box (watertight) rather than an open quad *)
  let verts =
    [|
      (-7., 3., -4.); (7., 3., -4.); (7., 3., 4.); (-7., 3., 4.);
      (-7., 3.2, -4.); (7., 3.2, -4.); (7., 3.2, 4.); (-7., 3.2, 4.);
    |]
  in
  ( verts,
    [
      (0, 1, 2); (0, 2, 3); (4, 6, 5); (4, 7, 6); (0, 5, 1); (0, 4, 5);
      (3, 6, 7); (3, 2, 6); (0, 7, 4); (0, 3, 7); (1, 6, 2); (1, 5, 6);
    ] )

let () =
  let dir = Filename.dirname Sys.argv.(0) in
  let plain r _ = r in
  let write name cx cz radius segs rings =
    let verts, faces = sphere cx cz radius segs rings in
    write_mesh (dir ^ "/" ^ name) verts faces
  in
  (* bevy (-1,1,0) car paint, (-1,-1,0) glass bubble,
     (1,1,0) golf ball, (1,-1,0) scratched gold; scale 0.9 *)
  write "car_paint.glb" (-1.) 1. (plain 0.9) 48 32;
  write "glass_bubble.glb" (-1.) (-1.) (plain 0.9) 48 32;
  write "golf_ball.glb" 1. 1. golf_radius 96 64;
  write "scratched_gold.glb" 1. (-1.) (plain 0.9) 48 32;
  let verts, faces = backdrop () in
  write_mesh (dir ^ "/backdrop.glb") verts faces;
  let oc = open_out (dir ^ "/clearcoat.humanoc") in
  output_string oc
    "# Bevy examples/3d/clearcoat.rs semantic copy (MIT/Apache-2.0\n\
     # bevy): 2x2 grid of r=0.9 clearcoat spheres -- blue car paint\n\
     # (clearcoat 1/cc-rough 0.1/metallic 0.9/rough 0.5), coated\n\
     # glass bubble (srgba 0.9,0.9,0.9,0.3 blend), golf ball\n\
     # (GolfBall.glb KHR_materials_clearcoat), scratched gold\n\
     # (clearcoat 1/cc-rough 0.3/metallic 0.9/GOLD); camera bevy\n\
     # (0,0,10) fov 27, white point light orbiting, pisa skybox +\n\
     # env map. Bevy Y-up mapped to humanoc Z-up: (x,y,z)->(x,-z,y).\n\
     # Approximations / blocked (project form = preset+colour only):\n\
     # - numeric clearcoat/clearcoat_perceptual_roughness and the\n\
     #   clearcoat layer: no project form (bob mat clearcoat= is not\n\
     #   reachable); glossy presets stand in (chrome tinted BLUE\n\
     #   0,0,1 = car paint, glass = bubble, ceramic = golf ball,\n\
     #   gold tinted GOLD 1,0.843,0 = scratched gold).\n\
     # - BlueNoise / ScratchedGold normal textures and the golf\n\
     #   ball glTF asset + its normal maps: texture/glTF blocked;\n\
     #   golf dimples baked into geometry instead (gen.ml).\n\
     # - alpha 0.3 AlphaMode::Blend -> glass preset transmission.\n\
     # - pisa skybox/EnvironmentMapLight ktx2 (brightness 5000,\n\
     #   intensity 2000) -> pale backdrop panel + front/top area\n\
     #   panels; Hdr + AcesFitted tonemapping blocked.\n\
     # - point light fixed at t=0 orbit position bevy (0,4,3) ->\n\
     #   (0,-3,4), intensity 100000 calibrated to bob watts;\n\
     #   animate_light / sphere rotation 0.8 rad/s and the UI\n\
     #   point/directional radio toggle: static project, blocked/\n\
     #   UI excluded.\n\
     # Regenerate: (cd examples/clearcoat && ocaml gen.ml)\n\
     # Run (480p, 5 s video):\n\
     #   ocaml tools/humanoc.ml render --project examples/clearcoat/clearcoat.humanoc \\\n\
     #     --out build/examples/clearcoat --fast --size 854x480 \\\n\
     #     --frames 150 --fps 30 --render clearcoat.gif\n\
     schema=humanoc-project/1\n\
     character_id=9\n\
     topology=bevy-clearcoat/1\n\
     params_hash=clearcoat\n\
     rig=none\n\
     camera=0,-10,0:0,0,0:27\n\
     light=point:0,-3,4:1,1,1:350:0\n\
     light=area:0,-8,3:0,0,0:1,0.98,0.94:600:11,7\n\
     light=area:0,1,8:0,0,0:0.92,0.95,1:350:11,6\n\
     part=backdrop:backdrop.glb:matte:0.78,0.82,0.88\n\
     part=car_paint:car_paint.glb:chrome:0.05,0.15,0.95\n\
     part=glass_bubble:glass_bubble.glb:glass:0.9,0.9,0.9\n\
     part=golf_ball:golf_ball.glb:ceramic:0.96,0.96,0.94\n\
     part=scratched_gold:scratched_gold.glb:gold:1,0.843,0\n";
  close_out oc;
  Printf.printf "clearcoat: 4 spheres + backdrop + clearcoat.humanoc written\n"
