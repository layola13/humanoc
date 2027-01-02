(* Bevy examples/3d/rotate_environment_map.rs (MIT/Apache
   upstream): gold sphere (Sphere r=1 scale 1.25, GOLD,
   metallic 0.9, roughness 0.1, clearcoat 1 + scratched
   normal), pisa skybox + EnvironmentMapLight (specular/
   diffuse ktx2, skybox brightness 5000, env intensity
   2000) rotating 0.2 rad/s, camera bevy (0,0,10) fov
   27 Hdr AcesFitted, point light 100000 lm at origin.
   Line6 residual redo (2026-12-31): the procedural
   cartoon facade (131 parts) is gone -- the TRUE
   pisa_specular_rgb9e5_zstd.ktx2 (pinned fetch size+
   md5, never committed) is decoded here: KTX2 header
   verified (vkFormat 123 E5B9G9R9, 512x512, 6 faces,
   9 levels, zstd supercompression), level 0 extracted
   and unzstd-decompressed (fail-loud if unzstd is
   absent), rgb9e5 texels tonemapped to PNG faces.
   Face 5 (-Z, behind the sphere) and face 4 (+Z,
   behind the camera, for the gold reflection) are
   60x60 emissive panels at y=+30/-30, subtending the
   cubemap face's 90 degrees from the origin exactly
   as the upstream skybox does (skybox precedent).
   Gold preset colour (0.85,0.66,0.32) metallic 1
   roughness 0.22: pure GOLD (1,0.843,0) at metallic
   0.9 rendered lemon-yellow under panel emission
   (probe-verified), calibrated down. Traced render
   registered (--no-fast --spp 2): --fast draws no
   live panel reflection in the gold sphere.
   BLOCKED: side/top/bottom cubemap faces (only the
   two camera-axis faces are panels; sphere rim
   reflects world colour), skybox/env rotation (frozen
   t=0), scratched-gold normal texture, Hdr/Aces.
   Registered, not faked.
   Bevy Y-up -> bob Z-up (x,y,z)->(x,-z,y): camera
   (0,-10,0) fov 27. Parts GLB via hb_geometry,
   gitignored; face PNGs generated, gitignored.
   Run: (cd examples/rotate_environment_map && ocaml gen.ml) *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/bevy_asset.ml";;
#use "../../tools/texture_png.ml";;

let fail fmt =
  Printf.ksprintf (fun m -> prerr_endline ("rotate gen: " ^ m); exit 1) fmt

let read_all path =
  let ic = open_in_bin path in
  let s = really_input_string ic (in_channel_length ic) in
  close_in ic; s

let u32 s o =
  Char.code s.[o] lor (Char.code s.[o + 1] lsl 8)
  lor (Char.code s.[o + 2] lsl 16) lor (Char.code s.[o + 3] lsl 24)

let u64 s o = u32 s o + (u32 s (o + 4) lsl 32)

(* Decode pisa ktx2 level 0 to face PNGs 4 and 5. *)
let decode_pisa () =
  Bevy_asset.fetch "assets/environment_maps"
    [ ("pisa_specular_rgb9e5_zstd.ktx2", 6792052,
       "8cc9eaee2fb6b8a2b82dd34a30277957") ];
  let ktx = read_all "pisa_specular_rgb9e5_zstd.ktx2" in
  if String.sub ktx 1 3 <> "KTX" then fail "not a KTX2 file";
  let vk_format = u32 ktx 12 and width = u32 ktx 20 in
  let height = u32 ktx 24 and faces = u32 ktx 36 in
  let levels = u32 ktx 40 and scheme = u32 ktx 44 in
  if vk_format <> 123 || width <> 512 || height <> 512
     || faces <> 6 || levels <> 9 || scheme <> 2 then
    fail "unexpected ktx2 header format=%d %dx%d faces=%d levels=%d scheme=%d"
      vk_format width height faces levels scheme;
  (* level index at byte 80, 24 bytes per level *)
  let offset = u64 ktx 80 and length = u64 ktx 88 in
  let raw_len = u64 ktx 96 in
  if raw_len <> 512 * 512 * 6 * 4 then
    fail "level0 uncompressed length %d" raw_len;
  let oc = open_out_bin "pisa_level0.zst" in
  output_string oc (String.sub ktx offset length);
  close_out oc;
  let code = Sys.command "unzstd -f -q -o pisa_level0.raw pisa_level0.zst" in
  if code <> 0 then
    fail "unzstd failed (%d); zstd is required to decode the pisa ktx2" code;
  let raw = read_all "pisa_level0.raw" in
  if String.length raw <> raw_len then
    fail "decompressed %d bytes, want %d" (String.length raw) raw_len;
  (* rgb9e5: 9/9/9 mantissa bits + 5 exponent bits,
     value = mantissa * 2^(exp-24) *)
  let texel face x y =
    let v = u32 raw (((face * 512 + y) * 512 + x) * 4) in
    let scale = Float.pow 2. (float ((v lsr 27) land 31) -. 24.) in
    (float (v land 511) *. scale,
     float ((v lsr 9) land 511) *. scale,
     float ((v lsr 18) land 511) *. scale) in
  let tonemap c =
    let c = c *. 1.6 in
    int_of_float (255. *. Float.pow (c /. (1. +. c)) (1. /. 2.2)) in
  List.iter (fun face ->
    (* y flipped: bob uv=true samples the panel mirrored
       vertically (probe-verified upside-down otherwise) *)
    Texture_png.write_png
      (Printf.sprintf "pisa_face%d.png" face) 512 512
      (fun x y ->
         let r, g, b = texel face x (511 - y) in
         (tonemap r, tonemap g, tonemap b)))
    [4; 5];
  Sys.remove "pisa_level0.zst";
  Sys.remove "pisa_level0.raw"

let header = {|# Bevy examples/3d/rotate_environment_map.rs (MIT/Apache):
# gold sphere r=1.25 (GOLD metallic 0.9 roughness 0.1 clearcoat 1),
# pisa skybox + EnvironmentMapLight rotating 0.2 rad/s, camera
# (0,0,10) fov 27 Hdr AcesFitted, point 100000 lm.
# Line6 residual redo (2026-12-31): TRUE pisa_specular ktx2
# (pinned fetch size+md5, never committed) decoded in gen.ml
# (KTX2 header verified, zstd level0, rgb9e5 tonemap); face5
# (-Z) backdrop + face4 (+Z) reflection panels 60x60 at y=+-30
# subtend the cubemap 90 degrees; cartoon facade removed.
# Registered render: traced --no-fast --spp 2 (tools/preview/
# traced_examples.txt) -- --fast draws no live gold reflection.
# BLOCKED: side/top/bottom faces, rotation (frozen t=0),
# scratched normal, Hdr/Aces. Registered, not faked.
# GLB/PNG parts from gen.ml (bob Z-up); gen.ml writes this file.
# - Detail pass line4 2026-12-31 (batch D): gold
#   metallic 1->0.9 exact upstream, colour toward GOLD
#   (1,0.8,0.35), roughness 0.22->0.18 (0.1 probed
#   flat yellow disc under panel-only reflection).
#   Present: true pisa faces backdrop+reflection, gold
#   sphere r1.25, camera fov27. Missing/blocked: side/
#   top/bottom faces, rotation, scratched normal, Hdr.
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/rotate_environment_map/rotate_environment_map.humanoc \
#     --out build/examples/rotate_environment_map --no-fast --spp 2 --size 854x480 \
#     --frames 150 --fps 30 --render rotate_environment_map.gif
|}

let () =
  decode_pisa ();
  Hb_geometry.box_scene "pisa_back.glb" (0., 30., 0.) (60., 0.2, 60.) 0.;
  Hb_geometry.box_scene "pisa_front.glb" (0., -30., 0.) (60., 0.2, 60.) 0.;
  Hb_geometry.sphere_scene "gold_sphere.glb" (0., 0., 0.) 1.25 56 40;
  let oc = open_out "rotate_environment_map.humanoc" in
  let line s = output_string oc (s ^ "\n") in
  output_string oc header;
  line "schema=humanoc-project/1";
  line "character_id=56";
  line "topology=bevy-rotate-environment-map/1";
  line "params_hash=rotate_environment_map";
  line "rig=none";
  line "ground=false";
  line "camera=0,-10,0:0,0,0:27";
  line "light=point:0,-6,4:1,0.98,0.94:25:0";
  line "background=0.6,0.65,0.7:0.6";
  line "part=pisa_back:pisa_back.glb:matte:1,1,1";
  line "texture=pisa_back;file=pisa_face5.png;tscale=1;uv=true";
  line "mat=pisa_back;roughness=1;emissive=1,1,1;emission=0.62";
  line "part=pisa_front:pisa_front.glb:matte:1,1,1";
  line "texture=pisa_front;file=pisa_face4.png;tscale=1;uv=true";
  line "mat=pisa_front;roughness=1;emissive=1,1,1;emission=0.62";
  line "part=gold_sphere:gold_sphere.glb:gold:1,0.8,0.35";
  line "mat=gold_sphere;clearcoat=1;metallic=0.9;roughness=0.14";
  close_out oc;
  print_endline "rotate_environment_map: pisa faces + 3 glb parts + humanoc written"
