(* Bevy examples/3d/generate_custom_mesh.rs -> GLB parts
   (MIT/Apache upstream). Semantics copied: hand-built cube
   mesh -- 24 vertices (4 per face), flat normals, 12 indexed
   triangles, custom UVs into the upper "dirt+grass" half of
   textures/array_texture.png (top face v 0..0.2, bottom
   v 0.25..0.45, sides v 0.2..0.45); camera and PointLight
   both at bevy (1.8,1.8,1.8) looking at origin, fov 45.
   Position/normal/index arrays below are copied verbatim
   from create_cube_mesh(); bevy y-up -> bob z-up maps each
   (x,y,z)->(x,-z,y), camera/light scene (1.8,-1.8,1.8).
   This script also writes generate_custom_mesh.humanoc
   (bloom_3d precedent).
   Approximations / blocked (also in the .humanoc header):
   - UV ATTRIBUTE + TEXTURE: tools/glb.ml writes position/
     normal only and bob project form has no base_color_
     texture/sampler surface, so ATTRIBUTE_UV_0 and the
     array_texture.png sampling are BLOCKED, not faked. The
     initial UV state is baked into geometry instead: each
     face carries a 4x4 tile grid coloured by bilinearly
     sampling the upstream UVs (v<0.2 grass, v 0.2..0.25
     grass/dirt edge, v>0.25 dirt), tiles slightly proud of
     the exact custom-mesh cube beneath. Exact texture
     artwork is approximated by shaded grass/dirt tiles.
   - Space UV toggle (v += 0.5 sand+water half), X/Y/Z rotate
     keys, R reset, controls text: static initial state;
     UI excluded per AGENTS.md.
   - clear colour: dark backdrop sphere (bloom precedent);
     weak area fill approximates upstream ambient light.
   Parts are GLB (AGENTS.md default, not OBJ) via tools/glb.ml;
   run with cwd = this directory:
     (cd examples/generate_custom_mesh && ocaml gen.ml)
   Generated .glb parts are gitignored, regenerated every render. *)
#use "../../tools/glb.ml";;

type v3 = float * float * float

let add (a, b, c) (d, e, f) : v3 = (a +. d, b +. e, c +. f)
let sub (a, b, c) (d, e, f) : v3 = (a -. d, b -. e, c -. f)
let scale s (a, b, c) : v3 = (s *. a, s *. b, s *. c)
let cross (a, b, c) (d, e, f) : v3 =
  (b *. f -. c *. e, c *. d -. a *. f, a *. e -. b *. d)
let norm v =
  let (a, b, c) = v in
  let l = sqrt ((a *. a) +. (b *. b) +. (c *. c)) in
  scale (1. /. l) v

(* Bevy y-up -> scene z-up. *)
let to_scene (x, y, z) : v3 = (x, -.z, y)

(* Upstream ATTRIBUTE_POSITION, verbatim, face order
   top/bottom/right/left/back/forward. *)
let positions =
  [| (-0.5, 0.5, -0.5); (0.5, 0.5, -0.5); (0.5, 0.5, 0.5); (-0.5, 0.5, 0.5);
     (-0.5, -0.5, -0.5); (0.5, -0.5, -0.5); (0.5, -0.5, 0.5); (-0.5, -0.5, 0.5);
     (0.5, -0.5, -0.5); (0.5, -0.5, 0.5); (0.5, 0.5, 0.5); (0.5, 0.5, -0.5);
     (-0.5, -0.5, -0.5); (-0.5, -0.5, 0.5); (-0.5, 0.5, 0.5); (-0.5, 0.5, -0.5);
     (-0.5, -0.5, 0.5); (-0.5, 0.5, 0.5); (0.5, 0.5, 0.5); (0.5, -0.5, 0.5);
     (-0.5, -0.5, -0.5); (-0.5, 0.5, -0.5); (0.5, 0.5, -0.5); (0.5, -0.5, -0.5) |]

(* Upstream ATTRIBUTE_NORMAL, verbatim. *)
let normals =
  [| (0., 1., 0.); (0., 1., 0.); (0., 1., 0.); (0., 1., 0.);
     (0., -1., 0.); (0., -1., 0.); (0., -1., 0.); (0., -1., 0.);
     (1., 0., 0.); (1., 0., 0.); (1., 0., 0.); (1., 0., 0.);
     (-1., 0., 0.); (-1., 0., 0.); (-1., 0., 0.); (-1., 0., 0.);
     (0., 0., 1.); (0., 0., 1.); (0., 0., 1.); (0., 0., 1.);
     (0., 0., -1.); (0., 0., -1.); (0., 0., -1.); (0., 0., -1.) |]

(* Upstream ATTRIBUTE_UV_0, verbatim (initial dirt+grass state;
   Space would add 0.5 to every v). *)
let uvs =
  [| (0.0, 0.2); (0.0, 0.0); (1.0, 0.0); (1.0, 0.2);
     (0.0, 0.45); (0.0, 0.25); (1.0, 0.25); (1.0, 0.45);
     (1.0, 0.45); (0.0, 0.45); (0.0, 0.2); (1.0, 0.2);
     (1.0, 0.45); (0.0, 0.45); (0.0, 0.2); (1.0, 0.2);
     (0.0, 0.45); (0.0, 0.2); (1.0, 0.2); (1.0, 0.45);
     (0.0, 0.45); (0.0, 0.2); (1.0, 0.2); (1.0, 0.45) |]

(* Upstream Indices::U32, verbatim. *)
let indices =
  [ (0, 3, 1); (1, 3, 2); (4, 5, 7); (5, 6, 7);
    (8, 11, 9); (9, 11, 10); (12, 13, 15); (13, 14, 15);
    (16, 19, 17); (17, 19, 18); (20, 21, 23); (21, 22, 23) ]

let face_tags = [| "top"; "bottom"; "right"; "left"; "back"; "forward" |]

(* Oriented box (mirror/parallax gen): centre, right-handed
   axes u v w, half extents, flat outward normals. *)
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

(* Backdrop sphere (pbr sphere helper, bloom backdrop idea). *)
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

(* Deterministic shade hash (splitmix64, bloom precedent). *)
let shade_hash face i j =
  let open Int64 in
  let seed = (face * 16) + (i * 4) + j in
  let h = ref (add (mul (of_int seed) 0x9E3779B97F4A7C15L) 777001L) in
  h := mul (logxor !h (shift_right_logical !h 30)) 0xBF58476D1CE4E5B9L;
  h := mul (logxor !h (shift_right_logical !h 27)) 0x94D049BB133111EBL;
  h := logxor !h (shift_right_logical !h 31);
  float_of_int (to_int (logand !h 0xffL)) /. 255.

(* Tile colour from sampled upstream v coordinate: the upper
   texture half is dirt+grass (grass band at small v). *)
let tile_colour v shade =
  if v < 0.2 then
    (0.16 +. (0.12 *. shade), 0.48 +. (0.22 *. shade), 0.14 +. (0.08 *. shade))
  else if v < 0.25 then
    (0.35 +. (0.15 *. shade), 0.42 +. (0.12 *. shade), 0.16)
  else
    (0.42 +. (0.2 *. shade), 0.28 +. (0.13 *. shade), 0.16 +. (0.07 *. shade))

let header = {|
# Bevy examples/3d/generate_custom_mesh.rs semantic copy
# (MIT/Apache bevy): hand-built cube, 24 verts/4 per face,
# flat normals, 12 indexed triangles, custom UVs into the
# upper dirt+grass half of array_texture.png (top v 0..0.2,
# bottom 0.25..0.45, sides 0.2..0.45); camera + point light
# bevy (1.8,1.8,1.8)->origin fov 45.
# Bevy Y-up -> bob Z-up: (x,y,z)->(x,-z,y); camera/light
# (1.8,-1.8,1.8). Position/normal/index arrays copied
# verbatim in gen.ml; cube.glb is that exact mesh.
# Approximations / blocked (preset+colour project form):
# - ATTRIBUTE_UV_0 + array_texture sampling: BLOCKED (glb
#   writer has no UVs, project form no texture surface).
#   Initial UV state baked as geometry: 4x4 tiles/face
#   coloured by bilinear upstream-UV sampling (grass v<0.2,
#   edge 0.2..0.25, dirt v>0.25), slightly proud of cube.
# - Space UV toggle to sand+water half, X/Y/Z rotate, R
#   reset, controls text: static initial state, UI excluded.
# - clear colour -> dark backdrop sphere; weak area fill =
#   upstream ambient approximation.
# Regenerate: (cd examples/generate_custom_mesh && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/generate_custom_mesh/generate_custom_mesh.humanoc \
#     --out build/examples/generate_custom_mesh --fast --size 854x480 \
#     --frames 150 --fps 30 --render generate_custom_mesh.gif
schema=humanoc-project/1
character_id=19
topology=bevy-generate-custom-mesh/1
params_hash=generate_custom_mesh
rig=none
camera=1.8,-1.8,1.8:0,0,0:45
light=point:1.8,-1.8,1.8:1,1,1:45:0
light=area:0,-5,5:0,0,0:1,0.98,0.94:150:8,5
part=cube:cube.glb:matte:0.4,0.27,0.16
part=backdrop:backdrop.glb:matte:0.24,0.24,0.28
|}

let () =
  (* The exact upstream custom mesh. *)
  let verts =
    Array.to_list
      (Array.mapi
         (fun i p -> (to_scene p, to_scene normals.(i)))
         positions) in
  Glb.write "cube.glb" verts indices;
  write_sphere "backdrop.glb" (0., 0., 0.) 12. 24 16;
  let oc = open_out "generate_custom_mesh.humanoc" in
  output_string oc (String.sub header 1 (String.length header - 1));
  let count = ref 0 in
  for face = 0 to 5 do
    let b = 4 * face in
    (* Face corners in upstream vertex order; bilinear patch
       over (s,t) in [0,1]^2 through corners 0,1,3,2. *)
    let corner k = to_scene positions.(b + k) in
    let w = to_scene normals.(b) in
    let u = norm (sub (corner 1) (corner 0)) in
    let v = cross w u in
    for i = 0 to 3 do
      for j = 0 to 3 do
        let s = (float_of_int i +. 0.5) /. 4. in
        let t = (float_of_int j +. 0.5) /. 4. in
        let lerp a b f = add a (scale f (sub b a)) in
        let centre =
          lerp (lerp (corner 0) (corner 1) s)
            (lerp (corner 3) (corner 2) s) t in
        let centre = add centre (scale 0.012 w) in
        let uv_lerp (u0, v0) (u1, v1) f =
          (u0 +. (f *. (u1 -. u0)), v0 +. (f *. (v1 -. v0))) in
        let (_, vv) =
          uv_lerp (uv_lerp uvs.(b) uvs.(b + 1) s)
            (uv_lerp uvs.(b + 3) uvs.(b + 2) s) t in
        let name =
          Printf.sprintf "tile_%s_%d_%d" face_tags.(face) i j in
        write_obox (name ^ ".glb") centre [ u; v; w ]
          (0.118, 0.118, 0.012);
        let (r, g, bl) = tile_colour vv (shade_hash face i j) in
        Printf.fprintf oc "part=%s:%s.glb:matte:%.3f,%.3f,%.3f\n"
          name name r g bl;
        incr count
      done
    done
  done;
  close_out oc;
  Printf.printf "generate_custom_mesh: cube + backdrop + %d tiles\n" !count
