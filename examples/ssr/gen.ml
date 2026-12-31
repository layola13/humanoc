#use "../../tools/hb_geometry.ml";;
#use "../../tools/bevy_asset.ml";;
#use "../../tools/png_palette.ml";;

let dir = Filename.dirname Sys.argv.(0)

(* Bevy examples/3d/ssr.rs -> GLB parts (MIT/Apache upstream).
   Default state copied: deferred rendering, camera
   (-1.25,2.25,4.5)->origin fov 45, Hdr, Msaa::Off, TAA,
   ScreenSpaceReflections (min perceptual roughness
   0.0..0.01, max 0.99..1.0, edge_fadeout 0.0..0.0) +
   ScreenSpaceAmbientOcclusion::default, pisa env map +
   skybox brightness 5000; displayed model = Cube (unit
   cuboid, white + branding/icon.png, at (0,0.5,0),
   rotating rot_y = t, t=0 snapshot), displayed base =
   Water (plane scale 100, black, perceptual_roughness
   0.09, animated water-normal ExtendedMaterial shader).
   SSR lowering: bob spec (1.3.3) has NO ssr/screen-space
   reflection knob and the project form has no ssr key, so
   the screen-space pass + its roughness/edge-fadeout
   ranges are BLOCKED, registered in ssr.humanoc, not
   faked. What is real: bob path tracing reflects the
   cube in the water plane geometrically (true reflection,
   not screen-space: it also shows off-screen content),
   so render WITHOUT --fast (--spp 2 + denoise,
   depth_of_field precedent); bob raises bounces to 12
   with water by default. --fast drawn mode has no
   reflection at all; unused.
   Hidden alternatives (FlightHelmet / capsules roughness
   row; metallic / red-plane bases), Feathers UI, camera
   orbit keys: blocked/excluded, default state shown.
   Run: (cd examples/ssr && ocaml gen.ml) then render cmd
   in ssr.humanoc header. *)

(* --- KTX2 RGB9E5 cubemap face decode (pisa) --- *)
let read_all path =
  let ic = open_in_bin path in
  let n = in_channel_length ic in
  let s = really_input_string ic n in
  close_in ic; s

let u32le s o =
  Char.code s.[o] lor (Char.code s.[o + 1] lsl 8)
  lor (Char.code s.[o + 2] lsl 16) lor (Char.code s.[o + 3] lsl 24)

let decode_pisa_face ~face ~exposure dst =
  Bevy_asset.fetch "assets/environment_maps"
    [ ("pisa_specular_rgb9e5_zstd.ktx2", 6792052,
       "8cc9eaee2fb6b8a2b82dd34a30277957") ];
  let s = read_all "pisa_specular_rgb9e5_zstd.ktx2" in
  if String.sub s 1 3 <> "KTX" then failwith "pisa: not KTX2";
  let vk = u32le s 12 and w = u32le s 20 and h = u32le s 24 in
  let faces = u32le s 36 and scheme = u32le s 44 in
  if vk <> 123 || w <> 512 || h <> 512 || faces <> 6 || scheme <> 2
  then failwith "pisa: want 512x512x6 RGB9E5 zstd KTX2";
  let off = u32le s 80 and len = u32le s 88 in
  let oc = open_out_bin "pisa_l0.zst" in
  output_string oc (String.sub s off len); close_out oc;
  let code =
    Sys.command "zstd -d -f -q pisa_l0.zst -o pisa_l0.raw"
  in
  if code <> 0 then
    failwith "pisa: zstd CLI required to decode ktx2 (fail-loud)";
  let raw = read_all "pisa_l0.raw" in
  if String.length raw <> 512 * 512 * 4 * 6 then
    failwith "pisa: level0 size mismatch";
  let out = Bytes.make (512 * 512 * 3) '\000' in
  for y = 0 to 511 do
    for x = 0 to 511 do
      let i = (face * 512 * 512) + (y * 512) + x in
      let v = u32le raw (i * 4) in
      let e = (v lsr 27) land 31 in
      let scale = Float.ldexp 1.0 (e - 24) in
      let ch shift =
        let lin = float_of_int ((v lsr shift) land 511) *. scale in
        let t = lin *. exposure in
        let y' =
          t *. (2.51 *. t +. 0.03)
          /. (t *. (2.43 *. t +. 0.59) +. 0.14)
        in
        int_of_float
          (255. *. (max 0. (min 1. y')) ** (1. /. 2.2))
      in
      (* rows flipped: bob uv=true samples bottom-up *)
      let o = ((511 - y) * 512 + x) * 3 in
      Bytes.set out o (Char.chr (ch 0));
      Bytes.set out (o + 1) (Char.chr (ch 9));
      Bytes.set out (o + 2) (Char.chr (ch 18))
    done
  done;
  Png_palette.write_png_rgb8 dst 512 512 (Bytes.to_string out);
  (try Sys.remove "pisa_l0.zst" with _ -> ());
  (try Sys.remove "pisa_l0.raw" with _ -> ())

(* Single-sided UV quad GLB, scene Z-up -> glTF Y-up. *)
let write_quad path (cx, cy, cz) (ux, uy, uz) (vx, vy, vz) hu hv =
  let corner su sv =
    (cx +. (su *. hu *. ux) +. (sv *. hv *. vx),
     cy +. (su *. hu *. uy) +. (sv *. hv *. vy),
     cz +. (su *. hu *. uz) +. (sv *. hv *. vz))
  in
  let verts =
    [ (corner (-1.) (-1.), (0., 0.)); (corner 1. (-1.), (1., 0.));
      (corner 1. 1., (1., 1.)); (corner (-1.) 1., (0., 1.)) ]
  in
  let n =
    (uy *. vz -. uz *. vy, uz *. vx -. ux *. vz, ux *. vy -. uy *. vx)
  in
  let bin = Buffer.create 256 in
  let f32 v =
    let bits = Int32.bits_of_float v in
    for i = 0 to 3 do
      Buffer.add_char bin
        (Char.chr
           (Int32.to_int
              (Int32.logand
                 (Int32.shift_right_logical bits (8 * i)) 0xffl)))
    done
  in
  let u32 buf v =
    for i = 0 to 3 do
      Buffer.add_char buf (Char.chr ((v lsr (8 * i)) land 0xff))
    done
  in
  List.iter (fun ((x, y, z), _) -> f32 x; f32 z; f32 (-.y)) verts;
  List.iter
    (fun _ -> let (x, y, z) = n in f32 x; f32 z; f32 (-.y))
    verts;
  List.iter (fun (_, (u, v)) -> f32 u; f32 v) verts;
  List.iter (u32 bin) [ 0; 1; 2; 0; 2; 3 ];
  let bin_s = Buffer.contents bin in
  let name = Filename.chop_suffix path ".glb" in
  let json =
    Printf.sprintf
      "{\"asset\":{\"version\":\"2.0\"},\"scene\":0,\
       \"scenes\":[{\"nodes\":[0]}],\
       \"nodes\":[{\"name\":\"%s\",\"mesh\":0}],\
       \"meshes\":[{\"name\":\"%s\",\"primitives\":[{\"attributes\":\
       {\"POSITION\":0,\"NORMAL\":1,\"TEXCOORD_0\":2},\"indices\":3,\
       \"material\":0}]}],\
       \"materials\":[{\"pbrMetallicRoughness\":\
       {\"baseColorFactor\":[1,1,1,1],\"metallicFactor\":0,\
       \"roughnessFactor\":0.5},\"doubleSided\":true}],\
       \"accessors\":[\
       {\"bufferView\":0,\"componentType\":5126,\"count\":4,\"type\":\"VEC3\",\
       \"min\":[-16,-16,-1],\"max\":[16,16,1]},\
       {\"bufferView\":1,\"componentType\":5126,\"count\":4,\"type\":\"VEC3\"},\
       {\"bufferView\":2,\"componentType\":5126,\"count\":4,\"type\":\"VEC2\"},\
       {\"bufferView\":3,\"componentType\":5125,\"count\":6,\"type\":\"SCALAR\"}],\
       \"bufferViews\":[\
       {\"buffer\":0,\"byteOffset\":0,\"byteLength\":48,\"target\":34962},\
       {\"buffer\":0,\"byteOffset\":48,\"byteLength\":48,\"target\":34962},\
       {\"buffer\":0,\"byteOffset\":96,\"byteLength\":32,\"target\":34962},\
       {\"buffer\":0,\"byteOffset\":128,\"byteLength\":24,\"target\":34963}],\
       \"buffers\":[{\"byteLength\":152}]}"
      name name
  in
  let pad s c =
    let r = String.length s mod 4 in
    if r = 0 then s else s ^ String.make (4 - r) c
  in
  let json = pad json ' ' in
  let oc = open_out_bin path in
  let hdr = Buffer.create 64 in
  Buffer.add_string hdr "glTF"; u32 hdr 2;
  u32 hdr (12 + 8 + String.length json + 8 + String.length bin_s);
  u32 hdr (String.length json); Buffer.add_string hdr "JSON";
  output_string oc (Buffer.contents hdr);
  output_string oc json;
  let hdr2 = Buffer.create 8 in
  u32 hdr2 (String.length bin_s); Buffer.add_string hdr2 "BIN\000";
  output_string oc (Buffer.contents hdr2);
  output_string oc bin_s;
  close_out oc

let header = {|# Bevy examples/3d/ssr.rs semantic copy (MIT/Apache-2.0
# bevy), default state: deferred rendering, camera
# (-1.25,2.25,4.5)->origin fov 45, Hdr, Msaa::Off, TAA,
# ScreenSpaceReflections (min roughness 0.0..0.01, max
# 0.99..1.0, edge_fadeout 0.0..0.0) + SSAO::default,
# pisa environment/skybox 5000; model = unit cube white
# + branding/icon.png at (0,0.5,0) rotating rot_y=t;
# base = water plane scale 100, black, roughness 0.09,
# animated water-normal shader. Bevy Y-up -> bob Z-up
# (x,y,z)->(x,-z,y): camera (-1.25,-4.5,2.25)->origin,
# cube centre bob (0,0,0.5) at t=0, water top z=0.
# Approximations / blocked:
# - SSR PASS BLOCKED: bob spec 1.3.3 has no ssr/screen-
#   space-reflection parameter and the project form has
#   no ssr key; roughness ranges, edge fadeout, deferred
#   pipeline and TAA cannot be wired from examples/
#   alone. Not faked.
# - Reflection shown is REAL but path-traced: rendered
#   without --fast (--spp 2, denoise on), bob water
#   preset reflects the cube geometrically (bounces 12
#   default with water). True reflection, not screen-
#   space: off-screen content reflects too, no edge
#   fadeout. --fast would show no reflection; unused.
# - water ripple shader (octave normal map animation):
#   bob water preset stands in, ripples/anim blocked.
#   2026-12-31 asset audit B: TRUE branding/icon.png
#   (pinned+md5 fetch, never committed) texture= on cube;
#   upstream AlphaMode::Opaque, so alpha dropped in
#   derived icon_rgb.png (RGB byte-identical,
#   tools/png_palette.ml recode_rgba_rgb8) -- bob
#   texture= alpha-mask would cut faces to circles.
#   pisa env/skybox: bob world sky + area fill approx.
# - hidden model/base alternatives (helmet, capsules,
#   metallic, red plane), Feathers UI, orbit/zoom keys,
#   cube rotation: blocked/excluded, t=0 default shown.
# Redo 2026-12-30 line3: pisa sky approximated by flat
# sky-blue background (0.45,0.55,0.65:1.1), camera lower
# closer (-1,-3.4,1.3), sun 3, water darkened
# (0.02,0.05,0.08) so traced reflection reads. Icon
# texture probed and reverted then (alpha-mask);
# audit B recodes alpha away, upstream-opaque exact.
# Regenerate: (cd examples/ssr && ocaml gen.ml)
# Run (480p, 5 s video, path-traced for real reflection):
#   ocaml tools/humanoc.ml render --project examples/ssr/ssr.humanoc \
#     --out build/examples/ssr --spp 2 --size 854x480 \
#     --frames 150 --fps 30 --render ssr.gif
schema=humanoc-project/1
character_id=42
topology=bevy-ssr/1
params_hash=ssr
rig=none
camera=-1.25,-4.5,2.25:0,0,0:45
light=sun:0.4,0.5,-1:1,0.98,0.94:3
light=area:-3,-4,6:0,0,0:0.95,0.98,1:350:8,4
background=0.5,0.58,0.66:1
bounces=4
ground=false
|}

let () =
  Bevy_asset.fetch "assets/branding"
    [ ("icon.png", 15860, "45810e521ac1eee4c0c09b1d40cb7ecd") ];
  Png_palette.recode_rgba_rgb8
    (Filename.concat dir "icon.png")
    (Filename.concat dir "icon_rgb.png");
  Hb_geometry.box_bevy (Filename.concat dir "cube.glb")
    (0., 0.5, 0.) (1., 1., 1.) (0., 0., 0.);
  decode_pisa_face ~face:5 ~exposure:0.55 "pisa_negz.png";
  decode_pisa_face ~face:0 ~exposure:0.55 "pisa_posx.png";
  write_quad "backdrop.glb" (0., 48., 0.) (1., 0., 0.) (0., 0., 1.) 48. 48.;
  decode_pisa_face ~face:4 ~exposure:0.55 "pisa_posz.png";
  write_quad "backdrop_b.glb" (0., -48., 24.) (1., 0., 0.) (0., 0., 1.) 48. 72.;
  write_quad "backdrop_r.glb" (48., 0., 0.) (0., -1., 0.) (0., 0., 1.) 48. 48.;
  Hb_geometry.box_scene "water.glb" (0., 0., -0.01) (400., 400., 0.02) 45.;
  let oc = open_out (Filename.concat dir "ssr.humanoc") in
  output_string oc header;
  output_string oc
    "part=cube:cube.glb:plastic:1,1,1\n\
     texture=cube;file=icon_rgb.png;tscale=1;uv=true\n\
     part=water:water.glb:water:0.01,0.03,0.05\n\
     part=backdrop:backdrop.glb:neon:1,1,1\n\
     texture=backdrop;file=pisa_negz.png;tscale=1;uv=true\n\
     part=backdrop_r:backdrop_r.glb:neon:1,1,1\n\
     texture=backdrop_r;file=pisa_posx.png;tscale=1;uv=true\n\
     part=backdrop_b:backdrop_b.glb:neon:1,1,1\n\
     texture=backdrop_b;file=pisa_posz.png;tscale=1;uv=true\n";
  close_out oc;
  print_endline "ssr.humanoc: 2 parts"
