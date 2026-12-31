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
   Asset audit B (2026-12-31): array_texture.png is the
   TRUE upstream texture (pinned fetch size+md5, never
   committed; CREDITS.md no independent line, bevy
   MIT/Apache) sampled uv=true on the exact custom mesh
   with verbatim ATTRIBUTE_UV_0 (local UV GLB writer
   below; tools/glb.ml has no TEXCOORD_0). The 4x4
   grass/dirt tile bake is retired.
   - Space UV toggle (v += 0.5 sand+water half), X/Y/Z rotate
     keys, R reset, controls text: static initial state;
     UI excluded per AGENTS.md.
   - clear colour: dark backdrop sphere (bloom precedent);
     weak area fill approximates upstream ambient light.
   Parts are GLB (AGENTS.md default, not OBJ): exact custom
   cube via tools/glb.ml, tiles/backdrop via hb_geometry;
   run with cwd = this directory:
     (cd examples/generate_custom_mesh && ocaml gen.ml)
   Generated .glb parts are gitignored, regenerated every render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/bevy_asset.ml";;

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
# Asset audit B (2026-12-31): array_texture.png TRUE
# texture (pinned fetch size+md5, never committed;
# CREDITS.md no line, bevy MIT/Apache) uv=true on the
# exact mesh with verbatim ATTRIBUTE_UV_0; tile bake
# retired.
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
ground=false
camera=1.8,-1.8,1.8:0,0,0:45
light=point:1.8,-1.8,1.8:1,1,1:250:0
light=area:0,-5,5:0,0,0:1,0.98,0.94:150:8,5
background=0.169,0.173,0.184:2.5
exposure=0.3
part=cube:cube.glb:matte:1,1,1
texture=cube;file=array_texture.png;tscale=1;uv=true
|}


(* Local UV GLB writer (tools/glb.ml has no TEXCOORD_0):
   same layout as Glb.write plus a VEC2 uv accessor; scene
   Z-up -> glTF Y-up (x,z,-y), uv verbatim upstream. *)
let write_uv_glb path =
  let add_f32 buf v =
    let bits = Int32.bits_of_float v in
    for i = 0 to 3 do
      Buffer.add_char buf
        (Char.chr
           (Int32.to_int
              (Int32.logand (Int32.shift_right_logical bits (8 * i))
                 0xffl)))
    done in
  let add_u32 buf v =
    for i = 0 to 3 do
      Buffer.add_char buf (Char.chr ((v lsr (8 * i)) land 0xff))
    done in
  let pad4 buf byte =
    while Buffer.length buf mod 4 <> 0 do Buffer.add_char buf byte done in
  let to_gltf (x, y, z) = (x, z, -.y) in
  let bin = Buffer.create 1024 in
  Array.iter
    (fun p ->
       let (x, y, z) = to_gltf (to_scene p) in
       add_f32 bin x; add_f32 bin y; add_f32 bin z)
    positions;
  let pos_len = Buffer.length bin in
  Array.iter
    (fun p ->
       let (x, y, z) = to_gltf (to_scene p) in
       add_f32 bin x; add_f32 bin y; add_f32 bin z)
    normals;
  let norm_len = Buffer.length bin - pos_len in
  Array.iter (fun (u, v) -> add_f32 bin u; add_f32 bin v) uvs;
  let uv_len = Buffer.length bin - pos_len - norm_len in
  List.iter
    (fun (a, b, c) -> add_u32 bin a; add_u32 bin b; add_u32 bin c)
    indices;
  let idx_len = Buffer.length bin - pos_len - norm_len - uv_len in
  pad4 bin '\000';
  let bin_len = Buffer.length bin in
  let json =
    Printf.sprintf
      "{\"asset\":{\"version\":\"2.0\",\"generator\":\"humanoc \
       generate_custom_mesh gen\"},\"scene\":0,\"scenes\":[{\"nodes\":[0]}],\
       \"nodes\":[{\"name\":\"cube\",\"mesh\":0}],\"meshes\":[{\"name\":\"cube\",\
       \"primitives\":[{\"attributes\":{\"POSITION\":0,\"NORMAL\":1,\
       \"TEXCOORD_0\":2},\"indices\":3,\"material\":0}]}],\"materials\":\
       [{\"name\":\"default\",\"pbrMetallicRoughness\":{\"baseColorFactor\":\
       [1,1,1,1],\"metallicFactor\":0,\"roughnessFactor\":0.5}}],\
       \"accessors\":[{\"bufferView\":0,\"componentType\":5126,\"count\":24,\
       \"type\":\"VEC3\",\"min\":[-0.5,-0.5,-0.5],\"max\":[0.5,0.5,0.5]},\
       {\"bufferView\":1,\"componentType\":5126,\"count\":24,\"type\":\"VEC3\"},\
       {\"bufferView\":2,\"componentType\":5126,\"count\":24,\"type\":\"VEC2\"},\
       {\"bufferView\":3,\"componentType\":5125,\"count\":36,\"type\":\"SCALAR\"}],\
       \"bufferViews\":[{\"buffer\":0,\"byteOffset\":0,\"byteLength\":%d,\
       \"target\":34962},{\"buffer\":0,\"byteOffset\":%d,\"byteLength\":%d,\
       \"target\":34962},{\"buffer\":0,\"byteOffset\":%d,\"byteLength\":%d,\
       \"target\":34962},{\"buffer\":0,\"byteOffset\":%d,\"byteLength\":%d,\
       \"target\":34963}],\"buffers\":[{\"byteLength\":%d}]}"
      pos_len pos_len norm_len (pos_len + norm_len) uv_len
      (pos_len + norm_len + uv_len) idx_len bin_len in
  let json_buf = Buffer.create (String.length json + 4) in
  Buffer.add_string json_buf json;
  pad4 json_buf ' ';
  let total = 12 + 8 + Buffer.length json_buf + 8 + bin_len in
  let out = Buffer.create total in
  Buffer.add_string out "glTF";
  add_u32 out 2;
  add_u32 out total;
  add_u32 out (Buffer.length json_buf);
  Buffer.add_string out "JSON";
  Buffer.add_buffer out json_buf;
  add_u32 out bin_len;
  Buffer.add_string out "BIN\000";
  Buffer.add_buffer out bin;
  let oc = open_out_bin path in
  output_string oc (Buffer.contents out);
  close_out oc

let () =
  Bevy_asset.fetch "assets/textures"
    [ ("array_texture.png", 470956,
       "b7174c1b3782c0a780916e10dabde490") ];
  write_uv_glb "cube.glb";
  Hb_geometry.sphere_scene "backdrop.glb" (0., 0., 0.) 12. 24 16;
  let oc = open_out "generate_custom_mesh.humanoc" in
  output_string oc (String.sub header 1 (String.length header - 1));
  close_out oc;
  print_endline "generate_custom_mesh: exact UV cube + backdrop written"
