(* Generator for examples/deferred_rendering: Bevy
   examples/3d/deferred_rendering.rs semantic copy
   (MIT/Apache-2.0 bevy). Upstream compares Forward /
   Forward+Prepass / Deferred (DefaultOpaqueRendererMethod
   ::deferred, keys 1/2/3, Depth+MotionVector+Deferred
   prepasses, Msaa::Off, Fxaa). Scene: camera (0.7,0.7,1)
   -> (0,0.3,0), DistanceFog srgb_u8(43,44,47) Linear
   1..8, pisa EnvironmentMapLight intensity 2000,
   DirectionalLight 15000 lux shadows, two FlightHelmet
   glTF scenes (origin and (-4,0,-3)), 50x50 plane + two
   0.1 cubes in forward-method srgb(0.1,0.2,0.1), unlit
   emissive sphere r=0.125 colour srgb(10,4,1) at
   (0.4,0.5,-0.8) with matching PointLight 800, six
   r=0.125 spheres roughness 0.089 (blue/green/red, s=0
   then s=0.2 rows), parallax-textured spinning 0.15 cube
   at (0.4,0.2,-0.8), grey unlit sky cuboid scale 1e6.
   Bevy Y-up (x,y,z) -> humanoc Z-up (x,-z,y).
   PIPELINE BLOCKED, not faked: bob has one renderer, no
   G-buffer / deferred / prepass / FXAA / MSAA switch and
   no opaque-render-method per material, so keys 1/2/3
   mode switching is blocked. Deferred vs forward is
   designed to produce the same opaque image, so the
   baked frame is the shared visual result; no claim of
   deferred execution. Also blocked/approximated:
   - FlightHelmet glTF + pisa env maps are upstream
     assets not copied: helmet = proxy dome/visor/base
     parts, env light = weak area fill.
   - parallax cube colour/normal/depth textures +
     relief mapping + spin: plain ceramic cube, t=0.
   - fog colour/linear falloff -> bob fog density
     (volumetric, no fog colour); light pause/rotate
     (Space), UI text: static project, excluded.
   - emissive HDR (10,4,1) -> neon preset orange.
   Run: (cd examples/deferred_rendering && ocaml gen.ml)
   Parts are GLB via tools/glb.ml (AGENTS.md default). *)
#use "../../tools/glb.ml";;

let pi = acos (-1.)
type vec = float * float * float
let sub (a, b, c) (d, e, f) : vec = (a -. d, b -. e, c -. f)
let cross (a, b, c) (d, e, f) : vec =
  ((b *. f) -. (c *. e), (c *. d) -. (a *. f), (a *. e) -. (b *. d))

type mesh = { mutable verts : vec list; mutable faces : (int * int * int) list }
let new_mesh () = { verts = []; faces = [] }
let add_solid m (verts, faces) =
  let base = List.length m.verts in
  m.verts <- m.verts @ verts;
  m.faces <-
    m.faces @ List.map (fun (a, b, c) -> (a + base, b + base, c + base)) faces

let box (cx, cy, cz) (sx, sy, sz) =
  let x0 = cx -. sx /. 2. and x1 = cx +. sx /. 2. in
  let y0 = cy -. sy /. 2. and y1 = cy +. sy /. 2. in
  let z0 = cz -. sz /. 2. and z1 = cz +. sz /. 2. in
  ( [ (x0, y0, z0); (x1, y0, z0); (x1, y1, z0); (x0, y1, z0);
      (x0, y0, z1); (x1, y0, z1); (x1, y1, z1); (x0, y1, z1) ],
    [ (0, 2, 1); (0, 3, 2); (4, 5, 6); (4, 6, 7); (0, 1, 5); (0, 5, 4);
      (2, 3, 7); (2, 7, 6); (0, 4, 7); (0, 7, 3); (1, 2, 6); (1, 6, 5) ] )

let ellipsoid (cx, cy, cz) (rx, ry, rz) segs rings =
  let verts = ref [] in
  for j = 0 to rings do
    let phi = pi *. float_of_int j /. float_of_int rings in
    for i = 0 to segs - 1 do
      let th = 2. *. pi *. float_of_int i /. float_of_int segs in
      verts :=
        ( cx +. (rx *. sin phi *. cos th),
          cy +. (ry *. sin phi *. sin th),
          cz +. (rz *. cos phi) )
        :: !verts
    done
  done;
  let idx i j = (j * segs) + (i mod segs) in
  let faces = ref [] in
  for j = 0 to rings - 1 do
    for i = 0 to segs - 1 do
      let a = idx i j and b = idx i (j + 1) in
      let c = idx (i + 1) (j + 1) and d = idx (i + 1) j in
      faces := (a, b, c) :: (a, c, d) :: !faces
    done
  done;
  (List.rev !verts, List.rev !faces)

let sphere c r = ellipsoid c (r, r, r) 40 28

let write_mesh path m =
  let verts = Array.of_list m.verts in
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
    m.faces;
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
  Glb.write path vertices m.faces

let header = {|
# Bevy examples/3d/deferred_rendering.rs semantic copy
# (MIT/Apache-2.0 bevy): camera bevy (0.7,0.7,1)->(0,0.3,0)
# fov 45, DistanceFog (43,44,47) Linear 1..8, pisa env
# light 2000, DirectionalLight 15000 shadows, FlightHelmet
# at origin + (-4,0,-3), 50x50 plane + 0.1 cubes forward
# srgb(0.1,0.2,0.1), unlit emissive sphere r=0.125
# srgb(10,4,1) at (0.4,0.5,-0.8) + PointLight 800 same
# colour/pos, six r=0.125 spheres roughness 0.089
# blue/green/red s=0/0.2, parallax 0.15 cube spinning at
# (0.4,0.2,-0.8), grey unlit sky cuboid. Bevy Y-up ->
# humanoc Z-up (x,-z,y); geometry baked by gen.ml.
# PIPELINE BLOCKED: bob is a single renderer -- no
# G-buffer/deferred, Depth/MotionVector/Deferred prepass,
# Fxaa, Msaa::Off, per-material OpaqueRendererMethod, or
# keys 1/2/3 mode switching. Deferred and forward are
# meant to yield the same opaque image, so this is that
# shared visual result, not a claim of deferred execution.
# Approximations: FlightHelmet glTF + pisa env maps not
# copied (proxy dome/visor/base helmets, area fill);
# parallax textures/relief/spin -> plain ceramic cube t=0;
# fog -> bob fog density (no fog colour); HDR emissive ->
# neon; sky cuboid -> grey backdrop sphere; light
# pause/rotate + UI text blocked/excluded (static).
# Regenerate: (cd examples/deferred_rendering && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/deferred_rendering/deferred_rendering.humanoc \
#     --out build/examples/deferred_rendering --fast --size 854x480 \
#     --frames 150 --fps 30 --render deferred_rendering.gif
schema=humanoc-project/1
character_id=16
topology=bevy-deferred-rendering/1
params_hash=deferred_rendering
rig=none
camera=0.7,-1,0.7:0,0,0.3:45
light=sun:-0.7,0.3,-0.65:1,1,1:3
light=point:0.4,0.8,0.5:1,0.4,0.1:2.5:0.125
light=area:0.7,-2.2,1.6:0,0,0.3:0.9,0.95,1:7:3,2
fog=0.05
|}

let () =
  let dir = Filename.dirname Sys.argv.(0) in
  let parts = ref [] in
  let emit name preset colour solid =
    let m = new_mesh () in
    add_solid m solid;
    write_mesh (dir ^ "/" ^ name ^ ".glb") m;
    parts := Printf.sprintf "part=%s:%s.glb:%s:%s\n" name name preset colour
             :: !parts
  in
  emit "plane" "matte" "0.1,0.2,0.1" (box (0., 0., -0.025) (50., 50., 0.05));
  emit "cube_a" "matte" "0.1,0.2,0.1" (box (-0.3, 0.2, 0.5) (0.1, 0.1, 0.1));
  emit "cube_b" "matte" "0.1,0.2,0.1" (box (0.2, -0.2, 0.5) (0.1, 0.1, 0.1));
  emit "emissive_sphere" "neon" "1,0.4,0.1" (sphere (0.4, 0.8, 0.5) 0.125);
  (* six spheres: bevy (j*.25+off-0.4, 0.125, -j*.25+off+0.4),
     off=-0.15 (i<3, s=0) / +0.15 (i>=3, s=0.2) *)
  let cols = [| "0,0,1"; "0,1,0"; "1,0,0";
                "0.2,0.2,1"; "0.2,1,0.2"; "1,0.2,0.2" |] in
  for i = 0 to 5 do
    let j = float_of_int (i mod 3) in
    let off = if i < 3 then -0.15 else 0.15 in
    let bx = (j *. 0.25) +. off -. 0.4 in
    let bz = (-.j *. 0.25) +. off +. 0.4 in
    emit (Printf.sprintf "sphere_%d" i) "plastic" cols.(i)
      (sphere (bx, -.bz, 0.125) 0.125)
  done;
  emit "parallax_cube" "ceramic" "0.72,0.62,0.5"
    (box (0.4, 0.8, 0.2) (0.15, 0.15, 0.15));
  (* FlightHelmet proxies at bevy origin and (-4,0,-3) *)
  let helmet tag (hx, hy) =
    emit (tag ^ "_dome") "plastic" "0.85,0.86,0.88"
      (ellipsoid (hx, hy, 0.34) (0.27, 0.29, 0.32) 40 28);
    emit (tag ^ "_visor") "plastic" "0.08,0.1,0.14"
      (box (hx, hy -. 0.24, 0.36) (0.36, 0.14, 0.24));
    emit (tag ^ "_base") "matte" "0.45,0.46,0.48"
      (box (hx, hy, 0.07) (0.42, 0.44, 0.14))
  in
  helmet "helmet_near" (0., 0.);
  helmet "helmet_far" (-4., 3.);
  emit "backdrop" "matte" "0.32,0.33,0.35" (sphere (0., 0., 0.) 20.);
  let oc = open_out (dir ^ "/deferred_rendering.humanoc") in
  output_string oc (String.sub header 1 (String.length header - 1));
  List.iter (output_string oc) (List.rev !parts);
  close_out oc;
  Printf.printf "deferred_rendering: %d parts + .humanoc written\n"
    (List.length !parts)
