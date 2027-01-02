(* Generator for examples/playcanvas_dynamic_sky.
   PlayCanvas camera-frame/dynamic-sky semantic copy
   (engine MIT; tropical island by Elin CC BY 4.0,
   caustics Davis3D CC0, credited upstream). Line4
   example #17 from docs/PC_EXAMPLES.md unbuilt rows
   (14/15 built by parallel lines, 16 ocean-assault
   this line, splash-one/villa-sales claimed line5).
   True assets pinned fetch size+md5, never committed:
   tropical-island.glb is Draco-required
   (KHR_draco_mesh_compression) and bob refuses it
   directly, so gen spawns hb_cli draco-transcode
   (hb_pc_asset decode_draco_mesh, 20/20 prims
   66411 pts / 290772 idx exact) twice: island_baked
   at the upstream origin and island2_baked at the
   upstream second copy (15.5,-0.59,-10.9) rotY 140,
   node chain + entity transform baked, materials
   verbatim; EXT_texture_webp images transcoded to
   PNG via ffmpeg (true pixels, loud fail without).
   Parts island_<i>/island2_<i> load draco_prim_<i>
   nodes from the baked GLBs.
   normal-map.png + caustics.jpg are true textures on
   the upstream water disc (CircleGeometry radius
   1200, y=-0.62, shallow (0.6,0.9,0.85) deep
   (0.03,0.16,0.24)); sky backdrop gradient bands +
   sun glow + cloud ellipsoids compensate the
   DynamicSkyEffect analytic atmosphere at the
   thumbnail sunset hour (registered compensation).
   Camera upstream (-24.51,4.59,0.98) focus
   (4.6,2.11,-5.85) fov 60 far 3000.
   Run: (cd examples/playcanvas_dynamic_sky
         && ocaml gen.ml) *)
#load "unix.cma";;

let fail fmt =
  Printf.ksprintf
    (fun msg ->
       prerr_endline ("playcanvas_dynamic_sky gen: " ^ msg); exit 1)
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
    Printf.printf "playcanvas_dynamic_sky: %s cached (size+md5 ok)\n%!" name
  else begin
    Printf.printf "playcanvas_dynamic_sky: fetching %s\n%!" url;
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
       \"humanoc playcanvas_dynamic_sky gen\"},\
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
  Printf.printf "playcanvas_dynamic_sky: %s written\n%!" name


(* ---- island Draco transcode (hb_cli draco-transcode,
   hb_pc_asset decode_draco_mesh) + EXT_texture_webp
   images transcoded to PNG via ffmpeg (true texture
   pixels, bob has no webp axis; loud fail without
   ffmpeg, cf. playcanvas_depth_of_field) ---- *)
let hb_cli () =
  match Sys.getenv_opt "HB_CLI" with
  | Some path when path <> "" -> path
  | _ ->
    let path = "../../build/hb_cli" in
    if Sys.file_exists path then path
    else
      fail "hb_cli not found at %s (build: ocaml \
            tools/build.ml from repo root, or set $HB_CLI)"
        path

let draco_transcode hb_cli params out =
  let argv =
    [ hb_cli; "draco-transcode"; "tropical-island.glb";
      "--out"; out ]
    @ (match params with
       | None -> [] | Some p -> [ "--params"; p ]) in
  let command =
    String.concat " " (List.map Filename.quote argv) in
  Printf.printf "+ %s\n%!" command;
  match Sys.command command with
  | 0 -> ()
  | code -> fail "hb_cli draco-transcode failed (exit %d)" code

let u32 s o =
  Char.code s.[o] lor (Char.code s.[o + 1] lsl 8)
  lor (Char.code s.[o + 2] lsl 16)
  lor (Char.code s.[o + 3] lsl 24)

(* minimal JSON parse + serialize (GLB JSON chunk),
   same shape as playcanvas_hdr gen *)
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

(* webp images -> PNG appended to BIN, textures rewired
   to plain source, EXT_texture_webp dropped *)
let webp_to_png file =
  let d = read_bin file in
  if String.sub d 0 4 <> "glTF" then fail "%s not GLB" file;
  let jl = u32 d 12 in
  let root = parse_json (String.sub d 20 jl) in
  let bin_off = 20 + jl in
  let bl = u32 d bin_off in
  let bin = String.sub d (bin_off + 8) bl in
  let views = as_arr (field root "bufferViews") in
  let images = as_arr (field root "images") in
  if not (List.exists
            (fun im -> as_str (field im "mimeType")
                       = "image/webp") images)
  then fail "%s: no webp images (asset drift?)" file;
  let binout = Buffer.create bl in
  Buffer.add_string binout bin;
  let new_views = ref views in
  let new_images =
    List.mapi (fun i im ->
      if as_str (field im "mimeType") <> "image/webp"
      then im
      else begin
        let view = List.nth views
            (as_int (field im "bufferView")) in
        let off = as_int (field view "byteOffset") in
        let len = as_int (field view "byteLength") in
        let webp = Printf.sprintf "island_tex%d.webp" i in
        let png = Printf.sprintf "island_tex%d.png" i in
        write_bin webp (String.sub bin off len);
        let code = Sys.command
            (Printf.sprintf
               "ffmpeg -y -loglevel error -i %s %s"
               (Filename.quote webp) (Filename.quote png)) in
        if code <> 0 then
          fail "ffmpeg webp->png failed (%d) for %s \
                (ffmpeg required, island textures)"
            code webp;
        let data = read_bin png in
        (try Sys.remove webp with _ -> ());
        (try Sys.remove png with _ -> ());
        pad4 binout '\000';
        let png_off = Buffer.length binout in
        Buffer.add_string binout data;
        new_views := !new_views @
          [ Obj [ ("buffer", Num 0.);
                  ("byteOffset", Num (float png_off));
                  ("byteLength",
                   Num (float (String.length data))) ] ];
        Obj [ ("mimeType", Str "image/png");
              ("bufferView",
               Num (float (List.length !new_views - 1))) ]
      end) images in
  let textures = as_arr (field root "textures") in
  let new_textures = List.map (fun tex ->
    match field (field tex "extensions") "EXT_texture_webp" with
    | Null -> tex
    | ext ->
      set_field "source" (field ext "source")
        (drop_fields ["extensions"] tex)) textures in
  let root =
    drop_fields ["extensionsUsed"; "extensionsRequired"] root in
  let root = set_field "images" (Arr new_images) root in
  let root = set_field "textures" (Arr new_textures) root in
  let root = set_field "bufferViews" (Arr !new_views) root in
  let root = set_field "buffers"
      (Arr [ Obj [ ("byteLength",
                    Num (float (Buffer.length binout))) ] ])
      root in
  let jbuf = Buffer.create 65536 in
  json_to_string jbuf root;
  write_glb file (Buffer.contents jbuf) binout;
  Printf.printf
    "playcanvas_dynamic_sky: %s webp->png done\n%!" file

(* ---- geometry in glTF Y-up coords (bob: x,-z,y) ---- *)
let pi = 4. *. atan 1.


(* bob does not sample glTF baseColorTexture on parts
   (probed 2027-01-01: island palm renders white,
   laboratory Wall white over dark texture, red
   baseColorFactor probe pure red). Same compensation
   as ambient-occlusion/anti-aliasing: baseColorFactor
   = sampled mean of the true texture (ffmpeg 1x1). *)
let mean_tint file =
  let d = read_bin file in
  if String.sub d 0 4 <> "glTF" then fail "%s not GLB" file;
  let jl = u32 d 12 in
  let root = parse_json (String.sub d 20 jl) in
  let bl = u32 d (20 + jl) in
  let bin = String.sub d (20 + jl + 8) bl in
  let views = as_arr (field root "bufferViews") in
  let images = as_arr (field root "images") in
  let textures = as_arr (field root "textures") in
  let tinted = ref 0 in
  let materials =
    List.map (fun m ->
      let pbr = field m "pbrMetallicRoughness" in
      let tex = field pbr "baseColorTexture" in
      if pbr = Null || tex = Null then m
      else begin
        incr tinted;
        let source =
          as_int (field
                    (List.nth textures
                       (as_int (field tex "index"))) "source") in
        let image = List.nth images source in
        let view =
          List.nth views (as_int (field image "bufferView")) in
        let off = as_int (field view "byteOffset") in
        let len = as_int (field view "byteLength") in
        let tmp = Printf.sprintf "island_mean%d.png" source in
        let raw = Printf.sprintf "island_mean%d.rgb" source in
        write_bin tmp (String.sub bin off len);
        let code = Sys.command
            (Printf.sprintf
               "ffmpeg -y -loglevel error -i %s -vf scale=1:1 \
                -f rawvideo -pix_fmt rgb24 %s"
               (Filename.quote tmp) (Filename.quote raw)) in
        if code <> 0 then
          fail "ffmpeg mean sample failed (%d) for %s" code tmp;
        let data = read_bin raw in
        (try Sys.remove tmp with _ -> ());
        (try Sys.remove raw with _ -> ());
        if String.length data < 3 then
          fail "mean sample %s truncated" raw;
        let f i = float (Char.code data.[i]) /. 255. in
        set_field "pbrMetallicRoughness"
          (set_field "baseColorFactor"
             (Arr [Num (f 0); Num (f 1); Num (f 2); Num 1.])
             pbr) m
      end)
      (as_arr (field root "materials")) in
  if !tinted = 0 then
    fail "%s: no materials tinted (asset drift?)" file;
  let root = set_field "materials" (Arr materials) root in
  let jbuf = Buffer.create 65536 in
  json_to_string jbuf root;
  let binout = Buffer.create bl in
  Buffer.add_string binout bin;
  write_glb file (Buffer.contents jbuf) binout;
  Printf.printf
    "playcanvas_dynamic_sky: %s mean-tint factor on %d \
     materials (bob texture unapplied)\n%!" file !tinted
let disc name (cx, cy, cz) radius rings sectors tile material =
  let pos = ref [] and nor = ref [] and uv = ref []
  and idx = ref [] in
  for ring = 0 to rings do
    let r = radius *. float_of_int ring /. float_of_int rings in
    for s = 0 to sectors do
      let a = 2. *. pi *. float_of_int s /. float_of_int sectors in
      let x = cx +. r *. cos a and z = cz +. r *. sin a in
      pos := (x, cy, z) :: !pos;
      nor := (0., 1., 0.) :: !nor;
      uv := (x *. tile, z *. tile) :: !uv
    done
  done;
  let w = sectors + 1 in
  for ring = 0 to rings - 1 do
    for s = 0 to sectors - 1 do
      let a = ring * w + s in
      let b = a + 1 and c = a + w and d = a + w + 1 in
      idx := a :: c :: b :: b :: c :: d :: !idx
    done
  done;
  { mname = name; pos = List.rev !pos; nor = List.rev !nor;
    uv = List.rev !uv; idx = List.rev !idx; material }

(* backdrop plane facing the upstream camera: centre on
   the view ray at distance 400, basis right/up from
   the camera pose; horizontal gradient bands *)
let sky_bands name bands =
  let cam = (-24.51, 4.59, 0.98) in
  let focus = (4.6, 2.11, -5.85) in
  let sub (ax, ay, az) (bx, by, bz) = (ax -. bx, ay -. by, az -. bz) in
  let norm (x, y, z) =
    let l = sqrt (x *. x +. y *. y +. z *. z) in
    (x /. l, y /. l, z /. l) in
  let cross (ax, ay, az) (bx, by, bz) =
    (ay *. bz -. az *. by, az *. bx -. ax *. bz,
     ax *. by -. ay *. bx) in
  let fwd = norm (sub focus cam) in
  let right = norm (cross fwd (0., 1., 0.)) in
  let up = cross right fwd in
  let (cx, cy, cz) =
    let (fx, fy, fz) = fwd in
    let (ax, ay, az) = cam in
    (* centre/half_h solved so horizon (y=4.59 at the
       plane) sits at v=-0.8 (orange bands) and frame
       top at v=0.95 (zenith blue) *)
    (ax +. fx *. 400., ay +. fy *. 400. +. 123., az +. fz *. 400.) in
  let half_w = 520. and half_h = 113. in
  let meshes = ref [] in
  let n = List.length bands in
  List.iteri (fun i _ ->
    (* thin warm bands at the horizon, thick zenith *)
    let vv k =
      -1. +. 2. *. ((float_of_int k /. float_of_int n) ** 1.6) in
    let v0 = vv i in
    let v1 = vv (i + 1) in
    let corner u v =
      let (rx, ry, rz) = right and (ux, uy, uz) = up in
      (cx +. rx *. u *. half_w +. ux *. v *. half_h,
       cy +. ry *. u *. half_w +. uy *. v *. half_h,
       cz +. rz *. u *. half_w +. uz *. v *. half_h) in
    let (fx, fy, fz) = fwd in
    let nor = (-.fx, -.fy, -.fz) in
    (* closed thin box (extruded away from camera) so
       the matte part is watertight for bob verify *)
    let front = [corner (-1.) v0; corner 1. v0;
                 corner (-1.) v1; corner 1. v1] in
    let back = List.map (fun (x, y, z) ->
      (x +. fx *. 3., y +. fy *. 3., z +. fz *. 3.)) front in
    meshes :=
      { mname = Printf.sprintf "%s_%d" name i;
        pos = front @ back;
        nor = [nor; nor; nor; nor; nor; nor; nor; nor];
        uv = [(0., 1.); (1., 1.); (0., 0.); (1., 0.);
              (0., 1.); (1., 1.); (0., 0.); (1., 0.)];
        idx = [0; 1; 2; 1; 3; 2; 4; 6; 5; 5; 6; 7;
               1; 0; 4; 1; 4; 5; 3; 1; 5; 3; 5; 7;
               2; 3; 7; 2; 7; 6; 0; 2; 6; 0; 6; 4];
        material = i } :: !meshes)
    bands;
  List.rev !meshes

let ellipsoid name (cx, cy, cz) (rx, ry, rz) material =
  let seg = 20 and rings = 12 in
  let pos = ref [] and nor = ref [] and uv = ref []
  and idx = ref [] in
  for ring = 0 to rings do
    let phi = pi *. float_of_int ring /. float_of_int rings in
    for s = 0 to seg do
      let theta = 2. *. pi *. float_of_int s /. float_of_int seg in
      let nx = sin phi *. cos theta and ny = cos phi
      and nz = sin phi *. sin theta in
      pos := (cx +. rx *. nx, cy +. ry *. ny,
              cz +. rz *. nz) :: !pos;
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

let emissive_mat name (r, g, b) k =
  Printf.sprintf
    "{\"name\":\"%s\",\"doubleSided\":true,\
     \"emissiveFactor\":[%g,%g,%g],\
     \"pbrMetallicRoughness\":{\
     \"baseColorFactor\":[%g,%g,%g,1],\
     \"metallicFactor\":0,\"roughnessFactor\":1}}"
    name (r *. k) (g *. k) (b *. k) r g b

let () =
  let base =
    "https://raw.githubusercontent.com/playcanvas/engine/main/examples/assets/" in
  fetch (base ^ "models/tropical-island.glb")
    "tropical-island.glb" 6202860
    "2f3d0f9479ea000c8c9b218a2ab61eb1";
  fetch (base ^ "textures/normal-map.png")
    "normal-map.png" 610215
    "297ead010b706bbfbfc15253f7c3b3f8";
  fetch (base ^ "textures/caustics.jpg")
    "caustics.jpg" 77554
    "42afd4150e95826d42114c82ef9f40b9";
  (* Island body: Draco transcode x2 (upstream island +
     second copy rotated 140 sunk -0.59), webp->png *)
  let hb_cli = hb_cli () in
  draco_transcode hb_cli None "island_baked.glb";
  webp_to_png "island_baked.glb";
  mean_tint "island_baked.glb";
  draco_transcode hb_cli
    (Some "tx=15.5,ty=-0.59,tz=-10.9,ry=140")
    "island2_baked.glb";
  webp_to_png "island2_baked.glb";
  mean_tint "island2_baked.glb";
  let caustics = read_bin "caustics.jpg" in
  let normal = read_bin "normal-map.png" in
  (* sunset gradient, horizon warm to zenith blue *)
  let bands = [
    (* horizon (sky_0, band bottom) to zenith (sky_7),
       same order as main.rt SKY_COLORS *)
    (0.95, 0.38, 0.25); (0.98, 0.45, 0.3);
    (1.0, 0.58, 0.4); (1.0, 0.7, 0.55);
    (0.95, 0.8, 0.75); (0.65, 0.75, 0.92);
    (0.4, 0.6, 0.9); (0.25, 0.45, 0.85);
  ] in
  let sky = sky_bands "sky" bands in
  (* each band its own GLB: host matte part + mat
     emission override (bob glTF bare emissive dead) *)
  List.iteri (fun i m ->
    write_meshes (Printf.sprintf "sky_%d.glb" i)
      [ { m with material = 0 } ]
      [ emissive_mat (Printf.sprintf "sky_%d" i)
          (List.nth bands i) 1.0 ] [] []) sky;
  write_meshes "water.glb"
    [ disc "water" (0., -0.62, 0.) 1200. 24 72 0.02 0 ]
    [ Printf.sprintf
        "{\"name\":\"water\",\"doubleSided\":true,\
         \"normalTexture\":{\"index\":0,\"scale\":0.35},\
         \"emissiveFactor\":[0.005,0.03,0.06],\
         \"emissiveTexture\":{\"index\":1},\
         \"pbrMetallicRoughness\":{\
         \"baseColorFactor\":[0.02,0.1,0.2,1],\
         \"metallicFactor\":0,\"roughnessFactor\":0.15}}" ]
    [ ("image/png", normal); ("image/jpeg", caustics) ]
    [ (0, 0); (0, 1) ];
  write_meshes "sunglow.glb"
    [ ellipsoid "sunglow" (30., 14., -260.) (42., 18., 8.) 0 ]
    [ emissive_mat "sunglow" (1.0, 0.78, 0.55) 1.0 ]
    [] [];
  Printf.printf "playcanvas_dynamic_sky: scene done\n%!"
