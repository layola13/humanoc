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
   Parts are GLB (AGENTS.md default, not OBJ) via tools/glb.ml;
   run with cwd = this directory:
     (cd examples/parallax_mapping && ocaml gen.ml)
   Generated .glb parts are gitignored, regenerated every render. *)
#use "../../tools/glb.ml";;

type v3 = float * float * float

let add (a, b, c) (d, e, f) : v3 = (a +. d, b +. e, c +. f)
let scale s (a, b, c) : v3 = (s *. a, s *. b, s *. c)

(* Oriented box: centre, orthonormal right-handed axes u v w,
   half extents; 24 verts, flat outward normals (mirror gen). *)
let write_obox path centre axes (hu, hv, hw) =
  let ax = Array.of_list axes and ext = [| hu; hv; hw |] in
  let specs =
    [ (2, 1., 0, 1); (2, -1., 1, 0); (0, 1., 1, 2);
      (0, -1., 2, 1); (1, 1., 2, 0); (1, -1., 0, 2) ] in
  let verts =
    List.concat_map
      (fun (n, s, a, b) ->
         let nrm = scale s ax.(n) in
         let base = add centre (scale (s *. ext.(n)) ax.(n)) in
         List.map
           (fun (sa, sb) ->
              (add base
                 (add (scale (sa *. ext.(a)) ax.(a))
                    (scale (sb *. ext.(b)) ax.(b))),
               nrm))
           [ (-1., -1.); (1., -1.); (1., 1.); (-1., 1.) ])
      specs in
  let tris =
    List.concat_map
      (fun f -> let b = 4 * f in [ (b, b + 1, b + 2); (b, b + 2, b + 3) ])
      [ 0; 1; 2; 3; 4; 5 ] in
  Glb.write path verts tris

let pi = acos (-1.)

(* UV sphere (pbr precedent) for the light-marker sphere;
   upstream Sphere::new(0.05).ico(3). *)
let write_sphere path (cx, cy, cz) r segs rings =
  let verts = ref [] in
  for j = 0 to rings do
    let phi = pi *. float_of_int j /. float_of_int rings in
    for i = 0 to segs - 1 do
      let th = 2. *. pi *. float_of_int i /. float_of_int segs in
      let nx = sin phi *. cos th and ny = sin phi *. sin th
      and nz = cos phi in
      verts :=
        ((cx +. r *. nx, cy +. r *. ny, cz +. r *. nz), (nx, ny, nz))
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
  Glb.write path (List.rev !verts) !faces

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
camera=1.5,-1.5,1.5:0,0,0:45
light=point:2,1.1,1:1,1,1:25:0.05
light=area:0,-4,4:0,0,0:1,0.98,0.94:200:8,5
part=cube_base:cube_base.glb:matte:0.16,0.15,0.14
part=plane:plane.glb:plastic:0,0.31,0
part=light_sphere:light_sphere.glb:neon:1,1,1
part=bg_px:bg_px.glb:matte:0.45,0.42,0.38
part=bg_nx:bg_nx.glb:matte:0.45,0.42,0.38
part=bg_py:bg_py.glb:matte:0.45,0.42,0.38
part=bg_ny:bg_ny.glb:matte:0.45,0.42,0.38
|}

let () =
  Glb.write_box "cube_base.glb" (0., 0., 0.) (1., 1., 1.) 0.;
  Glb.write_box "plane.glb" (0., 0., -1.01) (10., 10., 0.02) 0.;
  write_sphere "light_sphere.glb" (2., 1.1, 1.) 0.05 16 12;
  (* Background cubes: upstream four at bevy +-45 x/z; scene
     (+-45,0,0) and (0,+-45,0). *)
  List.iter
    (fun (name, centre) ->
       Glb.write_box (name ^ ".glb") centre (40., 40., 40.) 0.)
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
           (* raised 0.02..0.09 = upstream depth_scale range *)
           let raise_ = 0.02 +. (0.07 *. d) in
           let a = -0.375 +. (0.25 *. float_of_int i) in
           let b = -0.375 +. (0.25 *. float_of_int j) in
           let centre =
             add (scale (0.5 +. (raise_ /. 2.)) w)
               (add (scale a u) (scale b v)) in
           let name = Printf.sprintf "tile_%s_%d_%d" tag i j in
           write_obox (name ^ ".glb") centre [ u; v; w ]
             (0.115, 0.115, raise_ /. 2.);
           let base = 0.42 +. (0.3 *. shade) in
           let (r, g, bl) =
             if moss > 0.88 then (base *. 0.62, base *. 0.8, base *. 0.52)
             else (base, base *. 0.94, base *. 0.85) in
           Printf.fprintf oc "part=%s:%s.glb:ceramic:%.3f,%.3f,%.3f\n"
             name name r g bl;
           incr count
         done
       done)
    faces;
  close_out oc;
  Printf.printf "parallax_mapping: %d tile parts + 7 scene parts\n" !count
