(* Generator for examples/playcanvas_catapult.
   PlayCanvas demos/catapult semantic copy (engine MIT;
   catapult "Catapult" by AlexJJ CC-BY-4.0, lumberjack
   VAT model Sketchfab CC-BY, credited upstream).
   True assets, pinned fetch size+md5, never committed,
   no procedural proxy for asset geometry:
   - catapult.glb (40 nodes/3 skinned meshes/3 materials/
     7 webp, EXT_texture_webp required): copied to
     catapult_baked.glb with the "Shot" clip sampled at
     t=0 (upstream loaded pose, anim scrubbed to 0),
     vertices skinned offline (JOINTS_0/WEIGHTS_0 + IBM,
     bob load() imports neither skin nor clip), entity
     transform (pos (0,14,2), scale 0.026, yaw 180 =
     aimYaw 14 gameplay frame) baked in, webp transcoded to PNG via
     ffmpeg (true pixels, loud fail without ffmpeg),
     KHR_materials_specular dropped (bob has no axis).
   - lumberjack.vat (PVAT v1, 3068 verts/77 frames,
     Walk 0..10): decoded vertex-major quant16 texels
     (pos + octahedral normal, vat-data.mjs layout),
     5 formations x 30 (upstream GROUP_SIZE/COLUMNS/
     SPACING, CHARACTER_HEIGHT 1.8) at deterministic
     staggered valley poses (upstream spawn is
     Math.random + marching; static gameplay frame
     registered), albedo JPEG embedded verbatim as
     baseColor+emissive (upstream emissiveIntensity
     0.45 lift).
   Terrain/scenery/reticle are upstream procedural
   geometry regenerated from the example's own formulas:
   terrainHeight (ridges/hill/backdrop/fbm detail/pad)
   verbatim, vertex palette grass/rock/dry + patch
   baked into a texture (bob has no COLOR_0 axis in
   this pipeline), 520 trees/rocks merged (upstream
   Math.random replaced by seeded LCG, registered),
   predicted arc (launch pitch 32, power 43 = initial
   aim, gravity 30) + blast ring r18 + impact ring
   r2.2 + ticks as emissive tubes (WideLine has no
   bob axis). Backdrop gradient plane compensates
   DynamicSky sunset (elevation 7.5, azimuth 143).
   Camera upstream initial: pos (0,30,32) look
   (0,-4.4,-90) fov 50 far 600 (pointer-centre pose).
   CameraFrame Neutral, sharpness 0.4, bloom 0.07
   blurLevel 4, volumetric fog tint (1,0.72,0.42)
   density 0.0017 heightBase 26 falloff 0.014
   anisotropy 0.6 intensity 1.25 ambient (0.9,0.42,0.2)
   x0.04 maxDistance 340 steps 12 scale 0.5, sun
   directional shadow 2048/320 bias 0.3/0.2 PCF3
   1 cascade, DynamicSky sunIntensity 2.8.
   Run: (cd examples/playcanvas_catapult && ocaml gen.ml) *)
#load "unix.cma";;

let fail fmt =
  Printf.ksprintf
    (fun msg ->
       prerr_endline ("playcanvas_catapult gen: " ^ msg);
       exit 1)
    fmt

let md5_hex file =
  let digest = Digest.file file in
  let buf = Buffer.create 32 in
  String.iter (fun c -> Printf.bprintf buf "%02x" (Char.code c)) digest;
  Buffer.contents buf

let matches file size md5 =
  Sys.file_exists file
  && (Unix.stat file).Unix.st_size = size
  && md5_hex file = md5

let fetch url name size md5 =
  if matches name size md5 then
    Printf.printf "playcanvas_catapult: %s cached (size+md5 ok)\n%!" name
  else begin
    Printf.printf "playcanvas_catapult: fetching %s\n%!" url;
    let tmp = name ^ ".tmp" in
    let code =
      Sys.command
        (Printf.sprintf "curl -fsSL -o %s %s"
           (Filename.quote tmp) (Filename.quote url)) in
    if code <> 0 then fail "curl failed (%d) for %s" code url;
    if not (matches tmp size md5) then begin
      (try Sys.remove tmp with _ -> ());
      fail "%s size/md5 mismatch (want %d %s)" name size md5
    end;
    Sys.rename tmp name
  end

let read_bin file =
  let ic = open_in_bin file in
  let d = really_input_string ic (in_channel_length ic) in
  close_in ic; d

let write_bin file data =
  let oc = open_out_bin file in
  output_string oc data; close_out oc

let u32 s o =
  Char.code s.[o] lor (Char.code s.[o + 1] lsl 8)
  lor (Char.code s.[o + 2] lsl 16) lor (Char.code s.[o + 3] lsl 24)

let u16 s o = Char.code s.[o] lor (Char.code s.[o + 1] lsl 8)

let add_u32 buf v =
  for i = 0 to 3 do
    Buffer.add_char buf (Char.chr ((v lsr (8 * i)) land 255))
  done

let add_f32 buf v =
  let b = Int32.bits_of_float v in
  for i = 0 to 3 do
    Buffer.add_char buf
      (Char.chr (Int32.to_int
                   (Int32.logand (Int32.shift_right_logical b (8 * i))
                      255l)))
  done

let pad4 buf c =
  while Buffer.length buf mod 4 <> 0 do Buffer.add_char buf c done

let write_glb name json binout =
  let jbuf = Buffer.create (String.length json + 4) in
  Buffer.add_string jbuf json; pad4 jbuf ' ';
  pad4 binout '\000';
  let total = 12 + 8 + Buffer.length jbuf + 8 + Buffer.length binout in
  let out = Buffer.create total in
  Buffer.add_string out "glTF"; add_u32 out 2; add_u32 out total;
  add_u32 out (Buffer.length jbuf); Buffer.add_string out "JSON";
  Buffer.add_buffer out jbuf;
  add_u32 out (Buffer.length binout); Buffer.add_string out "BIN\000";
  Buffer.add_buffer out binout;
  write_bin name (Buffer.contents out)

(* ---- PNG encoder (stored zlib, RGB) ---- *)
let crc_table =
  Array.init 256 (fun n ->
    let c = ref n in
    for _ = 1 to 8 do
      c := if !c land 1 <> 0 then 0xEDB88320 lxor (!c lsr 1)
           else !c lsr 1
    done; !c)

let crc32 s =
  let c = ref 0xFFFFFFFF in
  String.iter
    (fun ch ->
       c := crc_table.((!c lxor Char.code ch) land 255)
            lxor (!c lsr 8))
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

let be32 v =
  String.init 4 (fun i -> Char.chr ((v lsr (24 - 8 * i)) land 255))

let png_chunk typ data =
  be32 (String.length data) ^ typ ^ data
  ^ be32 (crc32 (typ ^ data))

let png_rgb w h pixel =
  let raw = Buffer.create (h * (w * 3 + 1)) in
  for y = 0 to h - 1 do
    Buffer.add_char raw '\000';
    for x = 0 to w - 1 do
      let (r, g, b) = pixel x y in
      Buffer.add_char raw (Char.chr (max 0 (min 255 r)));
      Buffer.add_char raw (Char.chr (max 0 (min 255 g)));
      Buffer.add_char raw (Char.chr (max 0 (min 255 b)))
    done
  done;
  let raw = Buffer.contents raw in
  let z = Buffer.create (String.length raw + 64) in
  Buffer.add_string z "\120\001";
  let rec blocks off =
    let len = min 65535 (String.length raw - off) in
    let last = off + len = String.length raw in
    Buffer.add_char z (if last then '\001' else '\000');
    Buffer.add_char z (Char.chr (len land 255));
    Buffer.add_char z (Char.chr (len lsr 8));
    Buffer.add_char z (Char.chr (lnot len land 255));
    Buffer.add_char z (Char.chr (lnot (len lsr 8) land 255));
    Buffer.add_substring z raw off len;
    if not last then blocks (off + len)
  in
  blocks 0;
  Buffer.add_string z (be32 (adler32 raw));
  "\137PNG\r\n\026\n"
  ^ png_chunk "IHDR" (be32 w ^ be32 h ^ "\008\002\000\000\000")
  ^ png_chunk "IDAT" (Buffer.contents z)
  ^ png_chunk "IEND" ""

(* ---- generic single-node part GLB ---- *)
type part = {
  pname : string;
  pos : (float * float * float) list;
  norm : (float * float * float) list;
  uv : (float * float) list; (* [] = none *)
  idx : int list;
  material : string; (* JSON, may reference texture 0 *)
  image : (string * string) option; (* mime, bytes *)
}

let write_part file p =
  let binout = Buffer.create 65536 in
  let view fill =
    let off = Buffer.length binout in
    fill (); pad4 binout '\000';
    (off, Buffer.length binout - off) in
  let (po, pl) = view (fun () ->
    List.iter (fun (x, y, z) ->
      add_f32 binout x; add_f32 binout y; add_f32 binout z) p.pos) in
  let (no, nl) = view (fun () ->
    List.iter (fun (x, y, z) ->
      add_f32 binout x; add_f32 binout y; add_f32 binout z) p.norm) in
  let (uo, ul) =
    if p.uv = [] then (0, 0)
    else view (fun () ->
      List.iter (fun (u, v) -> add_f32 binout u; add_f32 binout v) p.uv) in
  let (io, il) = view (fun () -> List.iter (add_u32 binout) p.idx) in
  let (imgo, imgl) =
    match p.image with
    | None -> (0, 0)
    | Some (_, bytes) ->
      let off = Buffer.length binout in
      Buffer.add_string binout bytes; pad4 binout '\000';
      (off, String.length bytes) in
  let (minx, miny, minz, maxx, maxy, maxz) =
    List.fold_left (fun (a, b, c, d, e, f) (x, y, z) ->
      (min a x, min b y, min c z, max d x, max e y, max f z))
      (1e9, 1e9, 1e9, -1e9, -1e9, -1e9) p.pos in
  let nv = List.length p.pos and ni = List.length p.idx in
  let attrs =
    if p.uv = [] then "\"POSITION\":0,\"NORMAL\":1"
    else "\"POSITION\":0,\"NORMAL\":1,\"TEXCOORD_0\":2" in
  let idx_acc = if p.uv = [] then 2 else 3 in
  let tex_json =
    match p.image with
    | None -> ""
    | Some (mime, _) ->
      Printf.sprintf
        ",\"images\":[{\"mimeType\":\"%s\",\"bufferView\":%d}],\
         \"textures\":[{\"sampler\":0,\"source\":0}],\
         \"samplers\":[{\"magFilter\":9729,\"minFilter\":9987,\
         \"wrapS\":33071,\"wrapT\":33071}]"
        mime (idx_acc + 1) in
  let views =
    [ Printf.sprintf "{\"buffer\":0,\"byteOffset\":%d,\"byteLength\":%d}" po pl;
      Printf.sprintf "{\"buffer\":0,\"byteOffset\":%d,\"byteLength\":%d}" no nl ]
    @ (if p.uv = [] then []
       else [ Printf.sprintf
                "{\"buffer\":0,\"byteOffset\":%d,\"byteLength\":%d}" uo ul ])
    @ [ Printf.sprintf "{\"buffer\":0,\"byteOffset\":%d,\"byteLength\":%d}" io il ]
    @ (match p.image with
       | None -> []
       | Some _ ->
         [ Printf.sprintf
             "{\"buffer\":0,\"byteOffset\":%d,\"byteLength\":%d}" imgo imgl ]) in
  let json = Printf.sprintf
      "{\"asset\":{\"version\":\"2.0\",\"generator\":\
       \"humanoc playcanvas_catapult gen\"},\
       \"scene\":0,\"scenes\":[{\"nodes\":[0]}],\
       \"nodes\":[{\"name\":\"%s\",\"mesh\":0}],\
       \"meshes\":[{\"name\":\"%s\",\"primitives\":[{\
       \"attributes\":{%s},\"indices\":%d,\"material\":0}]}],\
       \"materials\":[%s]%s,\
       \"accessors\":[\
       {\"bufferView\":0,\"componentType\":5126,\"count\":%d,\
       \"type\":\"VEC3\",\"min\":[%g,%g,%g],\"max\":[%g,%g,%g]},\
       {\"bufferView\":1,\"componentType\":5126,\"count\":%d,\
       \"type\":\"VEC3\"}%s,\
       {\"bufferView\":%d,\"componentType\":5125,\"count\":%d,\
       \"type\":\"SCALAR\"}],\
       \"bufferViews\":[%s],\
       \"buffers\":[{\"byteLength\":%d}]}"
      p.pname p.pname attrs idx_acc p.material tex_json
      nv minx miny minz maxx maxy maxz nv
      (if p.uv = [] then ""
       else Printf.sprintf
           ",{\"bufferView\":2,\"componentType\":5126,\"count\":%d,\
            \"type\":\"VEC2\"}" nv)
      idx_acc ni (String.concat "," views) (Buffer.length binout) in
  write_glb file json binout;
  Printf.printf "playcanvas_catapult: %s written (%d verts, %d tris)\n%!"
    file nv (ni / 3)

let srgb_lin v =
  let c = float_of_int v /. 255. in
  if c <= 0.04045 then c /. 12.92
  else ((c +. 0.055) /. 1.055) ** 2.4

let matte_mat name (r, g, b) roughness =
  Printf.sprintf
    "{\"name\":\"%s\",\"doubleSided\":true,\
     \"pbrMetallicRoughness\":{\"baseColorFactor\":[%g,%g,%g,1],\
     \"metallicFactor\":0,\"roughnessFactor\":%g}}"
    name (srgb_lin r) (srgb_lin g) (srgb_lin b) roughness

(* ---- upstream terrain formula (verbatim) ---- *)
let clamp v lo hi = max lo (min hi v)
let lerp a b t = a +. (b -. a) *. t

let smooth_ramp e0 e1 x =
  let t = clamp ((x -. e0) /. (e1 -. e0)) 0. 1. in
  t *. t *. (3. -. 2. *. t)

let hash2 x y =
  let n = sin (x *. 127.1 +. y *. 311.7) *. 43758.5453 in
  n -. floor n

let value_noise x y =
  let xi = floor x and yi = floor y in
  let xf = x -. xi and yf = y -. yi in
  let u = xf *. xf *. (3. -. 2. *. xf) in
  let v = yf *. yf *. (3. -. 2. *. yf) in
  let a = hash2 xi yi and b = hash2 (xi +. 1.) yi in
  let c = hash2 xi (yi +. 1.) and d = hash2 (xi +. 1.) (yi +. 1.) in
  (a *. (1. -. u) +. b *. u) *. (1. -. v)
  +. (c *. (1. -. u) +. d *. u) *. v

let fbm x y octaves =
  let sum = ref 0. and norm = ref 0. in
  let amp = ref 0.5 and freq = ref 1. in
  for _ = 1 to octaves do
    sum := !sum +. !amp *. value_noise (x *. !freq) (y *. !freq);
    norm := !norm +. !amp;
    amp := !amp *. 0.5;
    freq := !freq *. 2.03
  done;
  (!sum /. !norm) *. 2. -. 1.

let plateau_y = 14.
let valley_half = 78.

let terrain_height x z =
  let side = abs_float x in
  let ridges = smooth_ramp valley_half 180. side *. 70. in
  let hill = smooth_ramp (-95.) 0. z *. plateau_y in
  let backdrop = smooth_ramp (-165.) (-240.) z *. 64. in
  let roughness =
    1.2 +. 11. *. smooth_ramp valley_half 160. side
    +. 7. *. smooth_ramp (-140.) (-230.) z in
  let detail = fbm (x *. 0.011) (z *. 0.011) 4 *. roughness in
  let height = ridges +. hill +. backdrop +. detail in
  let pad =
    1. -. smooth_ramp 7. 15. (sqrt (x *. x +. (z -. 4.) *. (z -. 4.))) in
  lerp height plateau_y pad

let terrain_color x z =
  let e = 1.5 in
  let hx = terrain_height (x +. e) z -. terrain_height (x -. e) z in
  let hz = terrain_height x (z +. e) -. terrain_height x (z -. e) in
  let ny = 1. /. sqrt (1. +. (hx /. (2. *. e)) ** 2.
                        +. (hz /. (2. *. e)) ** 2.) in
  let y = terrain_height x z in
  let steep = clamp (1. -. ny) 0. 1. in
  let rock_mix = smooth_ramp 0.12 0.45 steep in
  let dry_mix = smooth_ramp 18. 52. y *. (1. -. rock_mix) in
  let patch =
    1. +. 0.16 *. fbm (x *. 0.05) (z *. 0.05) 2
    +. 0.08 *. fbm (x *. 0.31) (z *. 0.31) 2 in
  let grass = [| 66.; 78.; 44. |] in
  let rock = [| 88.; 80.; 70. |] in
  let dry = [| 124.; 102.; 68. |] in
  Array.init 3 (fun c ->
    int_of_float
      (clamp (lerp (lerp grass.(c) rock.(c) rock_mix) dry.(c) dry_mix
              *. patch) 0. 255.))

(* Terrain as 12 palette buckets: bob load() part path
   reads baseColorFactor, not baseColorTexture (probed:
   textured terrain/backdrop render white), so upstream
   vertex palette is quantized per triangle centroid
   into factor-colour parts (sky_band precedent). *)
let terrain_palette =
  [| (58, 72, 40); (52, 66, 36); (56, 72, 38); (72, 86, 46);
     (88, 92, 52); (100, 96, 58); (110, 96, 64);
     (70, 64, 56); (88, 80, 70); (104, 96, 84);
     (118, 102, 72); (126, 112, 84) |]

let write_terrain () =
  let seg_x = 232 and seg_z = 170 in
  let min_x = -215. and max_x = 215. in
  let min_z = -250. and max_z = 60. in
  let grid =
    Array.init (seg_z + 1) (fun iz ->
      Array.init (seg_x + 1) (fun ix ->
        let x = min_x +. (max_x -. min_x) *. float ix /. float seg_x in
        let z = min_z +. (max_z -. min_z) *. float iz /. float seg_z in
        (x, terrain_height x z, z))) in
  let buckets =
    Array.init 12 (fun _ -> (ref [], ref [], ref [], ref 0)) in
  let add_tri bucket (ax, ay, az) (bx, by, bz) (cx, cy, cz) =
    let (pos, norm, idx, count) = buckets.(bucket) in
    let ux = bx -. ax and uy = by -. ay and uz = bz -. az in
    let vx = cx -. ax and vy = cy -. ay and vz = cz -. az in
    let nx = uy *. vz -. uz *. vy in
    let ny = uz *. vx -. ux *. vz in
    let nz = ux *. vy -. uy *. vx in
    let l = sqrt (nx *. nx +. ny *. ny +. nz *. nz) in
    let n =
      if l = 0. then (0., 1., 0.) else (nx /. l, ny /. l, nz /. l) in
    pos := (cx, cy, cz) :: (bx, by, bz) :: (ax, ay, az) :: !pos;
    norm := n :: n :: n :: !norm;
    idx := (!count + 2) :: (!count + 1) :: !count :: !idx;
    count := !count + 3 in
  let bucket_of x z =
    let c = terrain_color x z in
    let best = ref 0 and best_d = ref max_int in
    Array.iteri (fun i (r, g, b) ->
      let d = (c.(0) - r) * (c.(0) - r)
              + (c.(1) - g) * (c.(1) - g)
              + (c.(2) - b) * (c.(2) - b) in
      if d < !best_d then begin best_d := d; best := i end)
      terrain_palette;
    !best in
  for iz = 0 to seg_z - 1 do
    for ix = 0 to seg_x - 1 do
      let a = grid.(iz).(ix) and b = grid.(iz).(ix + 1) in
      let c = grid.(iz + 1).(ix) and d = grid.(iz + 1).(ix + 1) in
      let (ax, _, az) = a and (dx, _, dz) = d in
      let bucket = bucket_of ((ax +. dx) /. 2.) ((az +. dz) /. 2.) in
      add_tri bucket a c b;
      add_tri bucket b c d
    done
  done;
  Array.iteri (fun i (pos, norm, idx, _) ->
    let name = Printf.sprintf "terrain%d" i in
    write_part (name ^ ".glb")
      { pname = name;
        pos = List.rev !pos; norm = List.rev !norm; uv = [];
        idx = List.rev !idx;
        material = matte_mat name terrain_palette.(i) 0.75;
        image = None }) buckets

(* ---- scenery: 520 trees/rocks, seeded LCG for
   upstream Math.random (registered) ---- *)
let rng_state = ref 4242
let rand () =
  rng_state := (!rng_state * 1664525 + 1013904223) land 0x7fffffff;
  float_of_int !rng_state /. 2147483648.

type builder = {
  mutable bpos : (float * float * float) list;
  mutable bnorm : (float * float * float) list;
  mutable bidx : int list;
  mutable bcount : int;
}

let new_builder () = { bpos = []; bnorm = []; bidx = []; bcount = 0 }

let add_tri b (ax, ay, az) (bx, by, bz) (cx, cy, cz) =
  let ux = bx -. ax and uy = by -. ay and uz = bz -. az in
  let vx = cx -. ax and vy = cy -. ay and vz = cz -. az in
  let nx = uy *. vz -. uz *. vy in
  let ny = uz *. vx -. ux *. vz in
  let nz = ux *. vy -. uy *. vx in
  let l = sqrt (nx *. nx +. ny *. ny +. nz *. nz) in
  let n = if l = 0. then (0., 1., 0.) else (nx /. l, ny /. l, nz /. l) in
  b.bpos <- (cx, cy, cz) :: (bx, by, bz) :: (ax, ay, az) :: b.bpos;
  b.bnorm <- n :: n :: n :: b.bnorm;
  b.bidx <- (b.bcount + 2) :: (b.bcount + 1) :: b.bcount :: b.bidx;
  b.bcount <- b.bcount + 3

let rot_y yaw (x, y, z) =
  let c = cos yaw and s = sin yaw in
  (x *. c +. z *. s, y, -. x *. s +. z *. c)

let add_cone b cx cy cz radius height yaw =
  let seg = 8 in
  let apex = (cx, cy +. height /. 2., cz) in
  let ring i =
    let a = float i /. float seg *. 2. *. Float.pi in
    let (x, y, z) =
      rot_y yaw (radius *. cos a, -. height /. 2., radius *. sin a) in
    (cx +. x, cy +. y, cz +. z) in
  for i = 0 to seg - 1 do
    add_tri b apex (ring (i + 1)) (ring i);
    add_tri b (cx, cy -. height /. 2., cz) (ring i) (ring (i + 1))
  done

let add_cylinder b cx cy cz radius height yaw =
  let seg = 6 in
  let ring i dy =
    let a = float i /. float seg *. 2. *. Float.pi in
    let (x, y, z) = rot_y yaw (radius *. cos a, dy, radius *. sin a) in
    (cx +. x, cy +. y, cz +. z) in
  for i = 0 to seg - 1 do
    let a0 = ring i (-. height /. 2.) and a1 = ring (i + 1) (-. height /. 2.) in
    let b0 = ring i (height /. 2.) and b1 = ring (i + 1) (height /. 2.) in
    add_tri b a0 b1 b0;
    add_tri b a0 a1 b1
  done

let add_rock b cx cy cz sx sy sz yaw =
  let lat = 5 and lon = 7 in
  let pt i j =
    let phi = float i /. float lat *. Float.pi in
    let theta = float j /. float lon *. 2. *. Float.pi in
    let (x, y, z) =
      rot_y yaw
        (0.5 *. sx *. sin phi *. cos theta,
         0.5 *. sy *. cos phi,
         0.5 *. sz *. sin phi *. sin theta) in
    (cx +. x, cy +. y, cz +. z) in
  for i = 0 to lat - 1 do
    for j = 0 to lon - 1 do
      add_tri b (pt i j) (pt (i + 1) (j + 1)) (pt (i + 1) j);
      add_tri b (pt i j) (pt i (j + 1)) (pt (i + 1) (j + 1))
    done
  done

let write_builder file name mat b =
  write_part file
    { pname = name;
      pos = List.rev b.bpos; norm = List.rev b.bnorm; uv = [];
      idx = List.rev b.bidx; material = mat; image = None }

let write_scenery () =
  let foliage = new_builder () in
  let trunk = new_builder () in
  let rocks = new_builder () in
  for i = 0 to 519 do
    let side = if rand () < 0.5 then -1. else 1. in
    let up = rand () *. rand () in
    let x = side *. (valley_half +. 2. +. up *. 95.) in
    let z = -250. +. 10. +. rand () *. 290. in
    if i mod 7 = 0 then begin
      let size = 2.5 +. rand () *. 6. in
      add_rock rocks x (terrain_height x z -. size *. 0.2) z
        size (size *. (0.5 +. rand () *. 0.4))
        (size *. (0.7 +. rand () *. 0.5)) (rand () *. 2. *. Float.pi)
    end else begin
      let height = 16. +. rand () *. 21. in
      let ground = terrain_height x z in
      let yaw = rand () *. 2. *. Float.pi in
      add_cylinder trunk x (ground +. height *. 0.2) z
        (height *. 0.035) (height *. 0.45) yaw;
      for k = 0 to 1 do
        let radius = height *. (0.34 -. float k *. 0.1) in
        add_cone foliage x (ground +. height *. (0.44 +. float k *. 0.26)) z
          radius (height *. 0.5) yaw
      done
    end
  done;
  write_builder "foliage.glb" "foliage"
    (matte_mat "foliage" (38, 62, 34) 0.9) foliage;
  write_builder "trunk.glb" "trunk"
    (matte_mat "trunk" (48, 34, 24) 0.8) trunk;
  write_builder "rocks.glb" "rocks"
    (matte_mat "rocks" (74, 68, 60) 0.8) rocks

(* ---- reticle: predicted arc + rings + ticks ---- *)
let add_tube b (ax, ay, az) (bx, by, bz) radius =
  let dx = bx -. ax and dy = by -. ay and dz = bz -. az in
  let l = sqrt (dx *. dx +. dy *. dy +. dz *. dz) in
  if l > 0. then begin
    let (dx, dy, dz) = (dx /. l, dy /. l, dz /. l) in
    (* two perpendiculars *)
    let (ux, uy, uz) =
      if abs_float dy < 0.9 then
        let n = sqrt (dz *. dz +. dx *. dx) in
        (dz /. n, 0., -. dx /. n)
      else (1., 0., 0.) in
    let vx = dy *. uz -. dz *. uy in
    let vy = dz *. ux -. dx *. uz in
    let vz = dx *. uy -. dy *. ux in
    let seg = 6 in
    let pt (cx, cy, cz) i =
      let a = float i /. float seg *. 2. *. Float.pi in
      let ca = cos a *. radius and sa = sin a *. radius in
      (cx +. ux *. ca +. vx *. sa,
       cy +. uy *. ca +. vy *. sa,
       cz +. uz *. ca +. vz *. sa) in
    for i = 0 to seg - 1 do
      let a0 = pt (ax, ay, az) i and a1 = pt (ax, ay, az) (i + 1) in
      let b0 = pt (bx, by, bz) i and b1 = pt (bx, by, bz) (i + 1) in
      add_tri b a0 b1 b0;
      add_tri b a0 a1 b1
    done
  end

let write_reticle () =
  let b = new_builder () in
  (* gameplay aim: aimYaw 14, power 43, pitch 32,
     gravity 30 (thumbnail reticle right of centre) *)
  let pitch = 32. *. Float.pi /. 180. in
  let power = 43. in
  let yaw = (180. -. 14.) *. Float.pi /. 180. in
  let vx = sin yaw *. cos pitch *. power in
  let vy0 = sin pitch *. power in
  let vz = cos yaw *. cos pitch *. power in
  let x0 = 0.3 *. sin yaw and y0 = plateau_y +. 3.7 in
  let z0 = 2. +. 0.3 *. cos yaw in
  let step = 0.07 in
  let pts = ref [ (x0, y0, z0) ] in
  let x = ref x0 and y = ref y0 and z = ref z0 and vy = ref vy0 in
  let landed = ref false in
  for _ = 1 to 119 do
    if not !landed then begin
      let nx = !x +. vx *. step in
      let ny = !y +. !vy *. step -. 0.5 *. 30. *. step *. step in
      let nz = !z +. vz *. step in
      let above = !y -. terrain_height !x !z in
      let below = ny -. terrain_height nx nz in
      if below <= 0. then begin
        let t = above /. max 0.001 (above -. below) in
        pts := (lerp !x nx t, lerp !y ny t, lerp !z nz t) :: !pts;
        landed := true
      end else begin
        x := nx; y := ny; z := nz;
        vy := !vy -. 30. *. step;
        pts := (!x, !y, !z) :: !pts
      end
    end
  done;
  let pts = List.rev !pts in
  (* dashes: dashLength 9 gapLength 7 along arc *)
  let rec dashes acc_len = function
    | a :: (b_ :: _ as rest) ->
      let (ax, ay, az) = a and (bx, by, bz) = b_ in
      let seg_len =
        sqrt ((bx -. ax) ** 2. +. (by -. ay) ** 2. +. (bz -. az) ** 2.) in
      if mod_float acc_len 16. < 9. then add_tube b a b_ 0.16;
      dashes (acc_len +. seg_len) rest
    | _ -> ()
  in
  dashes 0. pts;
  let (ix, _, iz) = List.hd (List.rev pts) in
  Printf.printf "playcanvas_catapult: arc impact (%.1f, %.1f)\n%!" ix iz;
  let ring radius tube_r =
    let n = 64 in
    let pt i =
      let a = float i /. float n *. 2. *. Float.pi in
      let x = ix +. cos a *. radius and z = iz +. sin a *. radius in
      (x, terrain_height x z +. 0.3, z) in
    for i = 0 to n - 1 do add_tube b (pt i) (pt (i + 1)) tube_r done
  in
  ring 18. 0.22;
  ring 2.2 0.18;
  for k = 0 to 3 do
    let a = float k /. 4. *. 2. *. Float.pi +. Float.pi *. 0.25 in
    let pt r =
      let x = ix +. cos a *. r and z = iz +. sin a *. r in
      (x, terrain_height x z +. 0.3, z) in
    add_tube b (pt (18. *. 0.86)) (pt (18. *. 1.14)) 0.22
  done;
  write_builder "reticle.glb" "reticle"
    "{\"name\":\"reticle\",\"doubleSided\":true,\
     \"emissiveFactor\":[0.7,2.0,0.9],\
     \"pbrMetallicRoughness\":{\"baseColorFactor\":[0.35,1,0.45,1],\
     \"metallicFactor\":0,\"roughnessFactor\":0.5}}"
    b

(* ---- backdrop: DynamicSky sunset compensation as
   12 emissive factor bands + sun glow disc (bob part
   path ignores textures, probed) ---- *)
let write_backdrop () =
  let z = -262. in
  let band_color t =
    (* t 0 bottom .. 1 top *)
    let low = (0.42, 0.24, 0.15) in
    let mid = (0.94, 0.52, 0.26) in
    let top = (0.94, 0.80, 0.62) in
    let (a, b, u) =
      if t < 0.45 then (low, mid, t /. 0.45)
      else (mid, top, (t -. 0.45) /. 0.55) in
    let (r1, g1, b1) = a and (r2, g2, b2) = b in
    (lerp r1 r2 u, lerp g1 g2 u, lerp b1 b2 u) in
  for i = 0 to 11 do
    let y0 = -12. +. float i *. (202. /. 12.) in
    let y1 = -12. +. float (i + 1) *. (202. /. 12.) in
    let (r, g, b) = band_color ((float i +. 0.5) /. 12.) in
    let name = Printf.sprintf "sky%d" i in
    write_part (name ^ ".glb")
      { pname = name;
        pos = [ (-340., y0, z); (340., y0, z);
                (340., y1, z); (-340., y1, z) ];
        norm = [ (0., 0., 1.); (0., 0., 1.);
                 (0., 0., 1.); (0., 0., 1.) ];
        uv = [];
        idx = [ 0; 1; 2; 0; 2; 3 ];
        material = Printf.sprintf
            "{\"name\":\"%s\",\"doubleSided\":true,\
             \"emissiveFactor\":[%g,%g,%g],\
             \"pbrMetallicRoughness\":{\
             \"baseColorFactor\":[%g,%g,%g,1],\
             \"metallicFactor\":0,\"roughnessFactor\":1}}"
            name r g b r g b;
        image = None }
  done;
  (* sun glow disc, right of centre near horizon *)
  let cx = 190. and cy = 70. and radius = 70. in
  let seg = 24 in
  let pos = ref [ (cx, cy, z +. 1.) ] in
  for i = 0 to seg do
    let a = float i /. float seg *. 2. *. Float.pi in
    pos := (cx +. radius *. cos a, cy +. radius *. sin a, z +. 1.)
           :: !pos
  done;
  let pos = List.rev !pos in
  let idx = ref [] in
  for i = 1 to seg do idx := (i + 1) :: i :: 0 :: !idx done;
  write_part "sunglow.glb"
    { pname = "sunglow";
      pos;
      norm = List.map (fun _ -> (0., 0., 1.)) pos;
      uv = [];
      idx = List.rev !idx;
      material =
        "{\"name\":\"sunglow\",\"doubleSided\":true,\
         \"emissiveFactor\":[1.0,0.72,0.42],\
         \"pbrMetallicRoughness\":{\
         \"baseColorFactor\":[1.0,0.72,0.42,1],\
         \"metallicFactor\":0,\"roughnessFactor\":1}}";
      image = None }

(* ---- crowd: VAT decode, 5 formations x 30 ---- *)
let oct_decode px py =
  let (x, y) = (px, py) in
  let z = 1. -. abs_float x -. abs_float y in
  let (x, y) =
    if z < 0. then
      ((1. -. abs_float y) *. (if x >= 0. then 1. else -1.),
       (1. -. abs_float x) *. (if y >= 0. then 1. else -1.))
    else (x, y) in
  let l = sqrt (x *. x +. y *. y +. z *. z) in
  (x /. l, y /. l, z /. l)

let write_crowd () =
  let d = read_bin "lumberjack.vat" in
  (if String.sub d 0 4 <> "PVAT" then fail "lumberjack.vat bad magic");
  let jl = u32 d 12 in
  let header = String.sub d 20 jl in
  let contains sub =
    let n = String.length header and ls = String.length sub in
    let found = ref false in
    for i = 0 to n - ls do
      if String.sub header i ls = sub then found := true
    done; !found in
  (if not (contains "\"vertexCount\":3068"
          && contains "\"frameCount\":77"
          && contains "\"name\":\"Walk\"") then
    fail "lumberjack.vat census drift");
  let bin = 20 + jl + 8 in
  let vcount = 3068 and fcount = 77 in
  let minx = -0.5237096128017855 and miny = 0. in
  let minz = -0.505603442017686 in
  let sx = 0.5237096128017855 and sy = 0.5 in
  let sz = 0.505603442017686 in
  let vert v frame =
    let o = bin + (v * fcount + frame) * 8 in
    let q k = float_of_int (u16 d (o + k * 2)) /. 65535. in
    let pos =
      (minx +. q 0 *. sx *. 2.,
       miny +. q 1 *. sy *. 2.,
       minz +. q 2 *. sz *. 2.) in
    let packed = u16 d (o + 6) in
    let norm =
      oct_decode
        (float_of_int (packed land 255) /. 255. *. 2. -. 1.)
        (float_of_int (packed lsr 8) /. 255. *. 2. -. 1.) in
    (pos, norm) in
  let idx_off = bin + 1900544 in
  let indices =
    List.init 4614 (fun i -> u16 d (idx_off + i * 2)) in
  let uv_off = bin + 1909772 in
  let f32 o = Int32.float_of_bits (Int32.of_int (u32 d o)) in
  let uvs =
    List.init vcount (fun i ->
      (f32 (uv_off + i * 8), f32 (uv_off + i * 8 + 4))) in
  let albedo = String.sub d (bin + 1934316) 267332 in
  (if String.sub albedo 0 2 <> "\255\216" then
     fail "lumberjack albedo not JPEG");
  (* formations: deterministic staggered poses *)
  let groups =
    [ (-40., -64.); (20., -80.); (-10., -98.);
      (44., -58.); (-58., -90.) ] in
  let pos = ref [] and norm = ref [] and uv = ref [] in
  let idx = ref [] and base = ref 0 in
  let () = List.iteri (fun gi (gx, gz) ->
    for i = 0 to 29 do
      let col = i mod 6 and row = i / 6 in
      let cx = gx +. (float col -. 2.5) *. 2.4 in
      let cz = gz +. (float row -. 2.) *. 2.4 in
      let ground = terrain_height cx cz in
      let frame = (gi * 7 + i * 3) mod 10 in
      let scale = 1.8 *. (0.92 +. rand () *. 0.16) in
      for v = 0 to vcount - 1 do
        let ((x, y, z), (nx, ny, nz)) = vert v frame in
        (* marching +z toward the catapult *)
        pos := (cx +. x *. scale, ground +. y *. scale,
                cz +. z *. scale) :: !pos;
        norm := (nx, ny, nz) :: !norm
      done;
      uv := List.rev_append uvs !uv;
      List.iter (fun ix -> idx := (!base + ix) :: !idx) indices;
      base := !base + vcount
    done) groups in
  write_part "crowd.glb"
    { pname = "crowd";
      pos = List.rev !pos; norm = List.rev !norm; uv = List.rev !uv;
      idx = List.rev !idx;
      material =
        "{\"name\":\"crowd\",\"doubleSided\":true,\
         \"emissiveFactor\":[0.32,0.17,0.15],\
         \"emissiveTexture\":{\"index\":0},\
         \"pbrMetallicRoughness\":{\"baseColorFactor\":[0.72,0.42,0.38,1],\"baseColorTexture\":{\"index\":0},\
         \"metallicFactor\":0,\"roughnessFactor\":0.7}}";
      image = Some ("image/jpeg", albedo) };;

#use "bake_catapult.ml";;

let () =
  fetch
    "https://raw.githubusercontent.com/playcanvas/engine/main/examples/assets/models/catapult.glb"
    "catapult.glb" 4233364 "2cac2308010dc1ba1052ef110f55edf8";
  fetch
    "https://raw.githubusercontent.com/playcanvas/engine/main/examples/assets/vat/lumberjack.vat"
    "lumberjack.vat" 2202456 "ea3330f87a388adb77641a85c0267744";
  write_terrain ();
  write_scenery ();
  write_crowd ();
  write_reticle ();
  write_backdrop ();
  bake_catapult ();
  print_endline "playcanvas_catapult: assets ready"
