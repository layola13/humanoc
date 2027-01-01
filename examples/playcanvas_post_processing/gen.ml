(* Generator for examples/playcanvas_post_processing.
   PlayCanvas camera-frame/post-processing semantic
   copy (engine MIT; room + statue by Elin, credited
   in docs/PC_ASSETS.md via tropical-island credits;
   roboto font SIL OFL 1.1). True assets, pinned fetch
   size+md5, never committed, no procedural proxy:
   - area-lights-room.glb (5 nodes/meshes/materials,
     no extensions/textures): copied to
     room_baked.glb with node translations baked into
     POSITION/NORMAL, node transforms removed,
     materials verbatim, exact-duplicate triangles
     degenerated for bob verify (cf. taa/ink dedup).
   - statue.glb (8 nodes/5 meshes/1 material/2 jpeg,
     no extensions): copied to statue_baked.glb with
     the upstream entity transform (pos (-4,0.55,0.8),
     euler Y 25, scale 0.12) over the group/node TRS
     chain baked in place, material/textures verbatim.
   - roboto-regular.json + 7 lens-flare shape PNGs +
     5 cube-LUT PNGs: pinned fetch verified, registered
     in main.rt (2D text excluded, flare/LUT effects
     default-off upstream), not decoded here.
   Upstream primitives verbatim in scene.glb: 3 door
   panels box 1.7x3.3x0.02 at z=-9.45 emissive
   intensity 4 (bob-calibrated factor), red sphere
   r0.9 at (0,1.26,0) gloss 0.85, white sphere r0.6
   at (4,1.15,0.8) gloss 0.7, orb sphere r0.2
   emissive intensity 6 at the thumbnail-frame orbit
   pose (-1.93,2.09,-2.5) (t=8.75 of the upstream
   orbit equation, registered calibration; baseColor
   carries the emissive colour too, bob reads the
   panel black on black base). Vignette (upstream
   enabled inner
   0.3/outer 1/curvature 0.5/intensity 0.6) compensated
   by alpha-gradient billboard (registered
   compensation, not the post pass). Sky clear colour
   (0.45,0.6,0.8) x10 upstream blooms through the
   skylight/windows: host background strength in
   .humanoc. Camera upstream (1.3,2.5,6.8) focus
   (0,1.5,0) fov 60 near 0.1 far 100.
   Run: (cd examples/playcanvas_post_processing
         && ocaml gen.ml) *)
#load "unix.cma";;

let fail fmt =
  Printf.ksprintf
    (fun msg ->
       prerr_endline ("playcanvas_post_processing gen: " ^ msg); exit 1)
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
    Printf.printf "playcanvas_post_processing: %s cached (size+md5 ok)\n%!" name
  else begin
    Printf.printf "playcanvas_post_processing: fetching %s\n%!" url;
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
       \"humanoc playcanvas_post_processing gen\"},\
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
  Printf.printf "playcanvas_post_processing: %s written\n%!" name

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
    idx := (a + 3) :: (a + 2) :: a :: (a + 2) :: (a + 1) :: a :: !idx) (* rev restores CCW winding; flipped winding kills bob emissive, probed *)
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
      idx := d :: c :: b :: b :: c :: a :: !idx
    done
  done;
  { mname = name; pos = List.rev !pos; nor = List.rev !nor;
    uv = List.rev !uv; idx = List.rev !idx; material }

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

let u32 s o =
  Char.code s.[o] lor (Char.code s.[o + 1] lsl 8)
  lor (Char.code s.[o + 2] lsl 16) lor (Char.code s.[o + 3] lsl 24)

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
    "playcanvas_post_processing: %s written \
     (%d verts, %d dup tris degenerated)\n%!"
    dst !baked !deduped

let identity =
  [| 1.; 0.; 0.; 0.; 0.; 1.; 0.; 0.;
     0.; 0.; 1.; 0.; 0.; 0.; 0.; 1. |]

(* statue entity: T(-4,0.55,0.8) * RotY(25deg) * S(0.12),
   column-major *)
let statue_entity =
  let a = 25. *. pi /. 180. in
  let c = cos a *. 0.12 and s = sin a *. 0.12 in
  [| c; 0.; -.s; 0.;
     0.; 0.12; 0.; 0.;
     s; 0.; c; 0.;
     -4.; 0.55; 0.8; 1. |]

(* ---- upstream primitives (scene.glb) ---- *)
let emissive_mat name (r, g, b) k tex =
  (* bob reads emissive only with emissiveTexture
     (probed: bare factor / strength alone dim);
     intensity in KHR_materials_emissive_strength *)
  Printf.sprintf
    "{\"name\":\"%s\",\"doubleSided\":true,\
     \"emissiveFactor\":[%g,%g,%g],\
     \"emissiveTexture\":{\"index\":%d},\
     \"pbrMetallicRoughness\":{\
     \"baseColorTexture\":{\"index\":%d},\
     \"baseColorFactor\":[%g,%g,%g,1],\
     \"metallicFactor\":0,\"roughnessFactor\":1}}"
    name (r *. k) (g *. k) (b *. k) tex tex r g b

let diffuse_mat name (r, g, b) gloss =
  Printf.sprintf
    "{\"name\":\"%s\",\"doubleSided\":true,\
     \"pbrMetallicRoughness\":{\"baseColorFactor\":[%g,%g,%g,1],\
     \"metallicFactor\":0,\"roughnessFactor\":%g}}"
    name r g b (1. -. gloss)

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

let vignette_png () =
  let w = 512 and h = 288 in
  let raw = Buffer.create (h * (w * 4 + 1)) in
  for y = 0 to h - 1 do
    Buffer.add_char raw '\000';
    for x = 0 to w - 1 do
      let u = float_of_int x /. float_of_int w in
      let v = float_of_int y /. float_of_int h in
      let du = 2. *. u -. 1. and dv = 2. *. v -. 1. in
      let r = sqrt (du *. du +. dv *. dv) /. sqrt 2. in
      (* upstream inner 0.3 / outer 1 / intensity 0.6 *)
      let t = max 0. (min 1. ((r -. 0.3) /. 0.7)) in
      let alpha = t *. t *. (3. -. 2. *. t) *. 0.6 in
      Buffer.add_string raw "\000\000\000";
      Buffer.add_char raw
        (Char.chr (int_of_float (alpha *. 255. +. 0.5)))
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

(* solid-colour PNG: bob only reads emissive with an
   emissiveTexture present (probed: bare factor and
   emissive_strength alone render dim) *)
let solid_png (r, g, b) =
  let w = 4 and h = 4 in
  let raw = Buffer.create (h * (w * 3 + 1)) in
  for _y = 0 to h - 1 do
    Buffer.add_char raw '\000';
    for _x = 0 to w - 1 do
      Buffer.add_char raw (Char.chr r);
      Buffer.add_char raw (Char.chr g);
      Buffer.add_char raw (Char.chr b)
    done
  done;
  let raw = Buffer.contents raw in
  let z = Buffer.create (String.length raw + 16) in
  Buffer.add_string z "\120\001\001";
  let len = String.length raw in
  Buffer.add_char z (Char.chr (len land 255));
  Buffer.add_char z (Char.chr (len lsr 8));
  Buffer.add_char z (Char.chr (lnot len land 255));
  Buffer.add_char z (Char.chr (lnot (len lsr 8) land 255));
  Buffer.add_string z raw;
  Buffer.add_string z (be32 (adler32 raw));
  "\137PNG\r\n\026\n"
  ^ png_chunk "IHDR" (be32 w ^ be32 h ^ "\008\002\000\000\000")
  ^ png_chunk "IDAT" (Buffer.contents z)
  ^ png_chunk "IEND" ""

let write_scene () =
  (* Door panels + orb are single-part GLBs: bob glTF
     emissive is dead on load (probed black in
     isolation with factor/texture/strength), so they
     ride host matte parts + mat emission overrides
     in main.rt (welcome logo form). Spheres stay
     gltf parts with upstream gloss materials. *)
  let doors = [
    ("door_panel_0", -4.5, (1., 0.42, 0.12), (255, 107, 31));
    ("door_panel_1", 0., (0.25, 0.8, 1.), (64, 204, 255));
    ("door_panel_2", 4.5, (1., 0.8, 0.35), (255, 204, 89));
  ] in
  List.iter (fun (name, x, color, px) ->
    write_meshes (name ^ ".glb")
      [ box name (x, 1.7, -9.45) (1.7, 3.3, 0.02) 1. 0 ]
      [ emissive_mat name color 7.0 0 ]
      [ ("image/png", solid_png px) ] [ (1, 0) ]) doors;
  write_meshes "orb.glb"
    [ sphere "orb" (-1.93, 2.09, -2.5) 0.2 0 ]
    [ emissive_mat "orb" (0.8, 0.88, 1.) 5.0 0 ]
    [ ("image/png", solid_png (204, 224, 255)) ] [ (1, 0) ];
  write_meshes "scene.glb"
    [ sphere "sphere_red" (0., 1.26, 0.) 0.9 0;
      sphere "sphere_white" (4., 1.15, 0.8) 0.6 1 ]
    [ diffuse_mat "red_gloss" (0.7, 0.02, 0.02) 0.85;
      diffuse_mat "white_ceramic" (0.9, 0.9, 0.88) 0.7 ]
    [] []

let write_vignette () =
  (* glTF coords: camera (1.3,2.5,6.8) look (0,1.5,0),
     fov 60, quad at depth 2 (inside the room, in
     front of every scene part) *)
  let cam = (1.3, 2.5, 6.8) and look = (0., 1.5, 0.) in
  let sub (ax, ay, az) (bx, by, bz) =
    (ax -. bx, ay -. by, az -. bz) in
  let cross (ax, ay, az) (bx, by, bz) =
    (ay *. bz -. az *. by, az *. bx -. ax *. bz,
     ax *. by -. ay *. bx) in
  let norm (x, y, z) =
    let l = sqrt (x *. x +. y *. y +. z *. z) in
    (x /. l, y /. l, z /. l) in
  let add3 (x, y, z) (a, b, c) s =
    (x +. a *. s, y +. b *. s, z +. c *. s) in
  let fwd = norm (sub look cam) in
  let right = norm (cross fwd (0., 1., 0.)) in
  let up2 = cross right fwd in
  let depth = 2. in
  let centre = add3 cam fwd depth in
  let hh = tan (30. *. pi /. 180.) *. depth *. 1.02 in
  let hw = hh *. 16. /. 9. in
  let corner su sv =
    add3 (add3 centre right (su *. hw)) up2 (sv *. hh) in
  let corners =
    [ corner (-1.) (-1.); corner 1. (-1.);
      corner 1. 1.; corner (-1.) 1. ] in
  let binout = Buffer.create 65536 in
  let view data =
    let off = Buffer.length binout in
    Buffer.add_buffer binout data; pad4 binout '\000';
    (off, Buffer.length data) in
  let pb = Buffer.create 64 and nb = Buffer.create 64
  and ub = Buffer.create 32 and ib = Buffer.create 32 in
  List.iter (fun (x, y, z) ->
    add_f32 pb x; add_f32 pb y; add_f32 pb z) corners;
  let (fx, fy, fz) = fwd in
  for _ = 1 to 4 do
    add_f32 nb (-. fx); add_f32 nb (-. fy); add_f32 nb (-. fz)
  done;
  List.iter (fun (u, v) -> add_f32 ub u; add_f32 ub v)
    [ (0., 1.); (1., 1.); (1., 0.); (0., 0.) ];
  List.iter (add_u32 ib) [ 0; 1; 2; 0; 2; 3 ];
  let (po, pl) = view pb and (no, nl) = view nb
  and (uo, ul) = view ub and (io, il) = view ib in
  let png = vignette_png () in
  let imgo = Buffer.length binout in
  Buffer.add_string binout png; pad4 binout '\000';
  let (minx, miny, minz, maxx, maxy, maxz) =
    List.fold_left (fun (a, b, c, d, e, f) (x, y, z) ->
      (min a x, min b y, min c z, max d x, max e y, max f z))
      (1e9, 1e9, 1e9, -1e9, -1e9, -1e9) corners in
  let json = Printf.sprintf
      "{\"asset\":{\"version\":\"2.0\",\"generator\":\
       \"humanoc playcanvas_post_processing gen\"},\
       \"scene\":0,\"scenes\":[{\"nodes\":[0]}],\
       \"nodes\":[{\"name\":\"vignette\",\"mesh\":0}],\
       \"meshes\":[{\"name\":\"vignette\",\"primitives\":[{\
       \"attributes\":{\"POSITION\":0,\"NORMAL\":1,\
       \"TEXCOORD_0\":2},\"indices\":3,\"material\":0}]}],\
       \"materials\":[{\"name\":\"vignette\",\
       \"doubleSided\":true,\"alphaMode\":\"BLEND\",\
       \"emissiveFactor\":[0,0,0],\
       \"pbrMetallicRoughness\":{\"baseColorTexture\":\
       {\"index\":0},\"baseColorFactor\":[0,0,0,1],\
       \"metallicFactor\":0,\"roughnessFactor\":1}}],\
       \"images\":[{\"mimeType\":\"image/png\",\
       \"bufferView\":4}],\"textures\":[{\"sampler\":0,\
       \"source\":0}],\"samplers\":[{\"magFilter\":9729,\
       \"minFilter\":9987,\"wrapS\":33071,\"wrapT\":33071}],\
       \"accessors\":[\
       {\"bufferView\":0,\"componentType\":5126,\"count\":4,\
       \"type\":\"VEC3\",\"min\":[%g,%g,%g],\"max\":[%g,%g,%g]},\
       {\"bufferView\":1,\"componentType\":5126,\"count\":4,\
       \"type\":\"VEC3\"},\
       {\"bufferView\":2,\"componentType\":5126,\"count\":4,\
       \"type\":\"VEC2\"},\
       {\"bufferView\":3,\"componentType\":5125,\"count\":6,\
       \"type\":\"SCALAR\"}],\
       \"bufferViews\":[\
       {\"buffer\":0,\"byteOffset\":%d,\"byteLength\":%d},\
       {\"buffer\":0,\"byteOffset\":%d,\"byteLength\":%d},\
       {\"buffer\":0,\"byteOffset\":%d,\"byteLength\":%d},\
       {\"buffer\":0,\"byteOffset\":%d,\"byteLength\":%d},\
       {\"buffer\":0,\"byteOffset\":%d,\"byteLength\":%d}],\
       \"buffers\":[{\"byteLength\":%d}]}"
      minx miny minz maxx maxy maxz
      po pl no nl uo ul io il imgo (String.length png)
      (Buffer.length binout) in
  write_glb "vignette.glb" json binout;
  print_endline
    "playcanvas_post_processing: vignette.glb written"

let base = "https://raw.githubusercontent.com/playcanvas/engine/main/examples/assets/"

let () =
  fetch (base ^ "models/area-lights-room.glb")
    "area-lights-room.glb" 717712
    "24b93bf4c4846cd63bcac33b35af5408";
  fetch (base ^ "models/statue.glb")
    "statue.glb" 1333600
    "d855acab9ddfe5717fbb1ccc3226315a";
  fetch (base ^ "fonts/roboto-regular.json")
    "roboto-regular.json" 169366
    "a61f9af7cea1b8adb767e23b37735ae9";
  List.iter (fun (name, size, md5) ->
    fetch (base ^ "textures/lens-flare/" ^ name ^ ".png")
      (name ^ ".png") size md5)
    [ ("glow_disc", 26751, "ccaa3dc2cc4c6a8be4a2298c4e6c9ea1");
      ("spike_6", 18349, "a58cadef72928346ff10d38e8b6d1100");
      ("iris_round", 39035, "7533522ebc2bea2161d0602da8b2bfec");
      ("iris_hexagon", 32854, "bc42828401da608f1f9ba1b7a6695a91");
      ("anamorphic_glow", 17052, "40905afe8521c6a996c9a955f7793c42");
      ("anamorphic_streak", 7155, "073c34a0581d338ee46462dbd52a9a43");
      ("glint", 26666, "e03c3bc21461181f5269f1b4a83e0861") ];
  List.iter (fun (name, size, md5) ->
    fetch (base ^ "cube-luts/" ^ name ^ ".png")
      (name ^ ".png") size md5)
    [ ("lut-teal-orange", 7155, "9b117c88a7136d0a19346a5a312c25bf");
      ("lut-late-sunset", 6591, "767905371ffb31a65e86ee391794059b");
      ("lut-moonlight", 4720, "6475562153a1ab9f8586fdc8c0c3ff43");
      ("lut-sofia", 6586, "f6dc662a7c5e8b4e7b31aded82f8499b");
      ("lut-bw", 4417, "08905e0df986ef0ad14ac4ea9fb62a2a") ];
  bake "area-lights-room.glb" "room_baked.glb" identity 5 5;
  bake "statue.glb" "statue_baked.glb" statue_entity 5 1;
  write_scene ();
  write_vignette ();
  print_endline
    "playcanvas_post_processing: baked assets ready"
