(* Generator for examples/playcanvas_villa_sales.
   PlayCanvas demos/villa-sales semantic copy (engine
   MIT; capture SAINT GERMAIN - POMPERTUZAT by
   Stephane Agullo, CC BY-NC 4.0, credited upstream).
   True asset, pinned fetch size+md5, never committed:
   saint-germain-villas.sog (SOG v2, 500000 splats)
   decoded here per gsplat-sog-data.js: means 16-bit
   log dequantize sign*(exp(|n|)-1), scales exp of
   codebook, sh0 colour 0.5+code*SH_C0 + alpha byte,
   entity euler (180,0,0) flip (x,-y,-z). Every 8th
   splat with alpha>0.3 inside the plot bounds is
   drawn as a camera-facing billboard quad sized by
   its largest scale axis (subsample + billboard
   registered compensation: bob has no GSplat
   rasterizer; shN view-dependent bands not decoded).
   Colour rides a generated 4096-entry palette
   texture (4 bits/channel) as emissive+base texture.
   Villa overlay skins from upstream CAPTURE rects
   (9 villas, available 2/4/6/7/9 mint, sold grey,
   offset 0.4) as translucent emissive walls/roofs;
   depth-tolerance skin shader + sales UI/HUD blocked
   /excluded (2D). Camera upstream (-75.89,40.83,-20)
   focus (-7.25,3,-0.75) fov 38 near 0.5 far 500,
   clear (0.006,0.01,0.008), TONEMAP_LINEAR.
   WebP planes decoded via ffmpeg (loud fail without),
   .sog unzipped via unzip (loud fail without).
   Run: (cd examples/playcanvas_villa_sales
         && ocaml gen.ml) *)
#load "unix.cma";;

let fail fmt =
  Printf.ksprintf
    (fun msg ->
       prerr_endline ("playcanvas_villa_sales gen: " ^ msg);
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
    Printf.printf "playcanvas_villa_sales: %s cached (size+md5 ok)\n%!" name
  else begin
    Printf.printf "playcanvas_villa_sales: fetching %s\n%!" url;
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
       \"humanoc playcanvas_villa_sales gen\"},\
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
  Printf.printf "playcanvas_villa_sales: %s written (%d verts, %d tris)\n%!"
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


(* ---- minimal JSON parse + serialize (GLB JSON chunk) ---- *)
type json = Null | Bool of bool | Num of float | Str of string
  | Arr of json list | Obj of (string * json) list

let parse_json s =
  let n = String.length s and i = ref 0 in
  let ws () =
    while !i < n
          && (s.[!i] = ' ' || s.[!i] = '\n' || s.[!i] = '\r'
              || s.[!i] = '\t')
    do incr i done in
  let rec value () =
    ws ();
    if !i >= n then fail "json: unexpected end";
    match s.[!i] with
    | '{' ->
      incr i; ws ();
      if s.[!i] = '}' then (incr i; Obj [])
      else
        let rec go acc =
          ws (); let k = string_ () in ws ();
          if s.[!i] <> ':' then fail "json: expected :";
          incr i;
          let v = value () in ws ();
          match s.[!i] with
          | ',' -> incr i; go ((k, v) :: acc)
          | '}' -> incr i; Obj (List.rev ((k, v) :: acc))
          | _ -> fail "json: expected , or }"
        in go []
    | '[' ->
      incr i; ws ();
      if s.[!i] = ']' then (incr i; Arr [])
      else
        let rec go acc =
          let v = value () in ws ();
          match s.[!i] with
          | ',' -> incr i; go (v :: acc)
          | ']' -> incr i; Arr (List.rev (v :: acc))
          | _ -> fail "json: expected , or ]"
        in go []
    | '"' -> Str (string_ ())
    | 't' -> i := !i + 4; Bool true
    | 'f' -> i := !i + 5; Bool false
    | 'n' -> i := !i + 4; Null
    | _ ->
      let j = ref !i in
      while !j < n
            && (match s.[!j] with
                | '0' .. '9' | '-' | '+' | '.' | 'e' | 'E' -> true
                | _ -> false)
      do incr j done;
      if !j = !i then fail "json: bad value at %d" !i;
      let v = float_of_string (String.sub s !i (!j - !i)) in
      i := !j; Num v
  and string_ () =
    if s.[!i] <> '"' then fail "json: expected string";
    incr i;
    let buf = Buffer.create 32 in
    while s.[!i] <> '"' do
      if s.[!i] = '\\' then begin
        incr i;
        (match s.[!i] with
         | 'n' -> Buffer.add_char buf '\n'
         | 't' -> Buffer.add_char buf '\t'
         | 'r' -> Buffer.add_char buf '\r'
         | 'u' ->
           let hex = String.sub s (!i + 1) 4 in
           i := !i + 4;
           let code = int_of_string ("0x" ^ hex) in
           if code < 128 then Buffer.add_char buf (Char.chr code)
           else if code < 2048 then begin
             Buffer.add_char buf (Char.chr (0xc0 lor (code lsr 6)));
             Buffer.add_char buf
               (Char.chr (0x80 lor (code land 0x3f)))
           end else begin
             Buffer.add_char buf (Char.chr (0xe0 lor (code lsr 12)));
             Buffer.add_char buf
               (Char.chr (0x80 lor ((code lsr 6) land 0x3f)));
             Buffer.add_char buf
               (Char.chr (0x80 lor (code land 0x3f)))
           end
         | c -> Buffer.add_char buf c);
        incr i
      end else begin
        Buffer.add_char buf s.[!i]; incr i
      end
    done;
    incr i; Buffer.contents buf
  in value ()

let rec json_to_string buf = function
  | Null -> Buffer.add_string buf "null"
  | Bool b -> Buffer.add_string buf (if b then "true" else "false")
  | Num v ->
    if v = floor v && abs_float v < 1e15 then
      Printf.bprintf buf "%d" (int_of_float v)
    else Printf.bprintf buf "%.17g" v
  | Str s ->
    Buffer.add_char buf '"';
    String.iter (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | c when Char.code c < 32 ->
        Printf.bprintf buf "\\u%04x" (Char.code c)
      | c -> Buffer.add_char buf c) s;
    Buffer.add_char buf '"'
  | Arr l ->
    Buffer.add_char buf '[';
    List.iteri (fun k v ->
      if k > 0 then Buffer.add_char buf ',';
      json_to_string buf v) l;
    Buffer.add_char buf ']'
  | Obj fields ->
    Buffer.add_char buf '{';
    List.iteri (fun k (key, v) ->
      if k > 0 then Buffer.add_char buf ',';
      json_to_string buf (Str key);
      Buffer.add_char buf ':';
      json_to_string buf v) fields;
    Buffer.add_char buf '}'

let field j k =
  match j with
  | Obj fields -> (try List.assoc k fields with Not_found -> Null)
  | _ -> Null

let as_arr = function Arr l -> l | _ -> []
let as_num = function Num v -> v | _ -> 0.
let as_int j = int_of_float (as_num j)
let as_str = function Str s -> s | _ -> ""

let drop_fields keys = function
  | Obj fields ->
    Obj (List.filter (fun (k, _) -> not (List.mem k keys)) fields)
  | j -> j

let set_field key v = function
  | Obj fields ->
    Obj ((key, v)
         :: List.filter (fun (k, _) -> k <> key) fields)
  | j -> j

(* ---- 4x4 column-major matrices ---- *)
let mat_mul a b =
  Array.init 16 (fun i ->
    let col = i / 4 and row = i mod 4 in
    a.(row) *. b.(col * 4) +. a.(4 + row) *. b.(col * 4 + 1)
    +. a.(8 + row) *. b.(col * 4 + 2)
    +. a.(12 + row) *. b.(col * 4 + 3))

(* ---- builders with uv ---- *)
type builder = {
  mutable bpos : (float * float * float) list;
  mutable bnorm : (float * float * float) list;
  mutable buv : (float * float) list;
  mutable bidx : int list;
  mutable bcount : int;
}
let new_builder () =
  { bpos = []; bnorm = []; buv = []; bidx = []; bcount = 0 }
let add_quad_uv b (ax, ay, az) (bx, by, bz) (cx, cy, cz)
    (dx, dy, dz) (u, v) =
  let ux = bx -. ax and uy = by -. ay and uz = bz -. az in
  let vx = dx -. ax and vy = dy -. ay and vz = dz -. az in
  let nx = uy *. vz -. uz *. vy in
  let ny = uz *. vx -. ux *. vz in
  let nz = ux *. vy -. uy *. vx in
  let l = sqrt (nx *. nx +. ny *. ny +. nz *. nz) in
  let n = if l = 0. then (0., 1., 0.)
          else (nx /. l, ny /. l, nz /. l) in
  b.bpos <- (dx, dy, dz) :: (cx, cy, cz) :: (bx, by, bz)
            :: (ax, ay, az) :: b.bpos;
  b.bnorm <- n :: n :: n :: n :: b.bnorm;
  b.buv <- (u, v) :: (u, v) :: (u, v) :: (u, v) :: b.buv;
  let a = b.bcount in
  b.bidx <- (a + 3) :: (a + 2) :: a :: (a + 2) :: (a + 1) :: a
            :: b.bidx;
  b.bcount <- a + 4
let add_tri_uv b a bb c (u, v) =
  add_quad_uv b a bb c c (u, v)

(* RGBA PNG (stored zlib) for overlay alpha *)
let png_rgba w h pixel =
  let raw = Buffer.create (h * (w * 4 + 1)) in
  for y = 0 to h - 1 do
    Buffer.add_char raw '\000';
    for x = 0 to w - 1 do
      let (r, g, bb, a) = pixel x y in
      List.iter (fun v ->
        Buffer.add_char raw (Char.chr (max 0 (min 255 v))))
        [ r; g; bb; a ]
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
  ^ png_chunk "IHDR" (be32 w ^ be32 h ^ "\008\006\000\000\000")
  ^ png_chunk "IDAT" (Buffer.contents z)
  ^ png_chunk "IEND" ""

let run cmd =
  let code = Sys.command cmd in
  if code <> 0 then fail "command failed (%d): %s" code cmd

(* ---- SOG decode ---- *)
let sh_c0 = 0.28209479177387814
let cam = (-75.89, 40.83, -20.0)
let focus = (-7.25, 3.0, -0.75)

let write_splats () =
  run "rm -rf sog_tmp && mkdir sog_tmp && unzip -o -q saint-germain-villas.sog -d sog_tmp";
  List.iter (fun name ->
    run (Printf.sprintf
      "ffmpeg -y -v error -i sog_tmp/%s.webp -f rawvideo -pix_fmt rgba sog_tmp/%s.raw"
      name name))
    [ "means_l"; "means_u"; "scales"; "sh0" ];
  let meta = parse_json (read_bin "sog_tmp/meta.json") in
  let count = as_int (field meta "count") in
  if count <> 500000 then fail "splat count drift %d" count;
  let means = field meta "means" in
  let mins = Array.of_list (List.map as_num (as_arr (field means "mins"))) in
  let maxs = Array.of_list (List.map as_num (as_arr (field means "maxs"))) in
  let scale_book = Array.of_list
      (List.map as_num (as_arr (field (field meta "scales") "codebook"))) in
  let sh0_book = Array.of_list
      (List.map as_num (as_arr (field (field meta "sh0") "codebook"))) in
  let ml = read_bin "sog_tmp/means_l.raw" in
  let mu = read_bin "sog_tmp/means_u.raw" in
  let sc = read_bin "sog_tmp/scales.raw" in
  let sh = read_bin "sog_tmp/sh0.raw" in
  (* camera-facing billboard basis *)
  let (cx, cy, cz) = cam and (fx, fy, fz) = focus in
  let fwd = (fx -. cx, fy -. cy, fz -. cz) in
  let fl = let (a, b, c) = fwd in sqrt (a *. a +. b *. b +. c *. c) in
  let (fxn, fyn, fzn) =
    let (a, b, c) = fwd in (a /. fl, b /. fl, c /. fl) in
  (* right = fwd x up(0,1,0) normalized; up2 = right x fwd *)
  let (rx, ry, rz) =
    let a = (fzn *. 0. -. fyn *. 0., fzn *. 1. -. fxn *. 0.) in
    ignore a;
    let x = fyn *. 0. -. fzn *. 1. in
    let y = fzn *. 0. -. fxn *. 0. in
    let z = fxn *. 1. -. fyn *. 0. in
    let l = sqrt (x *. x +. y *. y +. z *. z) in
    (x /. l, y /. l, z /. l) in
  let (ux, uy, uz) =
    (ry *. fzn -. rz *. fyn, rz *. fxn -. rx *. fzn,
     rx *. fyn -. ry *. fxn) in
  let b = new_builder () in
  let kept = ref 0 in
  let byte s i = Char.code s.[i] in
  let i = ref 0 in
  while !i < count do
    let o = !i * 4 in
    let alpha = float_of_int (byte sh (o + 3)) /. 255. in
    if alpha > 0.3 then begin
      let coord k =
        let n = lerp mins.(k) maxs.(k)
            (float_of_int ((byte mu (o + k) lsl 8)
                           + byte ml (o + k)) /. 65535.) in
        (if n < 0. then -1. else 1.) *. (exp (abs_float n) -. 1.) in
      (* entity euler (180,0,0): (x,-y,-z) *)
      let x = coord 0 and y = -. coord 1 and z = -. coord 2 in
      if x > -48. && x < 34. && y > -3. && y < 28.
         && z > -42. && z < 42. then begin
        let smax = max (exp scale_book.(byte sc o))
            (max (exp scale_book.(byte sc (o + 1)))
               (exp scale_book.(byte sc (o + 2)))) in
        let half = clamp (smax *. 1.35 *. (0.55 +. alpha *. 0.65))
            0.05 0.55 in
        let col k =
          clamp (0.5 +. sh0_book.(byte sh (o + k)) *. sh_c0) 0. 1. in
        let q v = int_of_float (v *. 15.99) in
        let idx = (q (col 0) lsl 8) lor (q (col 1) lsl 4)
                  lor q (col 2) in
        let u = (float_of_int (idx mod 256) +. 0.5) /. 256. in
        let v = (float_of_int (idx / 256) +. 0.5) /. 16. in
        let corner sr su =
          (x +. (rx *. sr +. ux *. su) *. half,
           y +. (ry *. sr +. uy *. su) *. half,
           z +. (rz *. sr +. uz *. su) *. half) in
        add_quad_uv b (corner (-1.) (-1.)) (corner 1. (-1.))
          (corner 1. 1.) (corner (-1.) 1.) (u, v);
        incr kept
      end
    end;
    i := !i + 6
  done;
  Printf.printf "playcanvas_villa_sales: splats kept %d of %d (stride 6)\n%!"
    !kept count;
  let palette = png_rgb 256 16 (fun x y ->
    let idx = y * 256 + x in
    let r = (idx lsr 8) land 15 and g = (idx lsr 4) land 15
    and bb = idx land 15 in
    (r * 17, g * 17, bb * 17)) in
  let mat = Printf.sprintf
      "{\"name\":\"splats\",\"doubleSided\":true,\
       \"emissiveFactor\":[1,1,1],\"emissiveTexture\":{\"index\":0},\
       \"pbrMetallicRoughness\":{\"baseColorFactor\":[1,1,1,1],\
       \"baseColorTexture\":{\"index\":0},\"metallicFactor\":0,\
       \"roughnessFactor\":1}}" in
  write_part "splats.glb"
    { pname = "splats"; pos = List.rev b.bpos;
      norm = List.rev b.bnorm; uv = List.rev b.buv;
      idx = List.rev b.bidx; material = mat;
      image = Some ("image/png", palette) }

(* ---- villa overlay skins (CAPTURE rects verbatim) ---- *)
let villas =
  [ (1, [ (-31.7, -22.0, -28.0, -20.3, 4.4, 1.4);
          (-22.0, -16.3, -28.0, -22.0, 1.5, 0.9) ]);
    (2, [ (-16.1, -6.7, -28.0, -20.3, 4.4, 1.4) ]);
    (3, [ (5.3, 15.0, -24.3, -16.8, 4.4, 1.4);
          (2.2, 5.3, -24.3, -18.0, 1.5, 0.9) ]);
    (4, [ (5.9, 15.5, -12.5, -5.0, 4.4, 1.4);
          (8.1, 14.0, -5.0, -1.7, 1.6, 0.9) ]);
    (5, [ (5.9, 17.2, 0.7, 8.3, 4.4, 1.4);
          (8.1, 14.0, 8.3, 11.3, 1.6, 0.9) ]);
    (6, [ (5.9, 15.5, 19.0, 26.5, 4.4, 1.4);
          (8.1, 14.0, 16.0, 19.0, 1.6, 0.9) ]);
    (7, [ (-17.8, -8.1, -11.3, -3.7, 4.4, 1.4);
          (-8.1, -5.1, -7.8, -2.3, 1.5, 0.9) ]);
    (8, [ (-15.8, -4.6, 3.3, 11.0, 4.4, 1.4);
          (-12.7, -6.8, 0.1, 3.3, 1.6, 0.9) ]);
    (9, [ (-15.8, -4.6, 16.9, 24.5, 4.4, 1.4);
          (-12.7, -6.8, 13.6, 16.9, 1.6, 0.9) ]) ]
let available = [ 2; 4; 6; 7; 9 ]
let ground_y = 1.6

let write_overlay () =
  let avail = new_builder () and sold = new_builder () in
  List.iter (fun (num, rects) ->
    let b = if List.mem num available then avail else sold in
    List.iter (fun (x0, x1, z0, z1, eaves, rise) ->
      let o = 0.4 in
      let (x0, x1, z0, z1) = (x0 -. o, x1 +. o, z0 -. o, z1 +. o) in
      let y0 = ground_y and y1 = eaves +. ground_y +. 0.7 in
      let yr = y1 +. rise in
      let zm = (z0 +. z1) /. 2. in
      (* walls *)
      add_quad_uv b (x0, y0, z0) (x1, y0, z0) (x1, y1, z0)
        (x0, y1, z0) (0.5, 0.5);
      add_quad_uv b (x1, y0, z1) (x0, y0, z1) (x0, y1, z1)
        (x1, y1, z1) (0.5, 0.5);
      add_quad_uv b (x0, y0, z1) (x0, y0, z0) (x0, y1, z0)
        (x0, y1, z1) (0.5, 0.5);
      add_quad_uv b (x1, y0, z0) (x1, y0, z1) (x1, y1, z1)
        (x1, y1, z0) (0.5, 0.5);
      (* gable-x roof slopes + ends *)
      add_quad_uv b (x0, y1, z0) (x1, y1, z0) (x1, yr, zm)
        (x0, yr, zm) (0.5, 0.5);
      add_quad_uv b (x1, y1, z1) (x0, y1, z1) (x0, yr, zm)
        (x1, yr, zm) (0.5, 0.5);
      add_tri_uv b (x0, y1, z1) (x0, y1, z0) (x0, yr, zm) (0.5, 0.5);
      add_tri_uv b (x1, y1, z0) (x1, y1, z1) (x1, yr, zm) (0.5, 0.5))
      rects) villas;
  let write name color alpha b =
    let (r, g, bb) = color in
    let img = png_rgba 4 4 (fun _ _ -> (r, g, bb, alpha)) in
    let mat = Printf.sprintf
        "{\"name\":\"%s\",\"doubleSided\":true,\
         \"alphaMode\":\"BLEND\",\"emissiveFactor\":[%g,%g,%g],\
         \"emissiveTexture\":{\"index\":0},\
         \"pbrMetallicRoughness\":{\"baseColorFactor\":[1,1,1,1],\
         \"baseColorTexture\":{\"index\":0},\"metallicFactor\":0,\
         \"roughnessFactor\":1}}"
        name (srgb_lin r *. 0.85) (srgb_lin g *. 0.85)
        (srgb_lin bb *. 0.85) in
    write_part (name ^ ".glb")
      { pname = name; pos = List.rev b.bpos;
        norm = List.rev b.bnorm; uv = List.rev b.buv;
        idx = List.rev b.bidx; material = mat;
        image = Some ("image/png", img) } in
  write "overlay_available" (64, 230, 178) 175 avail;
  write "overlay_sold" (168, 174, 184) 95 sold

let () =
  fetch
    "https://raw.githubusercontent.com/playcanvas/engine/main/examples/assets/splats/saint-germain-villas.sog"
    "saint-germain-villas.sog" 8713109
    "c4564e07fa70e3ae0f1be2f5c9f0d98a";
  write_splats ();
  write_overlay ();
  print_endline "playcanvas_villa_sales: parts ready"
