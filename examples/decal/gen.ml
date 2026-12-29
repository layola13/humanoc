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
   BLOCKED / approximation (registered, not faked): bob and
   the .humanoc project form have no forward-decal surface:
   no DepthPrepass, no decal volume projection, no
   base_color_texture/UV sampling, no AlphaMode Blend/Add
   compositing, no depth_bias/depth_fade. Each decal is
   baked as an 8x8 checker of thin floor tiles over its 4x4
   footprint, tile colours pre-composited over a lit-white
   floor base of 0.75 (blue opaque: tint or black texel;
   green blend a=0.5; red add a=0.5 clamped), stacked in
   depth_bias order (blue lowest, red highest). Overlap
   regions show the top tile only, not a true composite,
   and decal paint on the rotated cubes' faces is NOT
   reproduced (floor only) -- upstream projects onto the
   cubes too. Cube rotations: upstream ChaCha8Rng seed
   19878367467713; OCaml stdlib has no ChaCha, so a
   splitmix64 stream with the same ranges stands in --
   exact rotations differ. FreeCamera input: blocked.
   Default part format is GLB, not OBJ (AGENTS.md), via
   tools/glb.ml; run with cwd = this directory
   (tools/humanoc.ml does that on every build/render);
   generated .glb parts are gitignored, regenerated each run. *)
#use "../../tools/glb.ml";;

type vec3 = float * float * float

let add (a, b, c) (d, e, f) : vec3 = (a +. d, b +. e, c +. f)
let scale s (a, b, c) : vec3 = (s *. a, s *. b, s *. c)
let cross (a, b, c) (d, e, f) : vec3 =
  (b *. f -. c *. e, c *. d -. a *. f, a *. e -. b *. d)
let dot (a, b, c) (d, e, f) = a *. d +. b *. e +. c *. f

let normalize v =
  let l = sqrt (dot v v) in
  if l < 1e-12 then (0., 1., 0.) else scale (1. /. l) v

(* Bevy y-up -> scene z-up *)
let map (x, y, z) : vec3 = (x, -.z, y)

(* Oriented box in Bevy coords: centre, right-handed axes
   (u,v,w), half extents. 24 vertices, flat outward normals. *)
let write_obox path centre (u, v, w) (ha, hb, hc) =
  let corner (x, y, z) =
    add centre (add (scale (x *. ha) u)
                  (add (scale (y *. hb) v) (scale (z *. hc) w))) in
  let faces =
    [ (scale (-1.) w,
       [ (-.1., -.1., -.1.); (-.1., 1., -.1.); (1., 1., -.1.);
         (1., -.1., -.1.) ]);
      (w,
       [ (-.1., -.1., 1.); (1., -.1., 1.); (1., 1., 1.);
         (-.1., 1., 1.) ]);
      (scale (-1.) v,
       [ (-.1., -.1., -.1.); (1., -.1., -.1.); (1., -.1., 1.);
         (-.1., -.1., 1.) ]);
      (v,
       [ (-.1., 1., -.1.); (-.1., 1., 1.); (1., 1., 1.);
         (1., 1., -.1.) ]);
      (scale (-1.) u,
       [ (-.1., -.1., -.1.); (-.1., -.1., 1.); (-.1., 1., 1.);
         (-.1., 1., -.1.) ]);
      (u,
       [ (1., -.1., -.1.); (1., 1., -.1.); (1., 1., 1.);
         (1., -.1., 1.) ]) ] in
  let vertices =
    List.concat_map
      (fun (n, quad) ->
         List.map (fun p -> (map (corner p), map n)) quad)
      faces in
  let triangles =
    List.concat_map
      (fun f -> let b = 4 * f in
                [ (b, b + 1, b + 2); (b, b + 2, b + 3) ])
      [ 0; 1; 2; 3; 4; 5 ] in
  Glb.write path vertices triangles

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
# BLOCKED / approximation (registered, not faked): no
# forward-decal surface in bob/project form -- no
# DepthPrepass, no volume projection, no texture/UV
# sampling, no Blend/Add compositing, no depth_bias or
# depth fade. Decals are baked as 8x8 checker floor tiles
# over each 4x4 footprint, colours pre-composited over a
# lit-white 0.75 floor base, stacked in depth_bias order;
# overlaps show the top tile only and decal paint on cube
# faces is not reproduced. Cube rotations use splitmix64
# in upstream ranges (ChaCha8 seed 19878367467713 not in
# OCaml stdlib), exact rotations differ. FreeCamera
# input blocked; shadow map -> bob point-light shadows.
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
light=point:4,-4,8:1,1,1:2000:0
part=floor:floor.glb:matte:1,1,1
|}

let () =
  let oc = open_out "decal.humanoc" in
  output_string oc (String.sub header 1 (String.length header - 1));
  write_obox "floor.glb" (0., -0.01, 0.) identity (5., 0.01, 5.);
  (* 10x10 randomly rotated white cubes *)
  for i = 0 to 9 do
    for j = 0 to 9 do
      let axis = (rand01 (), rand01 (), rand01 ()) in
      let angle = float_of_int (int_of_float (rand01 () *. 360.))
                  *. Float.pi /. 180. in
      let name = Printf.sprintf "cube_%d_%d" i j in
      write_obox (name ^ ".glb")
        (-4.5 +. float i, -0.2, -4.5 +. float j)
        (rotated_axes axis angle) (0.3, 0.3, 0.3);
      Printf.fprintf oc "part=%s:%s.glb:matte:1,1,1\n" name name
    done
  done;
  (* baked checker decals: (tag, centre xz, stack y,
     white-texel colour, black-texel colour) *)
  let decals =
    [ ("blue", -1., -1., 0.008, "0.3,0.5,0.8", "0,0,0");
      ("green", 1., -1., 0.016, "0.375,0.875,0.375",
       "0.375,0.375,0.375");
      ("red", 0., 1., 0.024, "1,0.75,0.75", "0.75,0.75,0.75") ] in
  List.iter
    (fun (tag, cx, cz, y, white_c, black_c) ->
       for i = 0 to 7 do
         for j = 0 to 7 do
           let name = Printf.sprintf "decal_%s_%d_%d" tag i j in
           write_obox (name ^ ".glb")
             (cx -. 1.75 +. 0.5 *. float i, y,
              cz -. 1.75 +. 0.5 *. float j)
             identity (0.25, 0.006, 0.25);
           Printf.fprintf oc "part=%s:%s.glb:matte:%s\n" name name
             (if (i + j) mod 2 = 0 then white_c else black_c)
         done
       done)
    decals;
  close_out oc;
  print_endline "decal: floor + 100 cubes + 192 checker tiles written"
