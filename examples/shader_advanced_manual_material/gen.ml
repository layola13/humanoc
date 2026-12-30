(* Bevy examples/shader_advanced/manual_material.rs -> GLB
   parts (MIT/Apache upstream). Semantics copied: a
   manually-implemented material (ErasedRenderAsset +
   MaterialBindGroupAllocator, no Material trait):
   Cuboid(2) at bevy (0,0.5,0) with ImageMaterial
   sampling branding/icon.png (manual_material.wesl
   fragment = texture sample, unlit), PointLight (4,8,4)
   shadows, Camera3d (-2.5,4.5,9)->origin.
   Bevy Y-up -> bob Z-up (x,y,z)->(x,-z,y).
   BLOCKED / approximation (registered, not faked):
   - manual material registration / bind-group allocator
     / specialization: no bob surface. Texture sampling
     lowered to the project texture= key (bob boxed
     photo map, texture precedent): our GLB has no UVs,
     so the picture tiles at tscale=2 m instead of
     fitting each face by UV as upstream.
   - upstream icon artwork not reproduced: gen.ml writes
     a generated checker + disc stand-in icon.png
     (generated asset, never committed).
   - unlit sample -> matte under point + area fill.
   Parts are GLB via tools/hb_geometry.ml (hb_geometry); cwd = this directory. *)
#use "../../tools/hb_geometry.ml";;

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

(* stand-in icon: light ground + dark disc + beak wedge *)
let icon_pixel x y =
  (* disc centred on the tile wrap (x=0/256): bob boxed
     map phase puts the tile centre on the cube face
     edges, so the wrapped disc assembles at face centre *)
  let dx = if x < 128 then x else x - 256 in
  let dy = y - 175 in
  if dx * dx + dy * dy < 70 * 70 then (32, 36, 44)
  else if x > 60 && x < 115 && abs (y - 175) < (115 - x) / 3 then
    (232, 160, 40)
  else (238, 238, 240)

let humanoc = {|# Bevy examples/shader_advanced/manual_material.rs
# semantic copy (MIT/Apache bevy): manual material
# (erased render asset + bind-group allocator) sampling
# branding/icon.png on Cuboid(2) at bevy (0,0.5,0),
# PointLight (4,8,4), Camera3d (-2.5,4.5,9)->origin.
# Bevy Y-up -> bob Z-up (x,y,z)->(x,-z,y).
# BLOCKED / approximation (registered, not faked):
# - manual material machinery: no bob surface. Texture
#   lowered to texture= (bob boxed photo map, no UVs:
#   tiles at 2 m, not per-face UV fit). Icon artwork
#   not reproduced: generated stand-in icon.png.
# - unlit sample -> matte under point + area fill.
# Regenerate: (cd examples/shader_advanced_manual_material && ocaml gen.ml)
# Similarity redo (2026-12-30, docs/SIMILARITY.md):
# flat ClearColor background, point 1002W, stand-in
# icon plain light ground (checker removed).
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/shader_advanced_manual_material/shader_advanced_manual_material.humanoc \
#     --out build/examples/shader_advanced_manual_material --fast --size 854x480 \
#     --frames 150 --fps 30 --render shader_advanced_manual_material.gif
schema=humanoc-project/1
character_id=709
topology=bevy-shader-advanced-manual-material/1
params_hash=shader_advanced_manual_material
rig=none
ground=false
camera=-2.5,-9,4.5:0,0,0:45
light=point:4,-4,8:1,1,1:1002:0
light=area:0,-8,5:0,0,0.5:1,1,1:260:9,6
background=0.169,0.173,0.184:1.7
part=cube:cube.glb:matte:1,1,1
texture=cube;file=icon.png;tscale=2
|}

let () =
  Hb_geometry.box_scene (Filename.concat dir "cube.glb") (0., 0., 0.5)
    (2., 2., 2.) 0.;
  write_png (Filename.concat dir "icon.png") 256 256 icon_pixel;
  let oc =
    open_out
      (Filename.concat dir
         "shader_advanced_manual_material.humanoc")
  in
  output_string oc humanoc;
  close_out oc;
  print_endline "shader_advanced_manual_material: 1 glb + png"
