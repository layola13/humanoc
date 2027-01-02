(* Bevy examples/3d/specular_tint.rs -> GLB parts (MIT/Apache
   upstream). Semantics copied: Sphere::default (r=0.5)
   uv(32,18) at origin, base_color BLACK, reflectance 1.0,
   specular_tint hsva(hue=0,1,1) = pure red, metallic 0,
   perceptual_roughness 0; camera bevy (-2,0,3.5)->origin
   fov 45 (default), Hdr, pisa Skybox brightness 3000 +
   EnvironmentMapLight intensity 25000, ambient black 0.
   Bevy y-up -> bob z-up: (x,y,z)->(x,-z,y), camera scene
   (-2,-3.5,0). This script also writes specular_tint.humanoc
   (bloom_3d precedent).
   Line7 residual redo 2026-12-31: TRUE pisa face. The
   upstream pisa_specular_rgb9e5_zstd.ktx2 is fetched pinned
   (size+md5, never committed), level-0 negz cubemap face
   (the face the upstream camera looks into) is decoded in
   OCaml (KTX2 header + zstd supercompression via the zstd
   CLI, fail-loud if absent + RGB9E5 unpack + ACES tonemap)
   to pisa_negz.png (never committed) and textured on a
   32x32 panel at bob y=16 -- the cubemap face plane, so
   the fov-45 frame crops the face as upstream (skybox
   precedent). Replaces the procedural facade stand-in.
   Approximations / blocked:
   - SPECULAR TINT ITSELF: project form is preset+colour only,
     no reflectance/specular_tint fields (blocked, not
     faked). Red-tinted bob chrome sphere + neon env strips
     for its reflections; mechanism differs, read is same.
   - True cubemap sampling / env-map IBL blocked: single
     negz face panel + area panels stand in (registered).
   - SOLID/MAP radio UI + AlphaNoise map mode excluded/
     blocked; static SOLID hue=0 snapshot.
   Parts are GLB via hb_geometry; run cwd = this directory:
     (cd examples/specular_tint && ocaml gen.ml) *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/bevy_asset.ml";;
#use "../../tools/png_palette.ml";;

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

(* UV quad GLB as a thin watertight slab (line4 Action
   fix, run 256: open backdrop quad failed bob
   verify-check "part is not watertight"): front face
   unchanged (same corners/UV), extruded 0.05 backwards
   along -n; back/side UVs collapse to (0,0), hidden
   behind the opaque front. Scene Z-up -> glTF Y-up. *)
let write_quad path (cx, cy, cz) (ux, uy, uz) (vx, vy, vz) hu hv =
  let n =
    (uy *. vz -. uz *. vy, uz *. vx -. ux *. vz, ux *. vy -. uy *. vx)
  in
  let (nx, ny, nz) = n in
  let corner su sv back =
    let d = if back then -0.05 else 0. in
    (cx +. (su *. hu *. ux) +. (sv *. hv *. vx) +. (d *. nx),
     cy +. (su *. hu *. uy) +. (sv *. hv *. vy) +. (d *. ny),
     cz +. (su *. hu *. uz) +. (sv *. hv *. vz) +. (d *. nz))
  in
  let neg (x, y, z) = (-.x, -.y, -.z) in
  let u = (ux, uy, uz) and v = (vx, vy, vz) in
  let faces =
    [ (n, [ (-1., -1., false, (0., 0.)); (1., -1., false, (1., 0.));
            (1., 1., false, (1., 1.)); (-1., 1., false, (0., 1.)) ]);
      (neg n,
       [ (-1., -1., true, (0., 0.)); (-1., 1., true, (0., 0.));
         (1., 1., true, (0., 0.)); (1., -1., true, (0., 0.)) ]);
      (neg v,
       [ (-1., -1., false, (0., 0.)); (-1., -1., true, (0., 0.));
         (1., -1., true, (0., 0.)); (1., -1., false, (0., 0.)) ]);
      (u, [ (1., -1., false, (0., 0.)); (1., -1., true, (0., 0.));
            (1., 1., true, (0., 0.)); (1., 1., false, (0., 0.)) ]);
      (v, [ (1., 1., false, (0., 0.)); (1., 1., true, (0., 0.));
            (-1., 1., true, (0., 0.)); (-1., 1., false, (0., 0.)) ]);
      (neg u,
       [ (-1., 1., false, (0., 0.)); (-1., 1., true, (0., 0.));
         (-1., -1., true, (0., 0.)); (-1., -1., false, (0., 0.)) ]) ]
  in
  let verts =
    List.concat_map
      (fun (fn, quad) ->
         List.map
           (fun (su, sv, back, uv) -> (corner su sv back, fn, uv))
           quad)
      faces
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
  List.iter (fun ((x, y, z), _, _) -> f32 x; f32 z; f32 (-.y)) verts;
  List.iter
    (fun (_, (x, y, z), _) -> f32 x; f32 z; f32 (-.y))
    verts;
  List.iter (fun (_, _, (u, v)) -> f32 u; f32 v) verts;
  List.iter
    (fun f ->
       let b = 4 * f in
       List.iter (u32 bin) [ b; b + 1; b + 2; b; b + 2; b + 3 ])
    [ 0; 1; 2; 3; 4; 5 ];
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
       {\"bufferView\":0,\"componentType\":5126,\"count\":24,\"type\":\"VEC3\",\
       \"min\":[-48,-48,-48.1],\"max\":[48.1,48,48]},\
       {\"bufferView\":1,\"componentType\":5126,\"count\":24,\"type\":\"VEC3\"},\
       {\"bufferView\":2,\"componentType\":5126,\"count\":24,\"type\":\"VEC2\"},\
       {\"bufferView\":3,\"componentType\":5125,\"count\":36,\"type\":\"SCALAR\"}],\
       \"bufferViews\":[\
       {\"buffer\":0,\"byteOffset\":0,\"byteLength\":288,\"target\":34962},\
       {\"buffer\":0,\"byteOffset\":288,\"byteLength\":288,\"target\":34962},\
       {\"buffer\":0,\"byteOffset\":576,\"byteLength\":192,\"target\":34962},\
       {\"buffer\":0,\"byteOffset\":768,\"byteLength\":144,\"target\":34963}],\
       \"buffers\":[{\"byteLength\":912}]}"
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

let header = {|
# Bevy examples/3d/specular_tint.rs semantic copy (MIT/Apache
# bevy): r=0.5 uv(32,18) sphere, base BLACK, reflectance 1,
# specular_tint hsva(0,1,1)=red, metallic 0, roughness 0;
# camera bevy (-2,0,3.5)->origin fov 45, Hdr, pisa skybox
# 3000 + EnvironmentMapLight 25000, ambient black.
# Bevy Y-up -> bob Z-up: (x,y,z)->(x,-z,y), camera (-2,-3.5,0).
# Line7 residual redo 2026-12-31: TRUE pisa negz face decoded
# from pinned pisa_specular ktx2 (size+md5, never committed)
# in gen.ml, textured on cubemap-face panel at y=16.
# Approximations / blocked (preset+colour project form):
# - specular_tint/reflectance fields: BLOCKED. Red chrome
#   sphere + neon env strips; mechanism differs, read same.
# - True cubemap/IBL blocked: single negz face + area panels.
# - SOLID/MAP UI excluded; static hue=0 snapshot.
# Regenerate: (cd examples/specular_tint && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/specular_tint/specular_tint.humanoc \
#     --out build/examples/specular_tint --fast --size 854x480 \
#     --frames 150 --fps 30 --render specular_tint.gif
schema=humanoc-project/1
character_id=17
topology=bevy-specular-tint/1
params_hash=specular_tint
rig=none
camera=-2,-3.5,0:0,0,0:45
light=area:-2,-5,3:0,0,0:1,0.98,0.94:500:6,4
light=area:4,-2,1:0,0,0:0.92,0.95,1:260:5,3
exposure=0.3
part=tint_sphere:tint_sphere.glb:chrome:1,0.08,0.08
mat=tint_sphere;emissive=0.6,0.03,0.03;emission=0.4
part=backdrop:backdrop.glb:neon:1,1,1
texture=backdrop;file=pisa_negz.png;tscale=1;uv=true
part=backdrop_r:backdrop_r.glb:neon:1,1,1
texture=backdrop_r;file=pisa_posx.png;tscale=1;uv=true
part=env_strip_top:env_strip_top.glb:neon:1,0.98,0.94
part=env_strip_left:env_strip_left.glb:neon:0.85,0.9,1
part=env_strip_right:env_strip_right.glb:neon:1,0.85,0.65
part=env_strip_front:env_strip_front.glb:neon:0.95,0.95,0.95
|}

let () =
  decode_pisa_face ~face:5 ~exposure:0.55 "pisa_negz.png";
  decode_pisa_face ~face:0 ~exposure:0.55 "pisa_posx.png";
  Hb_geometry.sphere_scene "tint_sphere.glb" (0., 0., 0.) 0.5 32 18;
  (* Cubemap negz face plane: bevy z=-16 -> bob y=16,
     32x32, u=+x, v=+z(bob up). *)
  write_quad "backdrop.glb" (0., 48., 0.) (1., 0., 0.) (0., 0., 1.)
    48. 48.;
  (* posx face plane bevy x=16 -> bob x=16, u=-y, v=+z: the
     right frustum edge crosses into this face upstream. *)
  write_quad "backdrop_r.glb" (48., 0., 0.) (0., -1., 0.) (0., 0., 1.)
    48. 48.;
  Hb_geometry.box_scene "env_strip_top.glb" (0., -0.6, 2.4) (4.5, 0.06, 0.4) 0.;
  Hb_geometry.box_scene "env_strip_left.glb" (-2.8, -0.4, 0.2) (0.06, 0.4, 3.2) 0.;
  Hb_geometry.box_scene "env_strip_right.glb" (4.5, -3.5, -0.4) (0.06, 0.4, 2.6) 0.;
  Hb_geometry.box_scene "env_strip_front.glb" (-0.4, -4.6, 1.4) (3.6, 0.06, 0.35) 0.;
  let oc = open_out "specular_tint.humanoc" in
  output_string oc (String.sub header 1 (String.length header - 1));
  close_out oc;
  print_endline "specular_tint: true pisa negz backdrop + 6 glb parts"
