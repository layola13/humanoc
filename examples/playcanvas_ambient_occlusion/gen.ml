(* Generator for examples/playcanvas_ambient_occlusion.
   PlayCanvas camera-frame/ambient-occlusion semantic
   copy (engine MIT; laboratory by Sketchfab CC BY 4.0,
   credited upstream). Last unbuilt PC example (20/20
   after this): laboratory.glb is Draco-required and
   bob refuses it directly, so gen spawns hb_cli
   draco-transcode (hb_pc_asset decode_draco_mesh,
   58/58 prims 117400 pts / 256632 idx exact) with the
   upstream entity scale 100 baked over the node chain
   into laboratory_baked.glb; parts lab_<i> load
   draco_prim_<i> nodes, true decoded geometry, never
   proxied. Materials compensated for bob channel
   limits (baseColorTexture unapplied -> sampled
   mean-tint baseColorFactor, emissive stripped,
   metallicFactor 0; see fix_materials). Upstream
   resets depth/blend and nulls aoMap so SSAO is the
   only AO; bob traced AO is geometric, SSAO
   execution blocked registered in main.rt. Ground plane upstream
   400x400 at y=-40 diffuse (0.2,0.2,0.2): closed thin
   box, top at y=-40, matte part. helipad-env-atlas
   pinned fetch verified (envAtlas registered in
   main.rt; bob has no env-atlas sampling).
   Camera upstream (-233.33,116.67,233.33) focus origin
   fov 45 (PlayCanvas default) far 600.
   Run: (cd examples/playcanvas_ambient_occlusion
         && ocaml gen.ml) *)
#load "unix.cma";;

let fail fmt =
  Printf.ksprintf
    (fun msg ->
       prerr_endline
         ("playcanvas_ambient_occlusion gen: " ^ msg);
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
    Printf.printf
      "playcanvas_ambient_occlusion: %s cached (size+md5 ok)\n%!"
      name
  else begin
    Printf.printf
      "playcanvas_ambient_occlusion: fetching %s\n%!" url;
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

(* ground: closed box 400x1x400, top at y=-40 (glTF
   Y-up), outward winding, watertight for bob verify *)
let write_ground () =
  let x = 200. and y0 = -41. and y1 = -40. and z = 200. in
  let pos = [
    (-.x, y0, -.z); (x, y0, -.z); (x, y0, z); (-.x, y0, z);
    (-.x, y1, -.z); (x, y1, -.z); (x, y1, z); (-.x, y1, z);
  ] in
  let nor = List.map (fun _ -> (0., 1., 0.)) pos in
  let uv = List.map (fun _ -> (0., 0.)) pos in
  let idx = [
    0; 1; 2; 0; 2; 3;   (* bottom *)
    4; 6; 5; 4; 7; 6;   (* top *)
    0; 5; 1; 0; 4; 5;   (* back *)
    1; 6; 2; 1; 5; 6;   (* right *)
    2; 7; 3; 2; 6; 7;   (* front *)
    3; 4; 0; 3; 7; 4;   (* left *)
  ] in
  let binout = Buffer.create 1024 in
  let view data =
    let off = Buffer.length binout in
    Buffer.add_buffer binout data; pad4 binout '\000';
    (off, Buffer.length data) in
  let pb = Buffer.create 128 and nb = Buffer.create 128
  and ub = Buffer.create 64 and ib = Buffer.create 128 in
  List.iter (fun (a, b, c) ->
    add_f32 pb a; add_f32 pb b; add_f32 pb c) pos;
  List.iter (fun (a, b, c) ->
    add_f32 nb a; add_f32 nb b; add_f32 nb c) nor;
  List.iter (fun (a, b) -> add_f32 ub a; add_f32 ub b) uv;
  List.iter (add_u32 ib) idx;
  let (po, pl) = view pb and (no, nl) = view nb
  and (uo, ul) = view ub and (io, il) = view ib in
  let json = Printf.sprintf
      "{\"asset\":{\"version\":\"2.0\",\"generator\":\
       \"humanoc playcanvas_ambient_occlusion gen\"},\
       \"scene\":0,\"scenes\":[{\"nodes\":[0]}],\
       \"nodes\":[{\"name\":\"ground\",\"mesh\":0}],\
       \"meshes\":[{\"name\":\"ground\",\"primitives\":[\
       {\"attributes\":{\"POSITION\":0,\"NORMAL\":1,\
       \"TEXCOORD_0\":2},\"indices\":3,\"material\":0}]}],\
       \"materials\":[{\"name\":\"ground\",\
       \"pbrMetallicRoughness\":{\"baseColorFactor\":\
       [0.2,0.2,0.2,1],\"metallicFactor\":0,\
       \"roughnessFactor\":1}}],\
       \"accessors\":[\
       {\"bufferView\":0,\"componentType\":5126,\"count\":8,\
       \"type\":\"VEC3\",\"min\":[-200,-41,-200],\
       \"max\":[200,-40,200]},\
       {\"bufferView\":1,\"componentType\":5126,\"count\":8,\
       \"type\":\"VEC3\"},\
       {\"bufferView\":2,\"componentType\":5126,\"count\":8,\
       \"type\":\"VEC2\"},\
       {\"bufferView\":3,\"componentType\":5125,\"count\":36,\
       \"type\":\"SCALAR\"}],\
       \"bufferViews\":[\
       {\"buffer\":0,\"byteOffset\":%d,\"byteLength\":%d},\
       {\"buffer\":0,\"byteOffset\":%d,\"byteLength\":%d},\
       {\"buffer\":0,\"byteOffset\":%d,\"byteLength\":%d},\
       {\"buffer\":0,\"byteOffset\":%d,\"byteLength\":%d}],\
       \"buffers\":[{\"byteLength\":%d}]}"
      po pl no nl uo ul io il (Buffer.length binout) in
  write_glb "ground.glb" json binout;
  Printf.printf "playcanvas_ambient_occlusion: ground.glb written\n%!"

let read_bin file =
  let ic = open_in_bin file in
  let data = really_input_string ic (in_channel_length ic) in
  close_in ic; data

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


(* bob material-channel limits (probed 2027-01-01):
   glTF part baseColorTexture is not sampled (Wall
   bricks render white over a dark texture, red
   baseColorFactor probe renders pure red, island
   palm likewise white); emissiveFactor applied but
   emissiveTexture not (37/58 laboratory prims carry
   emissiveFactor [1,1,1] over a dark emissive map,
   blown white); metallicRoughnessTexture not read
   while metallicFactor absent (glTF default 1).
   Compensation, same route as anti-aliasing house:
   strip emissive fields, metallicFactor 0 where
   absent, baseColorFactor = sampled mean of the
   true baseColorTexture (ffmpeg 1x1). Torch glow
   comes from the point lights. Registered bob
   limitation, not an asset edit. *)
let sample_mean bin views images tex_index =
  let image = List.nth images tex_index in
  let view = List.nth views (as_int (field image "bufferView")) in
  let off = as_int (field view "byteOffset") in
  let len = as_int (field view "byteLength") in
  let ext =
    if as_str (field image "mimeType") = "image/jpeg"
    then "jpg" else "png" in
  let tmp = Printf.sprintf "lab_mean%d.%s" tex_index ext in
  let raw = Printf.sprintf "lab_mean%d.rgb" tex_index in
  write_bin tmp (String.sub bin off len);
  let code = Sys.command
      (Printf.sprintf
         "ffmpeg -y -loglevel error -i %s -vf scale=1:1 \
          -f rawvideo -pix_fmt rgb24 %s"
         (Filename.quote tmp) (Filename.quote raw)) in
  if code <> 0 then
    fail "ffmpeg mean sample failed (%d) for %s \
          (ffmpeg required, laboratory textures)" code tmp;
  let data = read_bin raw in
  (try Sys.remove tmp with _ -> ());
  (try Sys.remove raw with _ -> ());
  if String.length data < 3 then
    fail "mean sample %s truncated" raw;
  (float (Char.code data.[0]) /. 255.,
   float (Char.code data.[1]) /. 255.,
   float (Char.code data.[2]) /. 255.)

let fix_materials file =
  let d = read_bin file in
  if String.sub d 0 4 <> "glTF" then fail "%s not GLB" file;
  let jl = u32 d 12 in
  let root = parse_json (String.sub d 20 jl) in
  let bin_off = 20 + jl in
  let bl = u32 d bin_off in
  let bin = String.sub d (bin_off + 8) bl in
  let views = as_arr (field root "bufferViews") in
  let images = as_arr (field root "images") in
  let textures = as_arr (field root "textures") in
  let stripped = ref 0 and metal_fixed = ref 0
  and tinted = ref 0 in
  let materials =
    List.map (fun m ->
      if field m "emissiveFactor" <> Null then incr stripped;
      let m =
        drop_fields ["emissiveFactor"; "emissiveTexture"] m in
      let pbr = field m "pbrMetallicRoughness" in
      if pbr = Null then m
      else begin
        let pbr =
          if field pbr "metallicFactor" = Null then begin
            incr metal_fixed;
            set_field "metallicFactor" (Num 0.) pbr
          end else pbr in
        let tex = field pbr "baseColorTexture" in
        let pbr =
          if tex = Null then pbr
          else begin
            incr tinted;
            let tex_index = as_int (field tex "index") in
            let source =
              as_int (field (List.nth textures tex_index)
                        "source") in
            let (r, g, b) =
              sample_mean bin views images source in
            set_field "baseColorFactor"
              (Arr [Num r; Num g; Num b; Num 1.]) pbr
          end in
        set_field "pbrMetallicRoughness" pbr m
      end)
      (as_arr (field root "materials")) in
  if !stripped = 0 || !metal_fixed = 0 || !tinted = 0 then
    fail "%s: material fix counts %d/%d/%d (asset drift?)"
      file !stripped !metal_fixed !tinted;
  let root = set_field "materials" (Arr materials) root in
  let jbuf = Buffer.create 65536 in
  json_to_string jbuf root;
  let binout = Buffer.create bl in
  Buffer.add_string binout bin;
  write_glb file (Buffer.contents jbuf) binout;
  Printf.printf
    "playcanvas_ambient_occlusion: stripped emissive \
     from %d materials, metallicFactor 0 on %d, \
     mean-tint factor on %d (bob texture unapplied)\n%!"
    !stripped !metal_fixed !tinted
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

let () =
  let base =
    "https://raw.githubusercontent.com/playcanvas/engine/main/examples/assets/" in
  fetch (base ^ "models/laboratory.glb")
    "laboratory.glb" 6098160
    "00e9059ddab1d0326f5e12e4321d1287";
  fetch (base ^ "cubemaps/helipad-env-atlas.png")
    "helipad-env-atlas.png" 225024
    "55f5ce776dfb877294838889b1fd4fc9";
  (* laboratory body: Draco transcode, upstream
     entity scale 100 baked *)
  let argv =
    [ hb_cli (); "draco-transcode"; "laboratory.glb";
      "--out"; "laboratory_baked.glb";
      "--params"; "scale=100" ] in
  let command =
    String.concat " " (List.map Filename.quote argv) in
  Printf.printf "+ %s\n%!" command;
  (match Sys.command command with
   | 0 -> ()
   | code -> fail "hb_cli draco-transcode failed (exit %d)" code);
  fix_materials "laboratory_baked.glb";
  write_ground ();
  Printf.printf "playcanvas_ambient_occlusion: scene done\n%!"
