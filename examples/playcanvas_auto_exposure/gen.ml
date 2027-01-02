(* Generator for examples/playcanvas_auto_exposure.
   PlayCanvas camera-frame/auto-exposure semantic copy
   (engine MIT; map "De Dust 2 with Real Light" Sketchfab
   CC BY 4.0, credited in upstream example.mjs). True
   asset, pinned fetch size+md5, never committed, no
   procedural proxy for the map:
   - fps-map.glb (11 part nodes, KHR_materials_unlit,
     baked-lighting JPEG textures, no Draco/WebP): copied
     to fps_map_baked.glb with the full transform chain
     baked into POSITION/NORMAL bytes in place (upstream
     entity scale 2 over Sketchfab_model
     x fbx x part node matrices, parsed from the asset
     JSON, census-checked), node matrices patched to
     identity, and each unlit material rewritten as
     emissiveTexture = its own baseColorTexture (bob has
     no unlit axis; baked lighting then reads verbatim
     under the path tracer). Vertex/UV/texture bytes are
     otherwise verbatim.
   - morning-env-atlas.png: pinned fetch verified; the
     env-atlas sky/IBL is registered in main.rt (bob has
     no env-atlas sampling), not decoded here. The bright
     doorway sky is a backdrop plane (below).
   - sky.glb: pale emissive plane far behind the arch
     doorway compensating the morning env-atlas sky seen
     through the gate (upstream skyboxMip 0, highlight
     multiplier 50, exposure 0.4 + auto exposure).
   Camera upstream: character (5,2,10) + camera local
   (0,0.5,0), fov 90, far 100 (see .humanoc, bob z-up
   (x,-z,y)). Physics/Ammo + first-person controller are
   registered blocked in main.rt/.humanoc; static frame.
   Run: (cd examples/playcanvas_auto_exposure && ocaml gen.ml) *)
#load "unix.cma";;

let fail fmt =
  Printf.ksprintf
    (fun msg ->
       prerr_endline ("playcanvas_auto_exposure gen: " ^ msg); exit 1)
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
    Printf.printf "playcanvas_auto_exposure: %s cached (size+md5 ok)\n%!"
      name
  else begin
    Printf.printf "playcanvas_auto_exposure: fetching %s\n%!" url;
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

let f32 s o = Int32.float_of_bits (Int32.of_int (u32 s o))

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

(* ---- minimal JSON parser (GLB JSON chunk only) ---- *)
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
         | 'u' -> i := !i + 4; Buffer.add_char buf '?'
         | c -> Buffer.add_char buf c);
        incr i
      end else begin
        Buffer.add_char buf s.[!i]; incr i
      end
    done;
    incr i; Buffer.contents buf
  in value ()

let field j k =
  match j with
  | Obj fields -> (try List.assoc k fields with Not_found -> Null)
  | _ -> Null

let as_arr = function Arr l -> l | _ -> []
let as_num = function Num v -> v | _ -> 0.
let as_int j = int_of_float (as_num j)
let as_str = function Str s -> s | _ -> ""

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
    [| 1.; 0.; 0.; 0.; 0.; 1.; 0.; 0.;
       0.; 0.; 1.; 0.; 0.; 0.; 0.; 1. |]

(* upstream entity scale 2; euler (-90,0,0) is NOT
   baked: probed both signs lay the map on its side
   (verify bbox height along bob y, z -24..31), while
   the Sketchfab x fbx x part chain alone is already
   Y-up (bbox z 0..12.1, arch doors upright matching
   thumbnail) -- container instantiation evidently
   already accounts for the rotation. Registered
   deviation, thumbnail-framing evidence in .humanoc. *)
let entity_matrix =
  [| 2.; 0.; 0.; 0.; 0.; 2.; 0.; 0.;
     0.; 0.; 2.; 0.; 0.; 0.; 0.; 1. |]

let replace_all_counted s needle make =
  let n = String.length s and m = String.length needle in
  let buf = Buffer.create (n + 1024) in
  let count = ref 0 and i = ref 0 in
  while !i < n do
    if !i + m <= n && String.sub s !i m = needle then begin
      Buffer.add_string buf (make !count);
      incr count; i := !i + m
    end else begin
      Buffer.add_char buf s.[!i]; incr i
    end
  done;
  (Buffer.contents buf, !count)

let bake_map () =
  let d = read_bin "fps-map.glb" in
  if String.sub d 0 4 <> "glTF" then fail "fps-map.glb not GLB";
  let jl = u32 d 12 in
  let json_text = String.sub d 20 jl in
  let bin_off = 20 + jl in
  let bl = u32 d bin_off in
  let bin = Bytes.of_string (String.sub d (bin_off + 8) bl) in
  let root = parse_json json_text in
  let nodes = as_arr (field root "nodes") in
  let meshes = as_arr (field root "meshes") in
  let accessors = as_arr (field root "accessors") in
  let views = as_arr (field root "bufferViews") in
  let materials = as_arr (field root "materials") in
  if List.length meshes <> 11 || List.length materials <> 11 then
    fail "fps-map census drift: %d meshes %d materials, want 11/11"
      (List.length meshes) (List.length materials);
  (* parent map + world matrix per node *)
  let parent = Array.make (List.length nodes) (-1) in
  List.iteri (fun i node ->
    List.iter (fun c -> parent.(as_int c) <- i)
      (as_arr (field node "children"))) nodes;
  let rec world i =
    let m = node_matrix (List.nth nodes i) in
    if parent.(i) < 0 then mat_mul entity_matrix m
    else mat_mul (world parent.(i)) m
  in
  let accessor_range ai =
    let acc = List.nth accessors ai in
    let view = List.nth views (as_int (field acc "bufferView")) in
    let off = as_int (field view "byteOffset")
              + as_int (field acc "byteOffset") in
    (off, as_int (field acc "count"))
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
    Int32.float_of_bits (Int32.of_int (u32 (Bytes.unsafe_to_string bin) off)) in
  let baked = ref 0 in
  List.iteri (fun ni node ->
    match field node "mesh" with
    | Num _ ->
      let mesh = List.nth meshes (as_int (field node "mesh")) in
      let m = world ni in
      List.iter (fun prim ->
        let attrs = field prim "attributes" in
        let (poff, pcount) =
          accessor_range (as_int (field attrs "POSITION")) in
        for v = 0 to pcount - 1 do
          let o = poff + v * 12 in
          let (x, y, z) = mat_apply m
              (get_f32 o, get_f32 (o + 4), get_f32 (o + 8)) in
          put_f32 o x; put_f32 (o + 4) y; put_f32 (o + 8) z
        done;
        let (noff, ncount) =
          accessor_range (as_int (field attrs "NORMAL")) in
        for v = 0 to ncount - 1 do
          let o = noff + v * 12 in
          let (x, y, z) = mat_normal m
              (get_f32 o, get_f32 (o + 4), get_f32 (o + 8)) in
          put_f32 o x; put_f32 (o + 4) y; put_f32 (o + 8) z
        done;
        baked := !baked + pcount)
        (as_arr (field mesh "primitives"));
      Printf.printf
        "playcanvas_auto_exposure: baked node %s\n%!"
        (as_str (field node "name"))
    | _ -> ()) nodes;
  (* node matrices -> identity (same-length space padding) *)
  let (json_text, nmat) =
    replace_all_counted json_text "\"matrix\":[" (fun _ ->
      "\"matrix\":[") in
  ignore nmat;
  let json_text =
    let buf = Buffer.create (String.length json_text) in
    let n = String.length json_text and i = ref 0 in
    let needle = "\"matrix\":[" in
    let m = String.length needle in
    while !i < n do
      if !i + m <= n && String.sub json_text !i m = needle then begin
        let j = ref (!i + m) in
        while !j < n && json_text.[!j] <> ']' do incr j done;
        let inner = !j - (!i + m) in
        let ident = "1,0,0,0,0,1,0,0,0,0,1,0,0,0,0,1" in
        Buffer.add_string buf needle;
        Buffer.add_string buf ident;
        for _ = String.length ident + 1 to inner do
          Buffer.add_char buf ' '
        done;
        i := !j
      end else begin
        Buffer.add_char buf json_text.[!i]; incr i
      end
    done;
    Buffer.contents buf
  in
  (* unlit -> emissiveTexture (own baseColor index, in order) *)
  let (json_text, nunlit) =
    replace_all_counted json_text
      "\"extensions\":{\"KHR_materials_unlit\":{}},"
      (fun k ->
         Printf.sprintf
           "\"emissiveFactor\":[0.9,0.9,0.9],\
            \"emissiveTexture\":{\"index\":%d}," k) in
  if nunlit <> 11 then
    fail "unlit material count %d, want 11" nunlit;
  let (json_text, npbr) =
    replace_all_counted json_text
      "\"pbrMetallicRoughness\":{\"baseColorTexture\""
      (fun _ ->
         "\"pbrMetallicRoughness\":{\
          \"baseColorFactor\":[0.15,0.15,0.15,1],\
          \"baseColorTexture\"") in
  if npbr <> 11 then fail "pbr material count %d, want 11" npbr;
  let binout = Buffer.create bl in
  Buffer.add_bytes binout bin;
  write_glb "fps_map_baked.glb" json_text binout;
  Printf.printf
    "playcanvas_auto_exposure: fps_map_baked.glb written (%d verts)\n%!"
    !baked

(* ---- sky plane behind the doorway ---- *)
let write_sky () =
  let pos = Buffer.create 64 and nor = Buffer.create 64
  and uv = Buffer.create 64 and idx = Buffer.create 64 in
  (* plane at PC z=-60 facing +z (camera), x[-70,70] y[-10,60] *)
  List.iter (fun (x, y, u, v) ->
    add_f32 pos x; add_f32 pos y; add_f32 pos (-60.);
    add_f32 nor 0.; add_f32 nor 0.; add_f32 nor 1.;
    add_f32 uv u; add_f32 uv v)
    [ (-70., -10., 0., 1.); (70., -10., 1., 1.);
      (70., 60., 1., 0.); (-70., 60., 0., 0.) ];
  List.iter (add_u32 idx) [0; 1; 2; 0; 2; 3];
  let binout = Buffer.create 512 in
  let offsets = ref [] in
  List.iter (fun b ->
    offsets := Buffer.length binout :: !offsets;
    Buffer.add_buffer binout b; pad4 binout '\000')
    [pos; nor; uv; idx];
  let offs = List.rev !offsets in
  let lens = List.map Buffer.length [pos; nor; uv; idx] in
  let view_json =
    String.concat ","
      (List.map2 (fun o l ->
         Printf.sprintf
           "{\"buffer\":0,\"byteOffset\":%d,\"byteLength\":%d}" o l)
         offs lens) in
  let json = Printf.sprintf
      "{\"asset\":{\"version\":\"2.0\",\"generator\":\
       \"humanoc playcanvas_auto_exposure gen sky\"},\
       \"scene\":0,\"scenes\":[{\"nodes\":[0]}],\
       \"nodes\":[{\"name\":\"sky\",\"mesh\":0}],\
       \"meshes\":[{\"name\":\"sky\",\"primitives\":[{\"attributes\":\
       {\"POSITION\":0,\"NORMAL\":1,\"TEXCOORD_0\":2},\
       \"indices\":3,\"material\":0}]}],\
       \"materials\":[{\"name\":\"sky\",\"doubleSided\":true,\
       \"emissiveFactor\":[0.75,0.85,0.95],\
       \"pbrMetallicRoughness\":{\"baseColorFactor\":\
       [0.75,0.85,0.95,1],\"metallicFactor\":0,\
       \"roughnessFactor\":1}}],\
       \"accessors\":[\
       {\"bufferView\":0,\"componentType\":5126,\"count\":4,\
       \"type\":\"VEC3\",\"min\":[-70,-10,-60],\"max\":[70,60,-60]},\
       {\"bufferView\":1,\"componentType\":5126,\"count\":4,\
       \"type\":\"VEC3\"},\
       {\"bufferView\":2,\"componentType\":5126,\"count\":4,\
       \"type\":\"VEC2\"},\
       {\"bufferView\":3,\"componentType\":5125,\"count\":6,\
       \"type\":\"SCALAR\"}],\
       \"bufferViews\":[%s],\"buffers\":[{\"byteLength\":%d}]}"
      view_json (Buffer.length binout) in
  write_glb "sky.glb" json binout;
  print_endline "playcanvas_auto_exposure: sky.glb written"

let () =
  fetch
    "https://raw.githubusercontent.com/playcanvas/engine/main/examples/assets/models/fps-map.glb"
    "fps-map.glb" 10337532 "f50b50aed94a8811cc8f6c7e0de5c8a9";
  fetch
    "https://raw.githubusercontent.com/playcanvas/engine/main/examples/assets/cubemaps/morning-env-atlas.png"
    "morning-env-atlas.png" 205402
    "68ea41dac30326c18ddc87a386951402";
  bake_map ();
  write_sky ();
  print_endline "playcanvas_auto_exposure: fps_map_baked/sky ready"
