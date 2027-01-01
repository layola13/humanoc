(* Generator for examples/playcanvas_lens_flare.
   PlayCanvas camera-frame/lens-flare semantic copy
   (engine MIT). True assets, pinned fetch size+md5,
   never committed, no procedural proxy for them:
   - aerial_rocks_02_diff_1k.jpg: upstream rock diffuse,
     embedded verbatim in scene.glb (ground tiling 12,
     walls tiling 3, upstream diffuseMapTiling values).
   - 15 lens-flare shape PNGs (glow_soft .. spectrum_
     smudge): upstream shape library, embedded verbatim
     in flares.glb as emissive/alpha billboards. The
     LensFlareEffect screen-space pass itself has no
     hb_pc_post slot (registered blocked in main.rt);
     elements sit at the t=0 screen positions the
     upstream looks produce (sun axis through screen
     centre, offsets 0..2.6) facing the thumbnail
     camera, sizes calibrated to thumbnail-large.
   Scene primitives are upstream verbatim: ground box
   120x1x120, 5 rock walls/pillars, 3 lamps (pole
   cylinder + emissive bulb sphere r0.25), 2 spot masts
   with emissive fixture spheres (upstream cylinder
   fixture along the beam approximated, registered).
   Backdrop gradient plane compensates the DynamicSky
   sunset (elevation 6, azimuth 160, turbidity 4):
   peach horizon to blue zenith with baked sun glow.
   Coordinates are glTF/PlayCanvas Y-up verbatim; bob
   converts on load. Camera upstream (2,4,22) focus
   origin fov 65 far 400 (see .humanoc, bob z-up).
   Run: (cd examples/playcanvas_lens_flare && ocaml gen.ml) *)
#load "unix.cma";;

let fail fmt =
  Printf.ksprintf
    (fun msg ->
       prerr_endline ("playcanvas_lens_flare gen: " ^ msg); exit 1)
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
    Printf.printf "playcanvas_lens_flare: %s cached (size+md5 ok)\n%!" name
  else begin
    Printf.printf "playcanvas_lens_flare: fetching %s\n%!" url;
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

let add_u32 buf v =
  for i = 0 to 3 do
    Buffer.add_char buf (Char.chr ((v lsr (8 * i)) land 255))
  done

let add_f32 buf v =
  let b = Int32.bits_of_float v in
  for i = 0 to 3 do
    Buffer.add_char buf
      (Char.chr
         (Int32.to_int
            (Int32.logand (Int32.shift_right_logical b (8 * i)) 0xffl)))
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

(* ---- generic mesh GLB writer (pos/nor/uv/idx + materials
   + embedded images; textures are (sampler, image) pairs,
   sampler 0 = repeat, 1 = clamp) ---- *)
type mesh = {
  mname : string;
  pos : (float * float * float) list;
  nor : (float * float * float) list;
  uv : (float * float) list;
  idx : int list;
  material : int;
}

let write_meshes name meshes materials images textures =
  let binout = Buffer.create 65536 in
  let views = ref [] and accessors = ref [] and prims = ref [] in
  let view data =
    let off = Buffer.length binout in
    Buffer.add_buffer binout data; pad4 binout '\000';
    views := Printf.sprintf
        "{\"buffer\":0,\"byteOffset\":%d,\"byteLength\":%d}"
        off (Buffer.length data) :: !views;
    List.length !views - 1
  in
  List.iter (fun m ->
    let pb = Buffer.create 1024 and nb = Buffer.create 1024
    and ub = Buffer.create 512 and ib = Buffer.create 512 in
    List.iter (fun (x, y, z) ->
      add_f32 pb x; add_f32 pb y; add_f32 pb z) m.pos;
    List.iter (fun (x, y, z) ->
      add_f32 nb x; add_f32 nb y; add_f32 nb z) m.nor;
    List.iter (fun (u, v) -> add_f32 ub u; add_f32 ub v) m.uv;
    List.iter (add_u32 ib) m.idx;
    let (minx, miny, minz, maxx, maxy, maxz) =
      List.fold_left (fun (a, b, c, d, e, f) (x, y, z) ->
        (min a x, min b y, min c z, max d x, max e y, max f z))
        (1e9, 1e9, 1e9, -1e9, -1e9, -1e9) m.pos in
    let pv = view pb and nv = view nb and uvv = view ub
    and iv = view ib in
    let base = List.length !accessors in
    accessors := !accessors @ [
      Printf.sprintf
        "{\"bufferView\":%d,\"componentType\":5126,\"count\":%d,\
         \"type\":\"VEC3\",\"min\":[%g,%g,%g],\"max\":[%g,%g,%g]}"
        pv (List.length m.pos) minx miny minz maxx maxy maxz;
      Printf.sprintf
        "{\"bufferView\":%d,\"componentType\":5126,\"count\":%d,\
         \"type\":\"VEC3\"}" nv (List.length m.nor);
      Printf.sprintf
        "{\"bufferView\":%d,\"componentType\":5126,\"count\":%d,\
         \"type\":\"VEC2\"}" uvv (List.length m.uv);
      Printf.sprintf
        "{\"bufferView\":%d,\"componentType\":5125,\"count\":%d,\
         \"type\":\"SCALAR\"}" iv (List.length m.idx) ];
    prims := Printf.sprintf
        "{\"attributes\":{\"POSITION\":%d,\"NORMAL\":%d,\
         \"TEXCOORD_0\":%d},\"indices\":%d,\"material\":%d}"
        base (base + 1) (base + 2) (base + 3) m.material :: !prims)
    meshes;
  let prims = List.rev !prims in
  let image_views =
    List.map (fun (_mime, data) ->
      let off = Buffer.length binout in
      Buffer.add_string binout data; pad4 binout '\000';
      views := Printf.sprintf
          "{\"buffer\":0,\"byteOffset\":%d,\"byteLength\":%d}"
          off (String.length data) :: !views;
      List.length !views - 1) images in
  let images_json =
    if images = [] then "" else
      Printf.sprintf
        ",\"images\":[%s],\"textures\":[%s],\"samplers\":[\
         {\"magFilter\":9729,\"minFilter\":9987,\"wrapS\":10497,\
          \"wrapT\":10497},\
         {\"magFilter\":9729,\"minFilter\":9987,\"wrapS\":33071,\
          \"wrapT\":33071}]"
        (String.concat ","
           (List.map2 (fun (mime, _) v ->
              Printf.sprintf "{\"mimeType\":\"%s\",\"bufferView\":%d}"
                mime v) images image_views))
        (String.concat ","
           (List.map (fun (s, i) ->
              Printf.sprintf "{\"sampler\":%d,\"source\":%d}" s i)
              textures))
  in
  let nodes =
    String.concat ","
      (List.mapi (fun i m ->
         Printf.sprintf "{\"name\":\"%s\",\"mesh\":%d}" m.mname i)
         meshes) in
  let mesh_json =
    String.concat ","
      (List.map2 (fun m p ->
         Printf.sprintf "{\"name\":\"%s\",\"primitives\":[%s]}"
           m.mname p) meshes prims) in
  let json = Printf.sprintf
      "{\"asset\":{\"version\":\"2.0\",\"generator\":\
       \"humanoc playcanvas_lens_flare gen\"},\
       \"scene\":0,\"scenes\":[{\"nodes\":[%s]}],\
       \"nodes\":[%s],\"meshes\":[%s],\"materials\":[%s]%s,\
       \"accessors\":[%s],\"bufferViews\":[%s],\
       \"buffers\":[{\"byteLength\":%d}]}"
      (String.concat ","
         (List.mapi (fun i _ -> string_of_int i) meshes))
      nodes mesh_json (String.concat "," materials) images_json
      (String.concat "," !accessors)
      (String.concat "," (List.rev !views))
      (Buffer.length binout) in
  write_glb name json binout;
  Printf.printf "playcanvas_lens_flare: %s written\n%!" name

let pi = 4. *. atan 1.

(* ---- primitive geometry (upstream render primitives) ---- *)
let box name (cx, cy, cz) (sx, sy, sz) tile material =
  let hx = sx /. 2. and hy = sy /. 2. and hz = sz /. 2. in
  let faces = [
    ((0., 0., 1.), [ (-.hx, -.hy, hz); (hx, -.hy, hz);
                     (hx, hy, hz); (-.hx, hy, hz) ]);
    ((0., 0., -1.), [ (hx, -.hy, -.hz); (-.hx, -.hy, -.hz);
                      (-.hx, hy, -.hz); (hx, hy, -.hz) ]);
    ((1., 0., 0.), [ (hx, -.hy, hz); (hx, -.hy, -.hz);
                     (hx, hy, -.hz); (hx, hy, hz) ]);
    ((-1., 0., 0.), [ (-.hx, -.hy, -.hz); (-.hx, -.hy, hz);
                      (-.hx, hy, hz); (-.hx, hy, -.hz) ]);
    ((0., 1., 0.), [ (-.hx, hy, hz); (hx, hy, hz);
                     (hx, hy, -.hz); (-.hx, hy, -.hz) ]);
    ((0., -1., 0.), [ (-.hx, -.hy, -.hz); (hx, -.hy, -.hz);
                      (hx, -.hy, hz); (-.hx, -.hy, hz) ]);
  ] in
  let pos = ref [] and nor = ref [] and uv = ref [] and idx = ref [] in
  List.iteri (fun f (n, corners) ->
    List.iter (fun (x, y, z) ->
      pos := (cx +. x, cy +. y, cz +. z) :: !pos;
      nor := n :: !nor) corners;
    uv := (0., tile) :: (tile, tile) :: (tile, 0.) :: (0., 0.) :: !uv;
    let a = f * 4 in
    idx := a :: (a + 1) :: (a + 2) :: a :: (a + 2) :: (a + 3) :: !idx)
    faces;
  { mname = name; pos = List.rev !pos; nor = List.rev !nor;
    uv = List.rev !uv; idx = List.rev !idx; material }

let cylinder name (cx, cy, cz) r h material =
  let seg = 20 in
  let pos = ref [] and nor = ref [] and uv = ref [] and idx = ref [] in
  for s = 0 to seg do
    let a = 2. *. pi *. float_of_int s /. float_of_int seg in
    let (nx, nz) = (cos a, sin a) in
    pos := (cx +. r *. nx, cy -. h /. 2., cz +. r *. nz) :: !pos;
    pos := (cx +. r *. nx, cy +. h /. 2., cz +. r *. nz) :: !pos;
    nor := (nx, 0., nz) :: !nor; nor := (nx, 0., nz) :: !nor;
    let u = float_of_int s /. float_of_int seg in
    uv := (u, 1.) :: !uv; uv := (u, 0.) :: !uv
  done;
  for s = 0 to seg - 1 do
    let a = s * 2 in
    idx := a :: (a + 2) :: (a + 3) :: a :: (a + 3) :: (a + 1) :: !idx
  done;
  let base = (seg + 1) * 2 in
  pos := (cx, cy +. h /. 2., cz) :: !pos;
  nor := (0., 1., 0.) :: !nor; uv := (0.5, 0.5) :: !uv;
  for s = 0 to seg - 1 do
    idx := base :: (s * 2 + 3) :: (s * 2 + 1) :: !idx
  done;
  { mname = name; pos = List.rev !pos; nor = List.rev !nor;
    uv = List.rev !uv; idx = List.rev !idx; material }

let sphere name (cx, cy, cz) r material =
  let seg = 24 and rings = 16 in
  let pos = ref [] and nor = ref [] and uv = ref [] and idx = ref [] in
  for ring = 0 to rings do
    let phi = pi *. float_of_int ring /. float_of_int rings in
    for s = 0 to seg do
      let theta = 2. *. pi *. float_of_int s /. float_of_int seg in
      let nx = sin phi *. cos theta and ny = cos phi
      and nz = sin phi *. sin theta in
      pos := (cx +. r *. nx, cy +. r *. ny, cz +. r *. nz) :: !pos;
      nor := (nx, ny, nz) :: !nor;
      uv := (float_of_int s /. float_of_int seg,
             float_of_int ring /. float_of_int rings) :: !uv
    done
  done;
  let w = seg + 1 in
  for ring = 0 to rings - 1 do
    for s = 0 to seg - 1 do
      let a = ring * w + s in
      let b = a + 1 and c = a + w and d = a + w + 1 in
      idx := a :: c :: b :: b :: c :: d :: !idx
    done
  done;
  { mname = name; pos = List.rev !pos; nor = List.rev !nor;
    uv = List.rev !uv; idx = List.rev !idx; material }

(* ---- backdrop gradient PNG (DynamicSky compensation) ---- *)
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

let png_rgb w h px =
  let raw = Buffer.create (h * (w * 3 + 1)) in
  for y = 0 to h - 1 do
    Buffer.add_char raw '\000';
    for x = 0 to w - 1 do
      let (r, g, b) = px x y in
      let byte v =
        Char.chr (max 0 (min 255 (int_of_float (v *. 255. +. 0.5)))) in
      Buffer.add_char raw (byte r);
      Buffer.add_char raw (byte g);
      Buffer.add_char raw (byte b)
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

let clamp01 v = max 0. (min 1. v)
let smooth a b x =
  let t = clamp01 ((x -. a) /. (b -. a)) in t *. t *. (3. -. 2. *. t)
let mix3 (r1, g1, b1) (r2, g2, b2) t =
  (r1 +. (r2 -. r1) *. t, g1 +. (g2 -. g1) *. t,
   b1 +. (b2 -. b1) *. t)

(* Sunset: peach horizon (v=0.245 is y=0 on the plane),
   pink mid band, blue zenith; sun glow baked at the
   thumbnail sun position (u 0.78, v 0.40). *)
let backdrop_png () =
  let w = 1024 and h = 512 in
  png_rgb w h (fun x y ->
    let u = float_of_int x /. float_of_int w in
    let v = 1. -. float_of_int y /. float_of_int h in
    let horizon = (1.0, 0.60, 0.36) in
    let mid = (0.86, 0.54, 0.64) in
    let top = (0.22, 0.48, 0.95) in
    let c = mix3 horizon mid (smooth 0.245 0.42 v) in
    let c = mix3 c top (smooth 0.40 0.85 v) in
    let c = if v < 0.245 then mix3 (0.55, 0.42, 0.34) c
              (smooth 0.10 0.245 v) else c in
    let du = (u -. 0.78) *. 2.2 and dv = (v -. 0.40) *. 2.6 in
    let glow = exp (-. (du *. du +. dv *. dv) *. 5.) in
    mix3 c (1.0, 0.92, 0.78) (glow *. 0.7))

let backdrop_mesh =
  let (cx, cy, cz) = (0., 28., -75.) in
  let hw = 140. and hh = 55. in
  { mname = "backdrop";
    pos = [ (cx -. hw, cy -. hh, cz); (cx +. hw, cy -. hh, cz);
            (cx +. hw, cy +. hh, cz); (cx -. hw, cy +. hh, cz) ];
    nor = List.init 4 (fun _ -> (0., 0., 1.));
    uv = [ (0., 1.); (1., 1.); (1., 0.); (0., 0.) ];
    idx = [ 0; 1; 2; 0; 2; 3 ];
    material = 8 }

(* ---- scene.glb: upstream primitives + true rock texture ---- *)
let lamps = [
  ("orange", (-4., 3.5, 2.), (1., 0.6, 0.2));
  ("cyan", (4., 3., 4.), (0.3, 0.8, 1.));
  ("pink", (1., 4., -6.), (1., 0.3, 0.7));
]
let spots = [
  ("a", (-12., 7., -10.), (1., 1., 0.9));
  ("b", (14., 6., -2.), (0.6, 0.8, 1.));
]

let write_scene () =
  let meshes = [
    box "ground" (0., -0.5, 0.) (120., 1., 120.) 12. 0;
    box "wall_left" (-6., 3., -8.) (1., 6., 10.) 3. 1;
    box "wall_right" (7., 2.5, -3.) (6., 5., 1.) 3. 1;
    box "wall_back" (0., 4., -14.) (12., 8., 1.) 3. 1;
    box "pillar_right" (10., 3.5, 8.) (1.5, 7., 1.5) 3. 1;
    box "pillar_left" (-10., 2., 6.) (1.5, 4., 1.5) 3. 1;
  ] in
  let lamp_meshes =
    List.concat (List.mapi (fun i (tag, (x, y, z), _c) -> [
      cylinder ("pole_" ^ tag) (x, y *. 0.5, z) 0.075 y 2;
      sphere ("bulb_" ^ tag) (x, y, z) 0.25 (3 + i);
    ]) lamps) in
  let spot_meshes =
    List.concat (List.mapi (fun i (tag, (x, y, z), _c) -> [
      cylinder ("mast_" ^ tag) (x, y *. 0.5, z) 0.1 y 2;
      sphere ("fixture_" ^ tag) (x, y, z) 0.32 (6 + i);
    ]) spots) in
  let emissive (r, g, b) k =
    Printf.sprintf
      "{\"name\":\"emissive\",\"doubleSided\":true,\
       \"emissiveFactor\":[%g,%g,%g],\"pbrMetallicRoughness\":{\
       \"baseColorFactor\":[%g,%g,%g,1],\"metallicFactor\":0,\
       \"roughnessFactor\":0.6}}"
      (r *. k) (g *. k) (b *. k) r g b in
  let materials = [
    "{\"name\":\"rock_ground\",\"doubleSided\":true,\
     \"pbrMetallicRoughness\":{\"baseColorTexture\":{\"index\":0},\
     \"baseColorFactor\":[0.50,0.62,0.45,1],\"metallicFactor\":0,\
     \"roughnessFactor\":0.95}}";
    "{\"name\":\"rock_wall\",\"doubleSided\":true,\
     \"pbrMetallicRoughness\":{\"baseColorTexture\":{\"index\":0},\
     \"baseColorFactor\":[0.72,0.66,0.56,1],\"metallicFactor\":0,\
     \"roughnessFactor\":0.9}}";
    "{\"name\":\"pole\",\"doubleSided\":true,\
     \"pbrMetallicRoughness\":{\"baseColorFactor\":\
     [0.16,0.15,0.14,1],\"metallicFactor\":0.2,\
     \"roughnessFactor\":0.7}}";
  ] @ List.map (fun (_t, _p, c) -> emissive c 3.0) lamps
    @ List.map (fun (_t, _p, c) -> emissive c 2.0) spots
    @ [ "{\"name\":\"backdrop\",\"doubleSided\":true,\
         \"emissiveFactor\":[0.88,0.88,0.88],\
         \"emissiveTexture\":{\"index\":1},\
         \"pbrMetallicRoughness\":{\
         \"baseColorTexture\":{\"index\":1},\
         \"baseColorFactor\":[0.7,0.7,0.7,1],\"metallicFactor\":0,\
         \"roughnessFactor\":1}}" ] in
  write_meshes "scene.glb"
    (meshes @ lamp_meshes @ spot_meshes @ [ backdrop_mesh ])
    materials
    [ ("image/jpeg", read_bin "aerial_rocks_02_diff_1k.jpg");
      ("image/png", backdrop_png ()) ]
    [ (0, 0); (1, 1) ]

(* ---- flares.glb: true shape textures as billboards ---- *)
let shapes = [
  "glow_soft"; "glow_disc"; "glow_rim"; "halo";
  "iris_hexagon"; "iris_round"; "iris_pentagon";
  "iris_triangle"; "spike_6"; "burst_star"; "glint";
  "anamorphic_streak"; "anamorphic_glow";
  "spectrum_arc"; "spectrum_smudge";
]
let shape_index name =
  let rec go i = function
    | [] -> fail "unknown flare shape %s" name
    | s :: rest -> if s = name then i else go (i + 1) rest
  in go 0 shapes

(* Camera basis, upstream (2,4,22) -> origin, fov 65. *)
let cam = (2., 3.4, 18.5)
let norm (x, y, z) =
  let l = sqrt (x *. x +. y *. y +. z *. z) in
  (x /. l, y /. l, z /. l)
let fwd = norm (-2., -3.0, -18.5)
let right =
  let (fx, _fy, fz) = fwd in norm (-. fz, 0., fx)
let up2 =
  let (rx, ry, rz) = right and (fx, fy, fz) = fwd in
  (ry *. fz -. rz *. fy, rz *. fx -. rx *. fz,
   rx *. fy -. ry *. fx)
let tan_v = tan (65. *. pi /. 360.)
let tan_h = tan_v *. 16. /. 9.

let add3 (x, y, z) (a, b, c) s =
  (x +. a *. s, y +. b *. s, z +. c *. s)

(* Screen-space element: NDC (x right, y up), depth along
   forward, height as fraction of screen height. *)
let screen_center (nx, ny) depth =
  let p = add3 cam fwd depth in
  let p = add3 p right (nx *. tan_h *. depth) in
  add3 p up2 (ny *. tan_v *. depth)

let billboard name center hw hh material =
  let corner su sv =
    add3 (add3 center right (su *. hw)) up2 (sv *. hh) in
  let (fx, fy, fz) = fwd in
  { mname = name;
    pos = [ corner (-1.) (-1.); corner 1. (-1.);
            corner 1. 1.; corner (-1.) 1. ];
    nor = List.init 4 (fun _ -> (-. fx, -. fy, -. fz));
    uv = [ (0., 1.); (1., 1.); (1., 0.); (0., 0.) ];
    idx = [ 0; 1; 2; 0; 2; 3 ];
    material }

type element = {
  ename : string;
  shape : string;
  center : float * float * float;
  hw : float;
  hh : float;
  tint : float * float * float;
  alpha : float;
  strength : float;
}

let screen_el ename shape ndc depth size aspect tint alpha strength =
  let diameter = size *. 2. *. depth *. tan_v in
  { ename; shape; center = screen_center ndc depth;
    hw = diameter *. aspect /. 2.; hh = diameter /. 2.;
    tint; alpha; strength }

let world_el ename shape center diameter aspect tint alpha strength =
  { ename; shape; center;
    hw = diameter *. aspect /. 2.; hh = diameter /. 2.;
    tint; alpha; strength }

let write_flares () =
  let sun = (0.58, 0.46) in
  let ghost offset = (fst sun *. (1. -. offset),
                      snd sun *. (1. -. offset)) in
  let elements = [
    (* sun look (upstream elements, thumbnail-calibrated) *)
    screen_el "sun_glow" "glow_soft" sun 16. 0.42 1.
      (1., 0.82, 0.58) 0.55 1.6;
    screen_el "sun_burst" "burst_star" sun 16. 0.65 1.
      (1., 0.93, 0.78) 0.6 1.8;
    screen_el "sun_streak" "anamorphic_streak" sun 16. 0.07 13.
      (1., 0.88, 0.68) 0.65 1.8;
    screen_el "sun_halo" "halo" sun 16. 0.4 1.
      (1., 0.88, 0.72) 0.5 1.6;
    screen_el "ghost_hex_a" "iris_hexagon" (ghost 0.45) 10. 0.055 1.
      (0.35, 0.65, 1.) 0.28 0.9;
    screen_el "ghost_hex_b" "iris_hexagon" (ghost 0.62) 9.5 0.04 1.
      (0.35, 0.65, 1.) 0.25 0.85;
    screen_el "ghost_hex_c" "iris_hexagon" (ghost 0.80) 9. 0.03 1.
      (0.35, 0.65, 1.) 0.22 0.8;
    screen_el "ghost_arc" "spectrum_arc" (ghost 1.1) 9. 0.42 1.
      (1., 0.8, 0.6) 0.18 0.45;
    screen_el "ghost_round" "iris_round" (ghost 1.35) 8.5 0.34 1.
      (1., 0.52, 0.28) 0.16 0.4;
    screen_el "ghost_pentagon" "iris_pentagon" (ghost 1.75) 8. 0.29 1.
      (0.45, 0.95, 0.5) 0.15 0.4;
    screen_el "ghost_rim" "glow_rim" (ghost 2.2) 7.5 0.42 1.
      (1., 0.42, 0.72) 0.17 0.45;
    screen_el "ghost_smudge" "spectrum_smudge" (ghost 2.6) 7. 0.24 2.5
      (1., 0.72, 0.5) 0.15 0.4;
  ] in
  let lamp_elements =
    List.concat (List.map (fun (tag, pos, tint) -> [
      world_el ("lamp_glow_" ^ tag) "glow_disc" pos 2.2 1.
        tint 0.6 1.8;
      world_el ("lamp_spike_" ^ tag) "spike_6" pos 4.2 1.
        tint 0.55 1.6;
    ]) lamps) in
  let spot_elements =
    List.concat (List.map (fun (tag, pos, tint) -> [
      world_el ("spot_glow_" ^ tag) "anamorphic_glow" pos 2.4 2.5
        tint 0.45 1.4;
      world_el ("spot_streak_" ^ tag) "anamorphic_streak" pos 0.35 12.
        tint 0.45 1.3;
      world_el ("spot_glint_" ^ tag) "glint" pos 2.8 1.
        tint 0.35 1.2;
    ]) spots)
    @ [ screen_el "spot_ghost" "iris_triangle" (-0.5, 0.12) 9. 0.12 1.
          (0.8, 0.9, 1.) 0.06 0.25 ] in
  let elements = elements @ lamp_elements @ spot_elements in
  let meshes =
    List.mapi (fun i e ->
      billboard e.ename e.center e.hw e.hh i) elements in
  let materials =
    List.map (fun e ->
      let (r, g, b) = e.tint in
      let tex = shape_index e.shape in
      Printf.sprintf
        "{\"name\":\"flare_%s\",\"doubleSided\":true,\
         \"alphaMode\":\"BLEND\",\
         \"emissiveFactor\":[%g,%g,%g],\
         \"emissiveTexture\":{\"index\":%d},\
         \"pbrMetallicRoughness\":{\
         \"baseColorTexture\":{\"index\":%d},\
         \"baseColorFactor\":[%g,%g,%g,%g],\"metallicFactor\":0,\
         \"roughnessFactor\":1}}"
        e.ename (r *. e.strength) (g *. e.strength)
        (b *. e.strength) tex tex r g b e.alpha) elements in
  let images =
    List.map (fun s -> ("image/png", read_bin (s ^ ".png"))) shapes in
  let textures = List.mapi (fun i _ -> (1, i)) shapes in
  write_meshes "flares.glb" meshes materials images textures;
  Printf.printf "playcanvas_lens_flare: %d flare elements\n%!"
    (List.length elements)

let () =
  let base =
    "https://raw.githubusercontent.com/playcanvas/engine/main/\
     examples/assets/" in
  fetch (base ^ "textures/aerial_rocks_02_diff_1k.jpg")
    "aerial_rocks_02_diff_1k.jpg" 254462
    "1023e682694e11e0c4836d26055ec6ce";
  List.iter (fun (name, size, md5) ->
    fetch (base ^ "textures/lens-flare/" ^ name ^ ".png")
      (name ^ ".png") size md5)
    [ ("glow_soft", 22607, "5d471fa932b5bcf35a544d05d9f0f991");
      ("glow_disc", 26751, "ccaa3dc2cc4c6a8be4a2298c4e6c9ea1");
      ("glow_rim", 38197, "b2b999acf7a79ecca555ef3a9e34835c");
      ("halo", 33305, "cb1c1b48394941ce2f4bfca76f3e0c89");
      ("iris_hexagon", 32854, "bc42828401da608f1f9ba1b7a6695a91");
      ("iris_round", 39035, "7533522ebc2bea2161d0602da8b2bfec");
      ("iris_pentagon", 33568, "e42f34531ed9cb59efb20dddd3e3f128");
      ("iris_triangle", 28205, "ae5820187e60cc202841840e8b38d987");
      ("spike_6", 18349, "a58cadef72928346ff10d38e8b6d1100");
      ("burst_star", 21567, "5abcbfa1bddf9c40a4c8ca762252a999");
      ("glint", 26666, "e03c3bc21461181f5269f1b4a83e0861");
      ("anamorphic_streak", 7155, "073c34a0581d338ee46462dbd52a9a43");
      ("anamorphic_glow", 17052, "40905afe8521c6a996c9a955f7793c42");
      ("spectrum_arc", 65656, "edf357a0b879a1a0c40325fb6c0a5e53");
      ("spectrum_smudge", 16661, "9a959f0ef5b8c3f6e00efc9be03c7620") ];
  write_scene ();
  write_flares ();
  print_endline "playcanvas_lens_flare: scene/flares ready"
