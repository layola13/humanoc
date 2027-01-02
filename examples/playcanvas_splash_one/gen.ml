(* Generator for examples/playcanvas_splash_one.
   PlayCanvas demos/splash-one semantic copy (engine
   MIT; terrain textures Poly Haven CC0 credited
   upstream, not fetched: colour buckets stand in for
   the per-pixel layer shader, registered).
   True asset, pinned fetch size+md5, never committed:
   experimental-fighter.glb (67 meshes/nodes, 7
   materials, 3 jpeg, no extensions) baked with the
   chase-frame entity transform (jet at (0,720,0)
   nose -z, slight bank) into jet_baked.glb, node
   transforms removed, materials verbatim.
   Terrain: upstream _rawHeight formula verbatim
   (seeded gradient noise imul hash, continent/hills/
   ridged mountains/massifs/ring, COMBAT_RADIUS 8192,
   MASSIF_SIZE 5600 HEIGHT 0.8 CLEARANCE 2000) at a
   fixed seed + heading (upstream mission seed/heading
   are Math.random; fixed frame registered), sampled
   on a 140x135 grid over x[-7000,7000] z[-11000,2500]
   (upstream 640x640 exponential grid to 40km
   truncated, registered), palette buckets for the
   shader's field/forest/rock/scree/sand colours.
   Water plane y=0 (upstream depth-aware water shader
   blocked), cloud ellipsoids + sky gradient bands
   compensate DynamicSky volumetric clouds/sky
   (blocked), contrail ribbons + nav-light glows are
   upstream effects primitives. Camera chase frame:
   23m behind, 5.2m above jet, fov 60 (upstream
   CAMERA_DISTANCE/HEIGHT/FOV), sun elevation 30
   (upstream initial), CameraFrame ACES sharpness
   0.25 bloom 0.025 blurLevel 7 vignette 0.25.
   Run: (cd examples/playcanvas_splash_one
         && ocaml gen.ml) *)
#load "unix.cma";;

let fail fmt =
  Printf.ksprintf
    (fun msg ->
       prerr_endline ("playcanvas_splash_one gen: " ^ msg);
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
    Printf.printf "playcanvas_splash_one: %s cached (size+md5 ok)\n%!" name
  else begin
    Printf.printf "playcanvas_splash_one: fetching %s\n%!" url;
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
       \"humanoc playcanvas_splash_one gen\"},\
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
  Printf.printf "playcanvas_splash_one: %s written (%d verts, %d tris)\n%!"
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

let mat_apply m (x, y, z) =
  (m.(0) *. x +. m.(4) *. y +. m.(8) *. z +. m.(12),
   m.(1) *. x +. m.(5) *. y +. m.(9) *. z +. m.(13),
   m.(2) *. x +. m.(6) *. y +. m.(10) *. z +. m.(14))

let mat_normal m (x, y, z) =
  let (a, b, c) =
    (m.(0) *. x +. m.(4) *. y +. m.(8) *. z,
     m.(1) *. x +. m.(5) *. y +. m.(9) *. z,
     m.(2) *. x +. m.(6) *. y +. m.(10) *. z) in
  let l = sqrt (a *. a +. b *. b +. c *. c) in
  if l = 0. then (0., 1., 0.) else (a /. l, b /. l, c /. l)

let node_matrix node =
  match field node "matrix" with
  | Arr l when List.length l = 16 ->
    Array.of_list (List.map as_num l)
  | _ ->
    (* TRS (cat Sketchfab chain): T * R(quat xyzw) * S *)
    let vec key dflt =
      match field node key with
      | Arr l -> Array.of_list (List.map as_num l)
      | _ -> dflt in
    let t = vec "translation" [| 0.; 0.; 0. |] in
    let s = vec "scale" [| 1.; 1.; 1. |] in
    let q = vec "rotation" [| 0.; 0.; 0.; 1. |] in
    let (x, y, z, w) = (q.(0), q.(1), q.(2), q.(3)) in
    let r =
      [| 1. -. 2. *. (y *. y +. z *. z);
         2. *. (x *. y +. z *. w);
         2. *. (x *. z -. y *. w); 0.;
         2. *. (x *. y -. z *. w);
         1. -. 2. *. (x *. x +. z *. z);
         2. *. (y *. z +. x *. w); 0.;
         2. *. (x *. z +. y *. w);
         2. *. (y *. z -. x *. w);
         1. -. 2. *. (x *. x +. y *. y); 0.;
         0.; 0.; 0.; 1. |] in
    let sc =
      [| s.(0); 0.; 0.; 0.; 0.; s.(1); 0.; 0.;
         0.; 0.; s.(2); 0.; 0.; 0.; 0.; 1. |] in
    let m = mat_mul r sc in
    m.(12) <- t.(0); m.(13) <- t.(1); m.(14) <- t.(2); m

(* ---- generic bake: entity x node chain into
   POSITION/NORMAL in place, node transforms removed,
   materials verbatim, exact-duplicate triangles
   degenerated (u16 indices, both assets), accessor
   min/max refreshed. ---- *)
let bake src dst entity want_meshes want_mats =
  let d = read_bin src in
  if String.sub d 0 4 <> "glTF" then fail "%s not GLB" src;
  let jl = u32 d 12 in
  let root = parse_json (String.sub d 20 jl) in
  let bin_off = 20 + jl in
  let bl = u32 d bin_off in
  let bin = Bytes.of_string (String.sub d (bin_off + 8) bl) in
  let nodes = as_arr (field root "nodes") in
  let meshes = as_arr (field root "meshes") in
  let accessors = Array.of_list (as_arr (field root "accessors")) in
  let views = as_arr (field root "bufferViews") in
  let materials = as_arr (field root "materials") in
  if List.length meshes <> want_meshes
     || List.length materials <> want_mats then
    fail "%s census drift: %d meshes %d materials, want %d/%d"
      src (List.length meshes) (List.length materials)
      want_meshes want_mats;
  if field root "extensionsRequired" <> Null then
    fail "%s has required extensions, not baked blind" src;
  let parent = Array.make (List.length nodes) (-1) in
  List.iteri (fun i node ->
    List.iter (fun c -> parent.(as_int c) <- i)
      (as_arr (field node "children"))) nodes;
  let rec world i =
    let m = node_matrix (List.nth nodes i) in
    if parent.(i) < 0 then mat_mul entity m
    else mat_mul (world parent.(i)) m
  in
  let accessor_range ai =
    let acc = accessors.(ai) in
    let view = List.nth views (as_int (field acc "bufferView")) in
    let off = as_int (field view "byteOffset")
              + as_int (field acc "byteOffset") in
    let stride =
      match field view "byteStride" with
      | Num v -> int_of_float v
      | _ -> 12 in
    (off, as_int (field acc "count"), stride,
     as_int (field acc "componentType"))
  in
  let put_f32 off v =
    let b = Int32.bits_of_float v in
    for i = 0 to 3 do
      Bytes.set bin (off + i)
        (Char.chr
           (Int32.to_int
              (Int32.logand
                 (Int32.shift_right_logical b (8 * i)) 0xffl)))
    done
  in
  let get_f32 off =
    Int32.float_of_bits
      (Int32.of_int (u32 (Bytes.unsafe_to_string bin) off)) in
  let baked = ref 0 and deduped = ref 0 in
  List.iteri (fun ni node ->
    match field node "mesh" with
    | Num _ -> begin
      let mesh = List.nth meshes (as_int (field node "mesh")) in
      let m = world ni in
      List.iter (fun prim ->
        let attrs = field prim "attributes" in
        let pai = as_int (field attrs "POSITION") in
        let (poff, pcount, pstride, _) = accessor_range pai in
        let mn = Array.make 3 1e30 and mx = Array.make 3 (-1e30) in
        for v = 0 to pcount - 1 do
          let o = poff + v * pstride in
          let (x, y, z) = mat_apply m
              (get_f32 o, get_f32 (o + 4), get_f32 (o + 8)) in
          put_f32 o x; put_f32 (o + 4) y; put_f32 (o + 8) z;
          mn.(0) <- min mn.(0) x; mn.(1) <- min mn.(1) y;
          mn.(2) <- min mn.(2) z;
          mx.(0) <- max mx.(0) x; mx.(1) <- max mx.(1) y;
          mx.(2) <- max mx.(2) z
        done;
        accessors.(pai) <-
          set_field "max"
            (Arr [Num mx.(0); Num mx.(1); Num mx.(2)])
            (set_field "min"
               (Arr [Num mn.(0); Num mn.(1); Num mn.(2)])
               accessors.(pai));
        let (noff, ncount, nstride, _) =
          accessor_range (as_int (field attrs "NORMAL")) in
        for v = 0 to ncount - 1 do
          let o = noff + v * nstride in
          let (x, y, z) = mat_normal m
              (get_f32 o, get_f32 (o + 4), get_f32 (o + 8)) in
          put_f32 o x; put_f32 (o + 4) y; put_f32 (o + 8) z
        done;
        let (ioff, icount, _, ict) =
          accessor_range (as_int (field prim "indices")) in
        if ict <> 5123 then
          fail "%s index componentType %d, want u16" src ict;
        let get_u16 o =
          Char.code (Bytes.get bin o)
          lor (Char.code (Bytes.get bin (o + 1)) lsl 8) in
        let seen = Hashtbl.create 8192 in
        for t = 0 to icount / 3 - 1 do
          let o = ioff + t * 6 in
          let ids = [ get_u16 o; get_u16 (o + 2);
                      get_u16 (o + 4) ] in
          let key =
            List.sort compare
              (List.map (fun id ->
                 let p = poff + id * pstride in
                 (u32 (Bytes.unsafe_to_string bin) p,
                  u32 (Bytes.unsafe_to_string bin) (p + 4),
                  u32 (Bytes.unsafe_to_string bin) (p + 8))) ids) in
          if Hashtbl.mem seen key then begin
            incr deduped;
            for k = 0 to 5 do Bytes.set bin (o + k) '\000' done
          end else Hashtbl.add seen key ()
        done;
        baked := !baked + pcount)
        (as_arr (field mesh "primitives"))
      end
    | _ -> ()) nodes;
  let root =
    drop_fields ["extensionsUsed"; "extensionsRequired"] root in
  let root = set_field "nodes"
      (Arr (List.map
              (drop_fields
                 ["matrix"; "translation"; "rotation"; "scale"])
              nodes)) root in
  let root = set_field "accessors"
      (Arr (Array.to_list accessors)) root in
  let binout = Buffer.create bl in
  Buffer.add_bytes binout bin;
  let jbuf = Buffer.create 65536 in
  json_to_string jbuf root;
  write_glb dst (Buffer.contents jbuf) binout;
  Printf.printf
    "playcanvas_splash_one: %s written \
     (%d verts, %d dup tris degenerated)\n%!"
    dst !baked !deduped


(* ---- upstream seeded gradient noise (terrain.mjs
   createNoise verbatim, imul hash) ---- *)
let imul a b = Int32.mul a b
let gradients =
  [| 1.; 0.; -1.; 0.; 0.; 1.; 0.; -1.;
     0.7071; 0.7071; -0.7071; 0.7071;
     0.7071; -0.7071; -0.7071; -0.7071 |]

let create_noise seed =
  let hash x y =
    let h = Int32.logxor
        (imul (Int32.of_int x) 0x27d4eb2dl)
        (Int32.logxor (imul (Int32.of_int y) 0x165667b1l)
           (imul (Int32.of_int seed) 0x2545f491l)) in
    let h = imul (Int32.logxor h (Int32.shift_right_logical h 15))
        0x85ebca6bl in
    let h = Int32.logxor h (Int32.shift_right_logical h 13) in
    Int32.to_int (Int32.logand h 7l) in
  fun x y ->
    let xi = floor x and yi = floor y in
    let xf = x -. xi and yf = y -. yi in
    let u = xf *. xf *. xf *. (xf *. (xf *. 6. -. 15.) +. 10.) in
    let v = yf *. yf *. yf *. (yf *. (yf *. 6. -. 15.) +. 10.) in
    let g00 = hash (int_of_float xi) (int_of_float yi) * 2 in
    let g10 = hash (int_of_float xi + 1) (int_of_float yi) * 2 in
    let g01 = hash (int_of_float xi) (int_of_float yi + 1) * 2 in
    let g11 = hash (int_of_float xi + 1) (int_of_float yi + 1) * 2 in
    let n00 = gradients.(g00) *. xf +. gradients.(g00 + 1) *. yf in
    let n10 = gradients.(g10) *. (xf -. 1.)
              +. gradients.(g10 + 1) *. yf in
    let n01 = gradients.(g01) *. xf
              +. gradients.(g01 + 1) *. (yf -. 1.) in
    let n11 = gradients.(g11) *. (xf -. 1.)
              +. gradients.(g11 + 1) *. (yf -. 1.) in
    let a = n00 +. (n10 -. n00) *. u in
    let b = n01 +. (n11 -. n01) *. u in
    a +. (b -. a) *. v

(* fixed mission frame (upstream random, registered) *)
let seed = 4177
(* jet mission position at bearing 0.62 x 6200 (upstream
   START_DISTANCE), view heading 4.45: a mid-mission
   turn, chosen so the frame has the thumbnail's
   mountain-left / sea-right composition *)
let heading = 4.45
let start_x = sin 0.62 *. 6200.
let start_z = cos 0.62 *. 6200.
let continent_n = create_noise seed
let hills_n = create_noise (seed + 101)
let ridges_n = create_noise (seed + 202)
let detail_n = create_noise (seed + 303)
let massifs_n = create_noise (seed + 404)
let combat_radius = 8192.

let raw_height x z =
  let distance = sqrt (x *. x +. z *. z) in
  let continent =
    continent_n (x /. 9000.) (z /. 9000.) *. 0.6
    +. continent_n (x /. 4300. +. 7.3) (z /. 4300. -. 2.1) *. 0.4 in
  let hills = ref 0. and amplitude = ref 1.
  and wavelength = ref 2100. in
  for _ = 1 to 5 do
    hills := !hills
      +. hills_n (x /. !wavelength) (z /. !wavelength) *. !amplitude;
    amplitude := !amplitude *. 0.48;
    wavelength := !wavelength /. 2.07
  done;
  let rx = x +. hills_n (x /. 1700. +. 3.1) (z /. 1700. -. 1.7) *. 420. in
  let rz = z +. hills_n (x /. 1700. -. 5.3) (z /. 1700. +. 2.9) *. 420. in
  let ridges = ref 0. and amp2 = ref 1. and wl2 = ref 4200.
  and weight = ref 1. in
  for _ = 1 to 5 do
    let n0 = max 0. (1. -. abs_float (ridges_n (rx /. !wl2) (rz /. !wl2))) in
    let n = (n0 ** 1.6) *. !weight in
    weight := clamp (n *. 1.4) 0. 1.;
    ridges := !ridges +. n *. !amp2;
    amp2 := !amp2 *. 0.5;
    wl2 := !wl2 /. 2.1
  done;
  let ring = smooth_ramp (combat_radius *. 0.85)
      (combat_radius *. 2.4) distance in
  let from_start =
    sqrt ((x -. start_x) ** 2. +. (z -. start_z) ** 2.) in
  let massifs =
    smooth_ramp 0.08 0.45 (massifs_n (x /. 5600.) (z /. 5600.))
    *. (1. -. ring)
    *. smooth_ramp 2000. 3600. from_start in
  let mountains = max
      (smooth_ramp 0.15 0.65 (continent +. ring *. 0.8)
       *. (0.45 +. ring *. 1.3))
      (massifs *. 0.8) in
  let height = 60. +. continent *. 90. +. !hills *. 110.
    +. (!ridges ** 1.8) *. 470. *. mountains
    +. !ridges *. mountains *. 120. in
  let height = height
    -. smooth_ramp (-0.42) (-0.2) (continent +. !hills *. 0.3) *. 110. in
  height +. detail_n (x /. 260.) (z /. 260.) *. (5. +. mountains *. 25.)

let height_at x z =
  (* world frame: jet at origin heading -z; terrain
     sampled in mission frame rotated by heading *)
  let c = cos heading and s = sin heading in
  let wx = start_x +. x *. c -. z *. s in
  let wz = start_z +. x *. s +. z *. c in
  let h = raw_height wx wz in
  h +. 1.5 *. tanh (h /. 3.)

(* ---- builders ---- *)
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
let write_builder file name mat b =
  write_part file
    { pname = name; pos = List.rev b.bpos;
      norm = List.rev b.bnorm; uv = [];
      idx = List.rev b.bidx; material = mat; image = None }
let emissive_mat name (r, g, b) k =
  let img = png_rgb 4 4 (fun _ _ -> (255, 255, 255)) in
  (Printf.sprintf
     "{\"name\":\"%s\",\"doubleSided\":true,\
      \"emissiveFactor\":[%g,%g,%g],\
      \"emissiveTexture\":{\"index\":0},\
      \"pbrMetallicRoughness\":{\"baseColorFactor\":[%g,%g,%g,1],\
      \"baseColorTexture\":{\"index\":0},\
      \"metallicFactor\":0,\"roughnessFactor\":1}}"
     name (srgb_lin r *. k) (srgb_lin g *. k) (srgb_lin b *. k)
     (srgb_lin r) (srgb_lin g) (srgb_lin b), img)
let write_emissive file name color k b =
  let (mat, img) = emissive_mat name color k in
  write_part file
    { pname = name; pos = List.rev b.bpos;
      norm = List.rev b.bnorm;
      uv = List.map (fun _ -> (0.5, 0.5)) b.bpos;
      idx = List.rev b.bidx; material = mat;
      image = Some ("image/png", img) }

(* terrain palette buckets: sand/fields/forest/rock *)
let palette =
  [| (196, 178, 138); (168, 160, 96); (128, 142, 72);
     (96, 124, 58); (72, 106, 50); (54, 88, 44);
     (42, 72, 40); (110, 104, 84); (128, 116, 96);
     (146, 132, 110); (104, 96, 88); (88, 80, 72) |]
let bucket_of x z h slope =
  if h < 4. then 0
  else if slope > 0.55 then 11
  else if slope > 0.38 then 10
  else if slope > 0.26 then 9
  else if h > 520. then 8
  else if h > 340. then 7
  else
    let cell = hash2 (floor (x /. 420.)) (floor (z /. 420.)) in
    if cell < 0.22 then 1
    else if cell < 0.45 then 2
    else if cell < 0.65 then 3
    else if cell < 0.82 then 4
    else if cell < 0.93 then 5
    else 6

let write_terrain () =
  let seg_x = 140 and seg_z = 135 in
  let min_x = -7000. and max_x = 7000. in
  let min_z = -11000. and max_z = 2500. in
  let grid = Array.init (seg_z + 1) (fun iz ->
    Array.init (seg_x + 1) (fun ix ->
      let x = min_x +. (max_x -. min_x) *. float ix /. float seg_x in
      let z = min_z +. (max_z -. min_z) *. float iz /. float seg_z in
      (x, height_at x z, z))) in
  let buckets = Array.init 12 (fun _ -> new_builder ()) in
  for iz = 0 to seg_z - 1 do
    for ix = 0 to seg_x - 1 do
      let a = grid.(iz).(ix) and b = grid.(iz).(ix + 1) in
      let c = grid.(iz + 1).(ix) and d = grid.(iz + 1).(ix + 1) in
      let (ax, ay, az) = a and (dx, dy, dz) = d in
      let h = (ay +. dy) /. 2. in
      let slope = abs_float (dy -. ay) /. 140. in
      let bk = buckets.(bucket_of ((ax +. dx) /. 2.)
                          ((az +. dz) /. 2.) h slope) in
      add_tri bk a c b;
      add_tri bk b c d
    done
  done;
  Array.iteri (fun i b ->
    if b.bcount > 0 then
      write_builder (Printf.sprintf "terrain%d.glb" i)
        (Printf.sprintf "terrain%d" i)
        (matte_mat (Printf.sprintf "terrain%d" i) palette.(i) 0.95) b)
    buckets;
  Printf.printf "playcanvas_splash_one: height jet %.0f left %.0f right %.0f center %.0f\n%!"
    (height_at 0. 0.) (height_at (-2200.) (-2600.))
    (height_at 2600. (-3200.)) (height_at 0. (-6000.))

let add_quad b (x0, y0, z0) (x1, y1, z1) (x2, y2, z2) (x3, y3, z3) =
  add_tri b (x0, y0, z0) (x1, y1, z1) (x2, y2, z2);
  add_tri b (x0, y0, z0) (x2, y2, z2) (x3, y3, z3)

let write_water_sky () =
  let water = new_builder () in
  add_quad water (-9000., 0., 3000.) (9000., 0., 3000.)
    (9000., 0., -13000.) (-9000., 0., -13000.);
  write_builder "water.glb" "water"
    (matte_mat "water" (30, 76, 112) 0.3) water;
  for i = 0 to 7 do
    (* two sub-bands per part would need more parts;
       8 parts, colours closer together = softer steps *)
    let t = float i /. 7. in
    let color =
      (int_of_float (222. -. 150. *. t),
       int_of_float (232. -. 118. *. t),
       int_of_float (242. -. 52. *. t)) in
    let b = new_builder () in
    let y0 = -200. +. float i *. 620. in
    add_quad b (-16000., y0, -12500.) (16000., y0, -12500.)
      (16000., y0 +. 640., -12500.) (-16000., y0 +. 640., -12500.);
    write_emissive (Printf.sprintf "sky%d.glb" i)
      (Printf.sprintf "sky%d" i) color 1.12 b
  done

let rng_state = ref 90210
let rand () =
  rng_state := (!rng_state * 1664525 + 1013904223) land 0x7fffffff;
  float_of_int !rng_state /. 2147483648.

let add_ellipsoid b cx cy cz rx ry rz =
  let lat = 6 and lon = 9 in
  let pt i j =
    let phi = float i /. float lat *. Float.pi in
    let th = float j /. float lon *. 2. *. Float.pi in
    (cx +. rx *. sin phi *. cos th,
     cy +. ry *. cos phi,
     cz +. rz *. sin phi *. sin th) in
  for i = 0 to lat - 1 do
    for j = 0 to lon - 1 do
      add_tri b (pt i j) (pt (i + 1) (j + 1)) (pt (i + 1) j);
      add_tri b (pt i j) (pt i (j + 1)) (pt (i + 1) (j + 1))
    done
  done

let write_clouds () =
  let white = new_builder () and grey = new_builder () in
  for _ = 1 to 78 do
    let cx = -6500. +. rand () *. 13000. in
    let cz = -2500. -. rand () *. 7500. in
    let cy = 1120. +. rand () *. 750. in
    let scale = 170. +. rand () *. 380. in
    let puffs = 3 + int_of_float (rand () *. 4.) in
    for _ = 1 to puffs do
      let px = cx +. (rand () -. 0.5) *. scale *. 1.7 in
      let py = cy +. (rand () -. 0.5) *. scale *. 0.22 in
      let pz = cz +. (rand () -. 0.5) *. scale *. 0.5 in
      let r = scale *. (0.32 +. rand () *. 0.3) in
      add_ellipsoid white px py pz r (r *. 0.34) (r *. 0.55);
      add_ellipsoid grey px (py -. r *. 0.22) pz
        (r *. 0.92) (r *. 0.26) (r *. 0.5)
    done
  done;
  write_emissive "clouds.glb" "clouds" (246, 248, 250) 0.92 white;
  write_emissive "cloudshade.glb" "cloudshade" (176, 188, 202) 0.85 grey

let write_trails () =
  let b = new_builder () in
  List.iter (fun sx ->
    for i = 0 to 11 do
      let t0 = float i /. 12. and t1 = float (i + 1) /. 12. in
      let z0 = 9. +. t0 *. 36. and z1 = 9. +. t1 *. 36. in
      let y0 = 720. -. t0 *. 7. and y1 = 720. -. t1 *. 7. in
      let w0 = 0.09 +. t0 *. 0.42 and w1 = 0.09 +. t1 *. 0.42 in
      add_quad b (sx -. w0, y0, z0) (sx +. w0, y0, z0)
        (sx +. w1, y1, z1) (sx -. w1, y1, z1)
    done) [ -0.6; 0.6 ];
  write_emissive "trails.glb" "trails" (238, 242, 246) 0.8 b;
  let red = new_builder () and green = new_builder () in
  add_ellipsoid red (-4.35) 720.2 2.5 0.22 0.22 0.22;
  add_ellipsoid green 4.35 720.2 2.5 0.22 0.22 0.22;
  write_emissive "navred.glb" "navred" (255, 60, 50) 2.2 red;
  write_emissive "navgreen.glb" "navgreen" (60, 255, 170) 2.2 green

let jet_entity =
  (* T(0,720,0) * RotZ(bank -4deg), column-major *)
  let a = -4. *. Float.pi /. 180. in
  [| cos a; sin a; 0.; 0.;
     -. sin a; cos a; 0.; 0.;
     0.; 0.; 1.; 0.;
     0.; 720.; 0.; 1. |]

let () =
  fetch
    "https://raw.githubusercontent.com/playcanvas/engine/main/examples/assets/models/experimental-fighter.glb"
    "experimental-fighter.glb" 5044052
    "347654e0ed0b2144fea83f6e2ca02486";
  bake "experimental-fighter.glb" "jet_baked.glb" jet_entity 67 7;
  write_terrain ();
  write_water_sky ();
  write_clouds ();
  write_trails ();
  print_endline "playcanvas_splash_one: parts ready"
