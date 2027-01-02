(* Bevy examples/camera/pan_orbit_camera_ortho.rs (MIT/Apache
   upstream). The subject is the real PlaneEngine/scene.gltf
   from bevyengine/bevy_asset_files (46 primitives
   Object_2..47, preset=gltf in main.rt), fetched
   pinned+verified (tools/plane_engine_asset.ml), never
   committed. No licence file found in that repo
   (docs/ASSET_AUDIT.md).
   Line5 residual redo 2026-12-31: TRUE pisa sky. Upstream
   IndependentSkybox renders the pisa DIFFUSE cubemap with a
   separate skybox camera (own FOV, copies the ortho camera
   orientation looking Bevy (-1,-1,-1)); the diffuse ktx2 is
   fetched pinned (size+md5, never committed), decoded in
   OCaml (KTX2 header + zstd supercompression via the zstd
   CLI, fail-loud if absent + RGB9E5 unpack, specular_tint /
   ssr precedent), and sampled per-pixel as that independent
   skybox camera (45 deg vertical FOV = Bevy perspective
   default the Auto skybox FOV falls back to without a
   perspective projection; bilinear cubemap filtering like
   the GPU) into pisa_sky.png (never committed), textured on
   a camera-facing quad behind the grid (neon preset, so bob
   shows it unlit like a skybox). EnvironmentMapLight IBL
   itself remains blocked: area panels in main.rt stand in.
   Run: (cd examples/pan_orbit_camera_ortho && ocaml gen.ml) *)
#use "../../tools/bevy_asset.ml";;
#use "../../tools/plane_engine_asset.ml";;
#use "../../tools/png_palette.ml";;

let read_all path =
  let ic = open_in_bin path in
  let n = in_channel_length ic in
  let s = really_input_string ic n in
  close_in ic; s

let u32le s o =
  Char.code s.[o] lor (Char.code s.[o + 1] lsl 8)
  lor (Char.code s.[o + 2] lsl 16) lor (Char.code s.[o + 3] lsl 24)

(* Decode pisa diffuse ktx2 level 0: 32x32x6 RGB9E5.
   Returns linear RGB per face texel. *)
let decode_pisa_diffuse () =
  Bevy_asset.fetch "assets/environment_maps"
    [ ("pisa_diffuse_rgb9e5_zstd.ktx2", 23417,
       "f23b88282cc264d7d81f8e16288c4e3c") ];
  let s = read_all "pisa_diffuse_rgb9e5_zstd.ktx2" in
  if String.sub s 1 3 <> "KTX" then failwith "pisa: not KTX2";
  let vk = u32le s 12 and w = u32le s 20 and h = u32le s 24 in
  let faces = u32le s 36 and scheme = u32le s 44 in
  if vk <> 123 || w <> 32 || h <> 32 || faces <> 6 || scheme <> 2
  then failwith "pisa: want 32x32x6 RGB9E5 zstd KTX2";
  let off = u32le s 80 and len = u32le s 88 in
  let oc = open_out_bin "pisa_diffuse_l0.zst" in
  output_string oc (String.sub s off len); close_out oc;
  let code =
    Sys.command "zstd -d -f -q pisa_diffuse_l0.zst -o pisa_diffuse_l0.raw"
  in
  if code <> 0 then
    failwith "pisa: zstd CLI required to decode ktx2 (fail-loud)";
  let raw = read_all "pisa_diffuse_l0.raw" in
  if String.length raw <> 32 * 32 * 4 * 6 then
    failwith "pisa: level0 size mismatch";
  (try Sys.remove "pisa_diffuse_l0.zst" with _ -> ());
  (try Sys.remove "pisa_diffuse_l0.raw" with _ -> ());
  Array.init (6 * 32 * 32) (fun i ->
      let v = u32le raw (i * 4) in
      let e = (v lsr 27) land 31 in
      let scale = Float.ldexp 1.0 (e - 24) in
      let ch shift =
        float_of_int ((v lsr shift) land 511) *. scale
      in
      (ch 0, ch 9, ch 18))

(* Bilinear cubemap sample, Bevy direction (x,y,z), standard
   GL face selection / sc-tc mapping; face order in the ktx2
   is +X,-X,+Y,-Y,+Z,-Z, rows stored top-down. *)
let sample_cube tex (x, y, z) =
  let ax = abs_float x and ay = abs_float y and az = abs_float z in
  let face, sc, tc, ma =
    if ax >= ay && ax >= az then
      if x > 0. then (0, -.z, -.y, ax) else (1, z, -.y, ax)
    else if ay >= az then
      if y > 0. then (2, x, z, ay) else (3, x, -.z, ay)
    else if z > 0. then (4, x, -.y, az)
    else (5, -.x, -.y, az)
  in
  let u = 0.5 *. (sc /. ma +. 1.) in
  let v = 0.5 *. (1. -. tc /. ma) in
  let fx = max 0. (min 30.999 (u *. 32. -. 0.5)) in
  let fy = max 0. (min 30.999 (v *. 32. -. 0.5)) in
  let x0 = int_of_float fx and y0 = int_of_float fy in
  let tx = fx -. float_of_int x0 and ty = fy -. float_of_int y0 in
  let at dx dy = tex.((face * 32 + y0 + dy) * 32 + x0 + dx) in
  let mix a b t = a +. (b -. a) *. t in
  let (r00, g00, b00) = at 0 0 and (r10, g10, b10) = at 1 0 in
  let (r01, g01, b01) = at 0 1 and (r11, g11, b11) = at 1 1 in
  ( mix (mix r00 r10 tx) (mix r01 r11 tx) ty,
    mix (mix g00 g10 tx) (mix g01 g11 tx) ty,
    mix (mix b00 b10 tx) (mix b01 b11 tx) ty )

(* Render the independent-skybox view: camera orientation
   Bevy looking (-1,-1,-1) up +Y, 45 deg vertical FOV,
   16:9. ACES tonemap + gamma, exposure tuned so the
   diffuse irradiance range (0.05..0.44 linear, probed)
   reads at skybox brightness 2500 against the engines. *)
let write_sky_png tex dst =
  let w = 640 and h = 360 in
  let out = Bytes.make (w * h * 3) '\000' in
  let inv_sqrt3 = 1. /. sqrt 3. in
  let fwd = (-.inv_sqrt3, -.inv_sqrt3, -.inv_sqrt3) in
  (* right = normalize(cross(fwd, +Y)), up = cross(right, fwd) *)
  let right = (1. /. sqrt 2., 0., -.1. /. sqrt 2.) in
  let up =
    let (rx, ry, rz) = right and (fx, fy, fz) = fwd in
    (ry *. fz -. rz *. fy, rz *. fx -. rx *. fz,
     rx *. fy -. ry *. fx)
  in
  let tan_half = tan (Float.pi /. 8.) in
  let tonemap lin =
    let t = lin *. 2.6 in
    let y =
      t *. (2.51 *. t +. 0.03)
      /. (t *. (2.43 *. t +. 0.59) +. 0.14)
    in
    (* shadow lift: diffuse face means span 0.06..0.33,
       keep the dark faces readable at skybox brightness *)
    int_of_float
      (255. *. (max 0. (min 1. y)) ** 0.8 ** (1. /. 2.2))
  in
  for py = 0 to h - 1 do
    for px = 0 to w - 1 do
      let ndc_x = (2. *. (float_of_int px +. 0.5) /. float_of_int w) -. 1. in
      let ndc_y = 1. -. (2. *. (float_of_int py +. 0.5) /. float_of_int h) in
      let sx = ndc_x *. tan_half *. (16. /. 9.) in
      let sy = ndc_y *. tan_half in
      let (fx, fy, fz) = fwd and (rx, ry, rz) = right in
      let (ux, uy, uz) = up in
      let dir =
        (fx +. sx *. rx +. sy *. ux,
         fy +. sx *. ry +. sy *. uy,
         fz +. sx *. rz +. sy *. uz)
      in
      let (r, g, b) = sample_cube tex dir in
      let o = (py * w + px) * 3 in
      Bytes.set out o (Char.chr (tonemap r));
      Bytes.set out (o + 1) (Char.chr (tonemap g));
      Bytes.set out (o + 2) (Char.chr (tonemap b))
    done
  done;
  Png_palette.write_png_rgb8 dst w h (Bytes.to_string out)

(* Oriented thin-box GLB (watertight, unlike a bare quad:
   bob verify rejects non-watertight non-gltf parts),
   scene Z-up -> glTF Y-up. Front face (c=0, normal
   w=u x v toward the camera) carries the sky UVs. *)
let write_quad path (cx, cy, cz) (ux, uy, uz) (vx, vy, vz) hu hv =
  let (wx, wy, wz) =
    (uy *. vz -. uz *. vy, uz *. vx -. ux *. vz,
     ux *. vy -. uy *. vx)
  in
  let t = 0.12 in
  let pt a b c =
    (cx +. a *. ux +. b *. vx +. c *. wx,
     cy +. a *. uy +. b *. vy +. c *. wy,
     cz +. a *. uz +. b *. vz +. c *. wz)
  in
  let uv4 = [ (0., 0.); (1., 0.); (1., 1.); (0., 1.) ] in
  let face n corners =
    (n, List.map2 (fun (a, b, c) uv -> (pt a b c, uv)) corners uv4)
  in
  let faces =
    [ face (wx, wy, wz)
        [ (-.hu, -.hv, 0.); (hu, -.hv, 0.); (hu, hv, 0.);
          (-.hu, hv, 0.) ];
      face (-.wx, -.wy, -.wz)
        [ (hu, -.hv, -.t); (-.hu, -.hv, -.t);
          (-.hu, hv, -.t); (hu, hv, -.t) ];
      face (ux, uy, uz)
        [ (hu, -.hv, -.t); (hu, hv, -.t); (hu, hv, 0.);
          (hu, -.hv, 0.) ];
      face (-.ux, -.uy, -.uz)
        [ (-.hu, -.hv, 0.); (-.hu, hv, 0.);
          (-.hu, hv, -.t); (-.hu, -.hv, -.t) ];
      face (vx, vy, vz)
        [ (-.hu, hv, 0.); (hu, hv, 0.); (hu, hv, -.t);
          (-.hu, hv, -.t) ];
      face (-.vx, -.vy, -.vz)
        [ (-.hu, -.hv, -.t); (hu, -.hv, -.t);
          (hu, -.hv, 0.); (-.hu, -.hv, 0.) ] ]
  in
  let verts =
    List.concat_map
      (fun (n, corners) ->
         List.map (fun (p, uv) -> (p, n, uv)) corners)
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
  List.iter (u32 bin)
    (List.concat_map
       (fun f ->
          let b = f * 4 in
          [ b; b + 1; b + 2; b; b + 2; b + 3 ])
       [ 0; 1; 2; 3; 4; 5 ]);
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
       \"min\":[-16,-16,-16],\"max\":[16,16,16]},\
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

let () =
  Plane_engine_asset.fetch ();
  let tex = decode_pisa_diffuse () in
  write_sky_png tex "pisa_sky.png";
  (* Camera-facing sky panel: bob camera axis (1,-1,1),
     centre 16 units behind the origin on that axis (far
     enough that engine shadows on it soften/offset),
     right=(1,1,0)/sqrt2, up=(-1,1,2)/sqrt6 (camera frame),
     half-extents covering the telephoto frame at that
     depth (frame is ~13.9x7.8 there) with margin. *)
  let s2 = 1. /. sqrt 2. and s6 = 1. /. sqrt 6. in
  let d = 16. /. sqrt 3. in
  write_quad "pisa_sky.glb" (-.d, d, -.d) (s2, s2, 0.)
    (-.s6, s6, 2. *. s6) 7.4 4.2;
  print_endline
    "pan_orbit_camera_ortho: PlaneEngine true glTF + true pisa diffuse sky ready"
