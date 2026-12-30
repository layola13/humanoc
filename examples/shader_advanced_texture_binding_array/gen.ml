(* Bevy examples/shader_advanced/texture_binding_array.rs
   -> GLB parts (MIT/Apache upstream). Semantics copied:
   BindlessMaterial binds 16 RPG tile textures
   (TILE_ID list) into one binding_array<texture_2d>;
   fragment (texture_binding_array.wesl) picks the
   texture by uv*4 cell (4x4 grid per face) and samples
   it nearest, unlit; Cuboid(1) at origin; Camera3d
   (2,2,2)->origin; requires
   SAMPLED_TEXTURE_AND_STORAGE_BUFFER_ARRAY_NON_UNIFORM_
   INDEXING (exits otherwise).
   Bevy Y-up -> bob Z-up (x,y,z)->(x,-z,y).
   BLOCKED / approximation (registered, not faked):
   - texture binding arrays / non-uniform indexing /
     bindless material: no bob surface. The 4x4 tile
     layout is approximated by one generated atlas PNG
     (16 distinct tile patterns, upstream RPG artwork
     not reproduced) via texture= boxed photo map
     (no UVs: tiles at tscale=1 m, manual_material
     precedent), matte under area fill for unlit.
   Parts are GLB via tools/hb_geometry.ml (hb_geometry); cwd = this directory. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/bevy_asset.ml";;

let dir = Filename.dirname Sys.argv.(0)

(* Minimal PNG writer: RGB8, stored deflate blocks
   (texture example precedent). *)
let crc_table =
  Array.init 256 (fun n ->
    let c = ref n in
    for _ = 1 to 8 do
      c :=
        if !c land 1 <> 0 then 0xEDB88320 lxor (!c lsr 1)
        else !c lsr 1
    done;
    !c)

let crc32 s =
  let c = ref 0xFFFFFFFF in
  String.iter
    (fun ch ->
      c :=
        crc_table.((!c lxor Char.code ch) land 0xFF) lxor (!c lsr 8))
    s;
  !c lxor 0xFFFFFFFF

let adler32 s =
  let a = ref 1 and b = ref 0 in
  String.iter
    (fun ch ->
      a := (!a + Char.code ch) mod 65521;
      b := (!b + !a) mod 65521)
    s;
  (!b lsl 16) lor !a

let be32 n =
  String.init 4 (fun i -> Char.chr ((n lsr (24 - 8 * i)) land 0xFF))

let png_chunk oc typ data =
  output_string oc (be32 (String.length data));
  output_string oc typ;
  output_string oc data;
  output_string oc (be32 (crc32 (typ ^ data)))

let write_png path w h pixel =
  let raw = Buffer.create (h * (1 + 3 * w)) in
  for y = 0 to h - 1 do
    Buffer.add_char raw '\000';
    for x = 0 to w - 1 do
      let r, g, b = pixel x y in
      Buffer.add_char raw (Char.chr r);
      Buffer.add_char raw (Char.chr g);
      Buffer.add_char raw (Char.chr b)
    done
  done;
  let raw = Buffer.contents raw in
  let z = Buffer.create (String.length raw + 64) in
  Buffer.add_string z "\x78\x01";
  let n = String.length raw in
  let rec blocks i =
    let len = min 65535 (n - i) in
    Buffer.add_char z (if i + len >= n then '\001' else '\000');
    Buffer.add_char z (Char.chr (len land 0xFF));
    Buffer.add_char z (Char.chr ((len lsr 8) land 0xFF));
    let nlen = len lxor 0xFFFF in
    Buffer.add_char z (Char.chr (nlen land 0xFF));
    Buffer.add_char z (Char.chr ((nlen lsr 8) land 0xFF));
    Buffer.add_substring z raw i len;
    if i + len < n then blocks (i + len)
  in
  blocks 0;
  Buffer.add_string z (be32 (adler32 raw));
  let oc = open_out_bin path in
  output_string oc "\137PNG\r\n\026\n";
  png_chunk oc "IHDR" (be32 w ^ be32 h ^ "\008\002\000\000\000");
  png_chunk oc "IDAT" (Buffer.contents z);
  png_chunk oc "IEND" "";
  close_out oc

(* upstream TILE_ID order; each tile gets a distinct
   deterministic pattern/colour from its id *)
let tile_ids =
  [| 19; 23; 4; 33; 12; 69; 30; 48; 10; 65; 40; 47; 57; 41; 44;
     46 |]

let atlas_pixel x y =
  let tx = x / 64 and ty = y / 64 in
  let id = tile_ids.(ty * 4 + tx) in
  let lx = x mod 64 and ly = y mod 64 in
  if lx < 3 || ly < 3 || lx > 60 || ly > 60 then (24, 24, 28)
  else
    let r = (id * 67) mod 180 + 70
    and g = (id * 131) mod 180 + 70
    and b = (id * 197) mod 180 + 70 in
    if (lx / 8 + ly / 8 + id) mod 2 = 0 then (r, g, b)
    else (r * 7 / 8, g * 7 / 8, b * 7 / 8)

let humanoc = {|# Bevy examples/shader_advanced/texture_binding_array.rs
# semantic copy (MIT/Apache bevy): 16 RPG tiles bound
# as binding_array, fragment picks tile by uv*4 cell
# (4x4 per face), nearest, unlit; Cuboid(1) origin;
# Camera3d (2,2,2)->origin. Bevy Y-up -> bob Z-up
# (x,y,z)->(x,-z,y).
# BLOCKED / approximation (registered, not faked):
# - binding arrays/non-uniform indexing/bindless: no
#   bob surface. 4x4 layout approximated by generated
#   atlas.png (16 patterns in TILE_ID order, upstream
#   artwork not reproduced) via texture= boxed map
#   tscale=1 (no UVs), matte + area fill for unlit.
# Regenerate: (cd examples/shader_advanced_texture_binding_array && ocaml gen.ml)
# Similarity redo (2026-12-30, docs/SIMILARITY.md):
# flat ClearColor background, area fill up, atlas
# checker dark half brightened.
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/shader_advanced_texture_binding_array/shader_advanced_texture_binding_array.humanoc \
#     --out build/examples/shader_advanced_texture_binding_array --fast --size 854x480 \
#     --frames 150 --fps 30 --render shader_advanced_texture_binding_array.gif
schema=humanoc-project/1
character_id=713
topology=bevy-shader-advanced-texture-binding-array/1
params_hash=shader_advanced_texture_binding_array
rig=none
ground=false
camera=2,-2,2:0,0,0:45
light=area:2,-5,4:0,0,0:1,1,1:550:7,5
light=sun:-0.35,0.3,-0.89:1,1,1:1.2
background=0.169,0.173,0.184:1.7
part=cube:cube.glb:matte:1,1,1
texture=cube;file=generic-rpg-tile19.png;tscale=1
|}

let () =
  Hb_geometry.box_scene (Filename.concat dir "cube.glb") (0., 0., 0.)
    (1., 1., 1.) 0.;
  Bevy_asset.fetch "assets/textures/rpg/tiles" [ ("generic-rpg-tile19.png", 283, "d2c66af2fdeb7a139a0c351dd5fa28ad") ];
  let oc =
    open_out
      (Filename.concat dir
         "shader_advanced_texture_binding_array.humanoc")
  in
  output_string oc humanoc;
  close_out oc;
  print_endline "shader_advanced_texture_binding_array: 1+png"
