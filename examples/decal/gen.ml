(* Bevy examples/3d/decal.rs -> GLB parts (MIT/Apache upstream).
   Semantics copied (Bevy coords, y-up; mapped to bob z-up
   (x,y,z)->(x,-z,y) at emission):
   - white floor Rectangle 10x10 at y=0 (thin slab here);
   - 10x10 white Cuboid(0.6) at x,z in -4.5..4.5, y=-0.2,
     each with a random axis-angle rotation (axis components
     in [0,1), angle 0..360 deg);
   - three ForwardDecal volumes, scale 4: blue (-1,0,-1)
     srgb(0.3,0.5,0.8) AlphaMode::Opaque depth_bias 0, green
     (1,0,-1) srgba(0,1,0,0.5) Blend bias 2, red (0,0,1)
     srgba(1,0,0,0.5) Add bias 4, all sampling
     textures/uv_checker_bw.png, depth_fade_factor 1.0;
   - Camera3d (2,9.5,2.5)->origin, PointLight (4,8,4)
     shadows on (both live in decal.humanoc, written below).
   Asset audit B (2026-12-31): uv_checker_bw.png is the
   TRUE upstream texture (pinned fetch size+md5, never
   committed; CREDITS.md no independent line, bevy
   MIT/Apache) sampled uv=true on three 4x4 footprint
   slabs tinted blue/green/red (green/red alpha 0.5),
   stacked in depth_bias order. BLOCKED: forward-decal
   volume projection (cube faces not painted), Depth-
   Prepass, Blend/Add compositing (alpha slab approx;
   red Add black texel darkens instead of adding 0),
   depth_bias/depth_fade. Cube rotations: upstream ChaCha8Rng seed
   19878367467713; OCaml stdlib has no ChaCha, so a
   splitmix64 stream with the same ranges stands in --
   exact rotations differ. FreeCamera input: blocked.
   Default part format is GLB, not OBJ (AGENTS.md), via
   hb_geometry (tools/hb_geometry.ml -> hb_cli geometry
   cuboid under --basis); run with cwd = this directory
   (tools/humanoc.ml does that on every build/render);
   generated .glb parts are gitignored, regenerated each run. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/bevy_asset.ml";;
#use "../../tools/bevy_asset.ml";;
#use "../../tools/bevy_asset.ml";;

type vec3 = float * float * float

let add (a, b, c) (d, e, f) : vec3 = (a +. d, b +. e, c +. f)
let scale s (a, b, c) : vec3 = (s *. a, s *. b, s *. c)
let cross (a, b, c) (d, e, f) : vec3 =
  (b *. f -. c *. e, c *. d -. a *. f, a *. e -. b *. d)
let dot (a, b, c) (d, e, f) = a *. d +. b *. e +. c *. f

let normalize v =
  let l = sqrt (dot v v) in
  if l < 1e-12 then (0., 1., 0.) else scale (1. /. l) v

let identity = ((1., 0., 0.), (0., 1., 0.), (0., 0., 1.))

(* Rodrigues rotation of the identity axes about [axis]. *)
let rotated_axes axis angle =
  let k = normalize axis in
  let rot v =
    add (add (scale (cos angle) v)
           (scale (sin angle) (cross k v)))
      (scale ((1. -. cos angle) *. dot k v) k) in
  (rot (1., 0., 0.), rot (0., 1., 0.), rot (0., 0., 1.))

(* splitmix64 stream, floats in [0,1) -- ChaCha stand-in,
   see header. *)
let rng_state = ref 19878367467713L
let rand01 () =
  let open Int64 in
  rng_state := add !rng_state 0x9E3779B97F4A7C15L;
  let h = ref !rng_state in
  h := mul (logxor !h (shift_right_logical !h 30)) 0xBF58476D1CE4E5B9L;
  h := mul (logxor !h (shift_right_logical !h 27)) 0x94D049BB133111EBL;
  h := logxor !h (shift_right_logical !h 31);
  float_of_int (to_int (logand !h 0xffffffL)) /. 16777216.

let header = {|
# Bevy examples/3d/decal.rs semantic copy (MIT/Apache-2.0
# bevy): white 10x10 floor, 10x10 white cubes 0.6 at
# y=-0.2 with random rotations, three ForwardDecal volumes
# scale 4 sampling uv_checker_bw: blue (-1,0,-1)
# srgb(0.3,0.5,0.8) Opaque depth_bias 0, green (1,0,-1)
# srgba(0,1,0,0.5) Blend bias 2, red (0,0,1)
# srgba(1,0,0,0.5) Add bias 4, depth_fade_factor 1.0;
# Camera3d (2,9.5,2.5)->origin fov 45 + DepthPrepass,
# PointLight (4,8,4) shadows. Bevy Y-up -> bob Z-up:
# (x,y,z)->(x,-z,y); geometry baked into GLB parts by
# gen.ml (which also writes this file).
# Asset audit B (2026-12-31): uv_checker_bw.png TRUE
# texture (pinned fetch size+md5, never committed;
# CREDITS.md no line, bevy MIT/Apache) uv=true on three
# 4x4 tinted footprint slabs (green/red alpha 0.5),
# stacked in depth_bias order. Line4 residual
# 2026-12-31: volume projection equivalent via inflated
# same-rotation checker shells on in-volume cubes.
# BLOCKED: true forward-decal pass, DepthPrepass,
# Blend/Add compositing, depth_bias/fade. Cube
# rotations use splitmix64
# in upstream ranges (ChaCha8 seed 19878367467713 not in
# OCaml stdlib), exact rotations differ. FreeCamera
# input blocked; shadow map -> bob point-light shadows.
# Redo 2026-12-30 line3B: camera-side area ambient
# stand-in (600W) + exposure 0.35 lifts white cubes/floor
# out of grey.
# Regenerate: (cd examples/decal && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/decal/decal.humanoc \
#     --out build/examples/decal --fast --size 854x480 \
#     --frames 150 --fps 30 --render decal.gif
schema=humanoc-project/1
character_id=16
topology=bevy-decal/1
params_hash=decal
rig=none
ground=false
camera=2,-2.5,9.5:0,0,0:45
light=point:4,-4,8:1,1,1:1002:0
light=area:2,-6,12:0,0,0:0.95,0.98,1:600:8,8
background=0.169,0.173,0.184:1.55
exposure=0.35
part=floor:floor.glb:matte:1,1,1
|}

let () =
  Bevy_asset.fetch "assets/textures"
    [ ("uv_checker_bw.png", 84853,
       "23d0adf5c3f9028e7869b9c61b03a68b") ];
  let oc = open_out "decal.humanoc" in
  output_string oc (String.sub header 1 (String.length header - 1));
  Hb_geometry.obox_bevy "floor.glb" (0., -0.01, 0.) identity (5., 0.01, 5.);
  (* 10x10 randomly rotated white cubes *)
  let cubes = ref [] in
  for i = 0 to 9 do
    for j = 0 to 9 do
      let axis = (rand01 (), rand01 (), rand01 ()) in
      let angle = float_of_int (int_of_float (rand01 () *. 360.))
                  *. Float.pi /. 180. in
      let name = Printf.sprintf "cube_%d_%d" i j in
      let axes = rotated_axes axis angle in
      cubes := (i, j, axes) :: !cubes;
      Hb_geometry.obox_bevy (name ^ ".glb")
        (-4.5 +. float i, -0.2, -4.5 +. float j)
        axes (0.3, 0.3, 0.3);
      Printf.fprintf oc "part=%s:%s.glb:matte:1,1,1\n" name name
    done
  done;
  let cubes = List.rev !cubes in
  (* true-texture decal slabs: (tag, centre xz, stack y,
     tint, alpha option) *)
  let decals =
    [ ("blue", -1., -1., 0.008, "0.3,0.5,0.8", None);
      ("green", 1., -1., 0.016, "0,1,0", Some 0.5);
      ("red", 0., 1., 0.024, "1,0,0", Some 0.5) ] in
  List.iter
    (fun (tag, cx, cz, y, tint, alpha) ->
       let name = "decal_" ^ tag in
       Hb_geometry.obox_bevy (name ^ ".glb") (cx, y, cz)
         identity (2., 0.006, 2.);
       Printf.fprintf oc "part=%s:%s.glb:matte:%s\n" name name tint;
       (match alpha with
        | Some a ->
            Printf.fprintf oc "mat=%s;alpha=%g\n" name a
        | None -> ());
       Printf.fprintf oc
         "texture=%s;file=uv_checker_bw.png;tscale=1;uv=true\n" name)
    decals;
  (* Line4 residual: forward-decal volume projection
     equivalent -- cubes whose centre lies in a decal
     volume (4x4 footprint, full height) get a slightly
     inflated same-rotation shell with the true checker
     texture + tint/alpha, stacked in depth_bias order
     (blue 0.312 < green 0.324 < red 0.336). Edge cubes
     are centre-tested (partial projection registered). *)
  let shells =
    [ ("blue", -1., -1., "0.3,0.5,0.8", 0.92, 0.312);
      ("green", 1., -1., "0,1,0", 0.5, 0.324);
      ("red", 0., 1., "1,0,0", 0.5, 0.336) ]
  in
  List.iter
    (fun (tag, cx, cz, tint, alpha, half) ->
       List.iter
         (fun (i, j, axes) ->
            let x = -4.5 +. float i and z = -4.5 +. float j in
            if abs_float (x -. cx) <= 2.
               && abs_float (z -. cz) <= 2. then begin
              let name =
                Printf.sprintf "shell_%s_%d_%d" tag i j
              in
              Hb_geometry.obox_bevy (name ^ ".glb")
                (x, -0.2, z) axes (half, half, half);
              Printf.fprintf oc "part=%s:%s.glb:matte:%s\n"
                name name tint;
              Printf.fprintf oc "mat=%s;alpha=%g\n" name alpha;
              Printf.fprintf oc
                "texture=%s;file=uv_checker_bw.png;tscale=1;uv=true\n"
                name
            end)
         cubes)
    shells;
  close_out oc;
  print_endline
    "decal: floor + 100 cubes + 3 slabs + decal shells written"
