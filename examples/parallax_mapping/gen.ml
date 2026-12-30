(* Bevy examples/3d/parallax_mapping.rs -> GLB parts (MIT/Apache
   upstream). Semantics copied: Cuboid::default (1x1x1) cube at
   origin with parallax material (cube_color/cube_normal/
   cube_depth textures, parallax_depth_scale 0.09, Relief
   max_steps 4, max layers 32, roughness 0.4); Plane3d 10x10
   srgb_u8(0,80,0) roughness 0.45 reflectance 0.18 at bevy
   y=-1; PointLight (shadows) bevy (2,1,-1.1) with white
   r=0.05 ico sphere marking it; camera bevy (1.5,1.5,1.5)
   ->origin fov 45; four 40x40x40 background cubes with the
   same parallax material at bevy (+-45,0,0)/(0,0,+-45).
   Bevy y-up -> bob z-up: (x,y,z)->(x,-z,y): camera scene
   (1.5,-1.5,1.5), light (2,1.1,1), plane z=-1, background
   cubes at (+-45,0,0)/(0,+-45,0). This script also writes
   parallax_mapping.humanoc (bloom_3d precedent).
   Approximations / blocked (also in the .humanoc header):
   - PARALLAX MAPPING ITSELF: no base_color/normal/depth
     texture, tangent, or parallax shader surface in bob
     project form (blocked, not faked). The depth map is
     baked into GEOMETRY instead: each cube face carries a
     4x4 grid of stone tiles raised 0.02..0.09 (the upstream
     depth_scale range) over a dark mortar base cube, so bob
     path-traces real relief, occlusion and parallax. Tile
     colours approximate cube_color stone; exact texture
     artwork and normal-map detail are not reproduced.
   - background cubes keep upstream size/position but plain
     stone colour (no relief tiles at that scale).
   - spin (cube 0.3, background -0.1 rad/s), click camera
     cycling, 1/2 depth, 3/4 layers, Space method switch and
     the instruction text: static t=0 project; UI excluded
     per AGENTS.md.
   Parts are GLB (AGENTS.md default, not OBJ) via hb_geometry primitives via tools/hb_geometry.ml (hb_cli geometry);
   run with cwd = this directory:
     (cd examples/parallax_mapping && ocaml gen.ml)
   Generated .glb parts are gitignored, regenerated every render. *)
#use "../../tools/hb_geometry.ml";;
(* Deterministic tile hash (splitmix64, bloom precedent):
   depth fraction + stone shade from (face, i, j). *)
let tile_hash face i j =
  let open Int64 in
  let seed = (face * 16) + (i * 4) + j in
  let h = ref (add (mul (of_int seed) 0x9E3779B97F4A7C15L) 424243L) in
  h := mul (logxor !h (shift_right_logical !h 30)) 0xBF58476D1CE4E5B9L;
  h := mul (logxor !h (shift_right_logical !h 27)) 0x94D049BB133111EBL;
  h := logxor !h (shift_right_logical !h 31);
  let frac bits =
    float_of_int (to_int (logand (shift_right_logical !h bits) 0xffL))
    /. 255. in
  (frac 0, frac 8, frac 16)

(* Cube faces: (tag, u, v, w=outward normal), u x v = w. *)
let faces =
  [ ("px", (0., 1., 0.), (0., 0., 1.), (1., 0., 0.));
    ("nx", (0., -1., 0.), (0., 0., 1.), (-1., 0., 0.));
    ("py", (-1., 0., 0.), (0., 0., 1.), (0., 1., 0.));
    ("ny", (1., 0., 0.), (0., 0., 1.), (0., -1., 0.));
    ("pz", (1., 0., 0.), (0., 1., 0.), (0., 0., 1.));
    ("nz", (1., 0., 0.), (0., -1., 0.), (0., 0., -1.)) ]
let header = {|
# Bevy examples/3d/parallax_mapping.rs semantic copy
# (MIT/Apache bevy): 1x1x1 cube, parallax material (color/
# normal/depth textures, depth_scale 0.09, Relief 4 steps,
# 32 layers, roughness 0.4); 10x10 plane srgb(0,80,0)
# roughness 0.45 reflectance 0.18 at bevy y=-1; point light
# bevy (2,1,-1.1) + white r=0.05 marker sphere; camera bevy
# (1.5,1.5,1.5)->origin fov 45; four 40^3 background cubes,
# same material, at bevy (+-45,0,0)/(0,0,+-45).
# Bevy Y-up -> bob Z-up: (x,y,z)->(x,-z,y): camera
# (1.5,-1.5,1.5), light (2,1.1,1), plane z=-1.
# Approximations / blocked (preset+colour project form):
# - parallax/normal/depth textures + tangents + relief
#   shader: BLOCKED. Depth baked as geometry: 4x4 stone
#   tiles per face raised 0.02..0.09 over dark mortar, real
#   relief/occlusion in bob; texture artwork approximated.
# - background cubes: upstream size/pos, plain stone colour.
# - spin, click camera cycle, 1/2/3/4/Space controls, text:
#   static t=0; UI excluded. Point-light shadows are bob's
#   path tracing; weak area fill = upstream ambient approx.
# Regenerate: (cd examples/parallax_mapping && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/parallax_mapping/parallax_mapping.humanoc \
#     --out build/examples/parallax_mapping --fast --size 854x480 \
#     --frames 150 --fps 30 --render parallax_mapping.gif
schema=humanoc-project/1
character_id=18
topology=bevy-parallax-mapping/1
params_hash=parallax_mapping
rig=none
ground=false
camera=1.5,-1.5,1.5:0,0,0:45
light=point:2,1.1,1:1,1,1:70:0.05
light=area:0,-4,4:0,0,0:1,0.98,0.94:450:8,5
background=0.169,0.173,0.184:1.7
exposure=0
part=cube_base:cube_base.glb:matte:0.16,0.15,0.14
part=plane:plane.glb:matte:0,0.31,0
part=light_sphere:light_sphere.glb:neon:1,1,1
part=bg_px:bg_px.glb:matte:0.45,0.42,0.38
part=bg_nx:bg_nx.glb:matte:0.45,0.42,0.38
part=bg_py:bg_py.glb:matte:0.45,0.42,0.38
part=bg_ny:bg_ny.glb:matte:0.45,0.42,0.38
|}

type v3 = float * float * float
let add (a, b, c) (d, e, f) : v3 = (a +. d, b +. e, c +. f)
let scale s (a, b, c) : v3 = (s *. a, s *. b, s *. c)

let () =
  Hb_geometry.box_scene "cube_base.glb" (0., 0., 0.) (1., 1., 1.) 0.;
  Hb_geometry.box_scene "plane.glb" (0., 0., -1.01) (10., 10., 0.02) 0.;
  Hb_geometry.sphere_scene "light_sphere.glb" (2., 1.1, 1.) 0.05 16 12;
  List.iter
    (fun (name, centre) ->
       Hb_geometry.box_scene (name ^ ".glb") centre (40., 40., 40.) 0.)
    [ ("bg_px", (45., 0., 0.)); ("bg_nx", (-45., 0., 0.));
      ("bg_py", (0., 45., 0.)); ("bg_ny", (0., -45., 0.)) ];
  let oc = open_out "parallax_mapping.humanoc" in
  output_string oc (String.sub header 1 (String.length header - 1));
  let count = ref 0 in
  List.iteri
    (fun fi (tag, u, v, w) ->
       for i = 0 to 3 do
         for j = 0 to 3 do
           let (d, shade, moss) = tile_hash fi i j in
           let raise_ = 0.02 +. (0.07 *. d) in
           let a = -0.375 +. (0.25 *. float_of_int i) in
           let b = -0.375 +. (0.25 *. float_of_int j) in
           let centre =
             add (scale (0.5 +. (raise_ /. 2.)) w)
               (add (scale a u) (scale b v)) in
           let name = Printf.sprintf "tile_%s_%d_%d" tag i j in
           Hb_geometry.obox_scene (name ^ ".glb") centre (u, v, w)
             (0.115, 0.115, raise_ /. 2.);
           let base = 0.42 +. (0.3 *. shade) in
           let (r, g, bl) =
             if moss > 0.88 then (base *. 0.62, base *. 0.8, base *. 0.52)
             else (base, base *. 0.94, base *. 0.85) in
           Printf.fprintf oc "part=%s:%s.glb:matte:%.3f,%.3f,%.3f\n"
             name name r g bl;
           incr count
         done
       done)
    faces;
  List.iter (fun n -> Printf.fprintf oc "mat=%s;emissive=0.45,0.42,0.38;emission=0.3\n" n) [ "bg_px"; "bg_nx"; "bg_py"; "bg_ny" ];
  close_out oc;
  Printf.printf "parallax_mapping: %d tile parts + 7 scene parts\n" !count
