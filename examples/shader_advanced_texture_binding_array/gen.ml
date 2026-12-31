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
#use "../../tools/png_palette.ml";;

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
texture=cube;file=atlas.png;tscale=1;uv=true
|}

(* Decode one 16x16 RGBA8 tile PNG to RGB bytes (alpha
   dropped: upstream tiles are opaque). Chunk walk +
   Png_palette.inflate_zlib + PNG unfilter (bpp=4). *)
let decode_tile path =
  let s = Png_palette.read_file path in
  let idat = Buffer.create 512 in
  let pos = ref 8 in
  while !pos + 8 <= String.length s do
    let len = Png_palette.be32 s !pos in
    let typ = String.sub s (!pos + 4) 4 in
    if typ = "IDAT" then
      Buffer.add_substring idat s (!pos + 8) len;
    pos := !pos + 12 + len
  done;
  let raw = Png_palette.inflate_zlib (Buffer.contents idat) in
  let stride = 16 * 4 in
  if String.length raw <> 16 * (stride + 1) then
    failwith ("tile decode size: " ^ path);
  let px = Bytes.make (16 * stride) '\000' in
  for y = 0 to 15 do
    let f = Char.code raw.[y * (stride + 1)] in
    for i = 0 to stride - 1 do
      let a = if i >= 4 then Char.code (Bytes.get px (y * stride + i - 4)) else 0 in
      let b = if y > 0 then Char.code (Bytes.get px ((y - 1) * stride + i)) else 0 in
      let c =
        if y > 0 && i >= 4 then
          Char.code (Bytes.get px ((y - 1) * stride + i - 4))
        else 0 in
      let v = Char.code raw.[y * (stride + 1) + 1 + i] in
      let r =
        match f with
        | 0 -> v
        | 1 -> v + a
        | 2 -> v + b
        | 3 -> v + (a + b) / 2
        | 4 ->
            let p = a + b - c in
            let pa = abs (p - a) and pb = abs (p - b)
            and pc = abs (p - c) in
            v + (if pa <= pb && pa <= pc then a
                 else if pb <= pc then b else c)
        | _ -> failwith "tile decode filter" in
      Bytes.set px (y * stride + i) (Char.chr (r land 0xFF))
    done
  done;
  px

(* line3 redo 2026-12-31: all 16 TRUE tiles (pinned fetch
   size+md5) composed into atlas.png in TILE_ID order,
   cell (x,y) = tile_ids.(y*4+x) as the wesl fragment
   picks index=coords.y*4+coords.x; 4x nearest upscale
   keeps the pixel-art look under bob filtering. Atlas
   rows are written bottom-row-first in image space so
   bob's uv=true vertical flip lands TILE_ID row 0 at
   uv y in [0,0.25) like upstream. *)
let tiles =
  [ ("generic-rpg-tile19.png", 283, "d2c66af2fdeb7a139a0c351dd5fa28ad");
    ("generic-rpg-tile23.png", 232, "0640f9daa20a9f7bcc2e5d9d8bfd15e9");
    ("generic-rpg-tile04.png", 242, "67b19087f7e748ece8616e213f2f8120");
    ("generic-rpg-tile33.png", 290, "5d6e9f6809b4fe626179c78f2a6841c5");
    ("generic-rpg-tile12.png", 227, "98c675d5d73f8bb9fba801a7e197a81c");
    ("generic-rpg-tile69.png", 214, "6fccfd41682d3978e9206f0495d42002");
    ("generic-rpg-tile30.png", 114, "a7558d7c5074c4bae71d2244e587098a");
    ("generic-rpg-tile48.png", 230, "4601831a6a26c8ea7fc0c941ce3bc2cc");
    ("generic-rpg-tile10.png", 264, "231090b8649a08d268cb5bccf0f30734");
    ("generic-rpg-tile65.png", 183, "35da4c2d1e866b45448acd784b4996c9");
    ("generic-rpg-tile40.png", 142, "ecd2ab26e1aca24a55219cf2e6de1225");
    ("generic-rpg-tile47.png", 237, "74b652938354c7e9e1c7777a6fd25f30");
    ("generic-rpg-tile57.png", 316, "d134c6ff2a8edad01ea97fa29e25909d");
    ("generic-rpg-tile41.png", 264, "c56712635382fae3c0f405fe74308066");
    ("generic-rpg-tile44.png", 260, "dbc2e213c6d5b43d46d3a50ecbd3bb2d");
    ("generic-rpg-tile46.png", 241, "416d629e41e74e0a914014b701b5da36") ]

let write_atlas () =
  Bevy_asset.fetch "assets/textures/rpg/tiles" tiles;
  let decoded =
    Array.of_list
      (List.map (fun (n, _, _) -> decode_tile (Filename.concat dir n))
         tiles) in
  let raw = Bytes.make (256 * 256 * 3) '\000' in
  for cell = 0 to 15 do
    let cx = cell mod 4 and cy = cell / 4 in
    let px = decoded.(cell) in
    for y = 0 to 63 do
      for x = 0 to 63 do
        let sx = x / 4 and sy = y / 4 in
        (* image row: cell row cy flipped (see above), tile
           rows kept top-down inside the cell *)
        let iy = (3 - cy) * 64 + y in
        let dst = (iy * 256 + cx * 64 + x) * 3 in
        let src = (sy * 16 + sx) * 4 in
        Bytes.set raw dst (Bytes.get px src);
        Bytes.set raw (dst + 1) (Bytes.get px (src + 1));
        Bytes.set raw (dst + 2) (Bytes.get px (src + 2))
      done
    done
  done;
  Png_palette.write_png_rgb8 (Filename.concat dir "atlas.png")
    256 256 (Bytes.to_string raw)

let () =
  Hb_geometry.box_scene (Filename.concat dir "cube.glb") (0., 0., 0.)
    (1., 1., 1.) 0.;
  write_atlas ();
  let oc =
    open_out
      (Filename.concat dir
         "shader_advanced_texture_binding_array.humanoc")
  in
  output_string oc humanoc;
  close_out oc;
  print_endline "shader_advanced_texture_binding_array: 1+png"
