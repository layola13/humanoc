(* playcanvas_hdr pc-render scene extractor (OCaml glue).
   Reads the committed .humanoc part list (source of truth for
   which baked-GLB nodes belong to the example), expands each
   part's primitives to non-indexed world-space vertices
   (gen.ml already baked the entity transform chains into the
   vertex data, so node TRS is NOT re-applied), resolves the
   PBR material factors, and decodes diffuse/emissive PNG
   textures to raw RGBA for upload by pc_render_main.rt.

   PNG decode: the tree has no PNG decoder (hb_image is a
   format/plan face only), so this glue shells to ffmpeg
   (same class as gen.ml shelling to curl for asset fetch);
   missing ffmpeg fails loudly, never a substituted texture.
   Generated scene.bin is a build artifact, never committed.

   Usage:
     ocaml extract_scene.ml <example_dir> <out_scene.bin> *)

let fail fmt =
  Printf.ksprintf
    (fun m -> prerr_endline ("extract_scene: " ^ m); exit 2)
    fmt

type json =
  | Null | Bool of bool | Num of float | Str of string
  | Arr of json list | Obj of (string * json) list

(* JSON parser: same shape as examples/playcanvas_hdr/gen.ml. *)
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

let field j k =
  match j with
  | Obj fields -> (try List.assoc k fields with Not_found -> Null)
  | _ -> Null
let has_field j k = field j k <> Null
let as_arr = function Arr l -> l | _ -> []
let as_num = function Num v -> v | _ -> 0.
let as_int j = int_of_float (as_num j)
let as_str = function Str s -> s | _ -> ""

let read_bin file =
  let ic = open_in_bin file in
  let d = really_input_string ic (in_channel_length ic) in
  close_in ic; d

let u32 s o =
  Char.code s.[o]
  lor (Char.code s.[o + 1] lsl 8)
  lor (Char.code s.[o + 2] lsl 16)
  lor (Char.code s.[o + 3] lsl 24)

type glb = { root : json; bin : string }

let load_glb path =
  let d = read_bin path in
  if String.length d < 20 || String.sub d 0 4 <> "glTF" then
    fail "%s not GLB" path;
  let jl = u32 d 12 in
  let root = parse_json (String.sub d 20 jl) in
  let bin_off = 20 + jl in
  let bl = u32 d bin_off in
  { root; bin = String.sub d (bin_off + 8) bl }

(* Accessor reader: float vec or scalar index, honouring
   bufferView byteStride. Loud on anything else. *)
let accessor g ai =
  let acc = List.nth (as_arr (field g.root "accessors")) ai in
  let view =
    List.nth (as_arr (field g.root "bufferViews"))
      (as_int (field acc "bufferView")) in
  let comp = as_int (field acc "componentType") in
  let count = as_int (field acc "count") in
  let ncomp =
    match as_str (field acc "type") with
    | "SCALAR" -> 1 | "VEC2" -> 2 | "VEC3" -> 3 | "VEC4" -> 4
    | t -> fail "accessor %d type %s unsupported" ai t in
  let comp_bytes =
    match comp with 5126 | 5125 -> 4 | 5123 -> 2 | 5121 -> 1
    | c -> fail "accessor %d componentType %d unsupported" ai c in
  let stride =
    match field view "byteStride" with
    | Num v -> int_of_float v
    | _ -> ncomp * comp_bytes in
  let base =
    as_int (field view "byteOffset")
    + as_int (field acc "byteOffset") in
  (comp, count, ncomp, stride, base)

let acc_float g ai idx comp_i =
  let (comp, _, _, stride, base) = accessor g ai in
  if comp <> 5126 then fail "accessor %d not float" ai;
  let o = base + idx * stride + comp_i * 4 in
  Int32.float_of_bits (Int32.of_int (u32 g.bin o))

let acc_index g ai idx =
  let (comp, _, _, stride, base) = accessor g ai in
  let o = base + idx * stride in
  match comp with
  | 5125 -> u32 g.bin o
  | 5123 -> Char.code g.bin.[o] lor (Char.code g.bin.[o + 1] lsl 8)
  | 5121 -> Char.code g.bin.[o]
  | c -> fail "index accessor %d componentType %d" ai c

(* ---- output package ---- *)
let out = Buffer.create (16 * 1024 * 1024)
let put_u32 v =
  for i = 0 to 3 do
    Buffer.add_char out (Char.chr ((v lsr (8 * i)) land 0xff))
  done
let put_i32 v = put_u32 (if v < 0 then v + 0x100000000 else v)
let put_f32 v =
  let b = Int32.bits_of_float v in
  for i = 0 to 3 do
    Buffer.add_char out
      (Char.chr
         (Int32.to_int
            (Int32.logand (Int32.shift_right_logical b (8 * i))
               0xffl)))
  done

type texture = { w : int; h : int; rgba : string }
let textures : texture list ref = ref []
let texture_cache : (string, int) Hashtbl.t = Hashtbl.create 32

let png_size bytes =
  if String.length bytes < 24
     || String.sub bytes 12 4 <> "IHDR" then
    fail "embedded image is not PNG (IHDR missing)";
  let be o =
    (Char.code bytes.[o] lsl 24) lor (Char.code bytes.[o + 1] lsl 16)
    lor (Char.code bytes.[o + 2] lsl 8) lor Char.code bytes.[o + 3] in
  (be 16, be 20)

let decode_png_rgba key bytes =
  match Hashtbl.find_opt texture_cache key with
  | Some idx -> idx
  | None ->
    let (w, h) = png_size bytes in
    let tmp_in = Filename.temp_file "pc_hdr_tex" ".png" in
    let tmp_out = Filename.temp_file "pc_hdr_tex" ".raw" in
    let oc = open_out_bin tmp_in in
    output_string oc bytes; close_out oc;
    let cmd =
      Printf.sprintf
        "ffmpeg -v error -y -i %s -f rawvideo -pix_fmt rgba %s"
        (Filename.quote tmp_in) (Filename.quote tmp_out) in
    if Sys.command cmd <> 0 then
      fail "ffmpeg PNG decode failed for %s (ffmpeg required, \
            no tree PNG decoder)" key;
    let rgba = read_bin tmp_out in
    Sys.remove tmp_in; Sys.remove tmp_out;
    if String.length rgba <> w * h * 4 then
      fail "%s decoded %d bytes, want %dx%dx4" key
        (String.length rgba) w h;
    let idx = List.length !textures in
    textures := !textures @ [{ w; h; rgba }];
    Hashtbl.add texture_cache key idx;
    idx

let material_texture g file mat field_name =
  let tex_ref =
    match field_name with
    | "baseColorTexture" ->
      field (field mat "pbrMetallicRoughness") "baseColorTexture"
    | _ -> field mat field_name in
  if tex_ref = Null then -1
  else
    let ti = as_int (field tex_ref "index") in
    let tex = List.nth (as_arr (field g.root "textures")) ti in
    let src = as_int (field tex "source") in
    let img = List.nth (as_arr (field g.root "images")) src in
    let mime = as_str (field img "mimeType") in
    if mime <> "image/png" then
      fail "%s image %d mime %s unsupported" file src mime;
    let view =
      List.nth (as_arr (field g.root "bufferViews"))
        (as_int (field img "bufferView")) in
    let off = as_int (field view "byteOffset") in
    let len = as_int (field view "byteLength") in
    decode_png_rgba
      (Printf.sprintf "%s#%d" file src)
      (String.sub g.bin off len)

type draw = {
  name : string;
  diffuse_tex : int;
  emissive_tex : int;
  diffuse_tint : float array;
  emissive_tint : float array;
  metalness : float;
  gloss : float;
  opacity : float;
  alpha_blend : bool;
  verts : float array; (* pos3 normal3 uv2 per vertex *)
}

let factor mat path default =
  let rec go j = function
    | [] -> j
    | k :: rest -> go (field j k) rest in
  match go mat path with
  | Arr l -> Array.of_list (List.map as_num l)
  | _ -> default

let () =
  if Array.length Sys.argv <> 3 then
    fail "usage: extract_scene.ml <example_dir> <out_scene.bin>";
  let dir = Sys.argv.(1) and out_path = Sys.argv.(2) in
  let humanoc = read_bin (dir ^ "/playcanvas_hdr.humanoc") in
  let parts =
    String.split_on_char '\n' humanoc
    |> List.filter_map (fun line ->
         if String.length line > 5
            && String.sub line 0 5 = "part=" then
           (* part=name:file@node:gltf:... ; the vignette
              billboard is a registered bob compensation for
              the blocked CameraFrame vignette pass, not pc
              scene geometry: excluded, named in the report. *)
           let body = String.sub line 5 (String.length line - 5) in
           match String.split_on_char ':' body with
           | name :: file_node :: _ ->
             (match String.split_on_char '@' file_node with
              | [file; node] ->
                if name = "vignette" then None
                else Some (name, file, node)
              | _ -> fail "bad part line %s" line)
           | _ -> fail "bad part line %s" line
         else None) in
  Printf.printf "extract: %d parts (vignette billboard excluded)\n%!"
    (List.length parts);
  let glb_cache : (string, glb) Hashtbl.t = Hashtbl.create 4 in
  let get_glb file =
    match Hashtbl.find_opt glb_cache file with
    | Some g -> g
    | None ->
      let g = load_glb (dir ^ "/" ^ file) in
      Hashtbl.add glb_cache file g; g in
  let draws = ref [] in
  let bbox = Array.make 6 0. in
  let first_vert = ref true in
  List.iter (fun (name, file, node_name) ->
    let g = get_glb file in
    let nodes = as_arr (field g.root "nodes") in
    let node =
      match List.find_opt
              (fun nd -> as_str (field nd "name") = node_name)
              nodes with
      | Some nd -> nd
      | None -> fail "%s node %s not found" file node_name in
    if not (has_field node "mesh") then
      fail "%s node %s has no mesh" file node_name;
    let mesh =
      List.nth (as_arr (field g.root "meshes"))
        (as_int (field node "mesh")) in
    List.iteri (fun pi prim ->
      let attrs = field prim "attributes" in
      let pos_ai = as_int (field attrs "POSITION") in
      let norm_ai =
        if has_field attrs "NORMAL"
        then as_int (field attrs "NORMAL") else -1 in
      let uv_ai =
        if has_field attrs "TEXCOORD_0"
        then as_int (field attrs "TEXCOORD_0") else -1 in
      let idx_ai = as_int (field prim "indices") in
      let (icomp, icount, _, istride, ibase) = accessor g idx_ai in
      let (_, _, _, pstride, pbase) = accessor g pos_ai in
      let (nstride, nbase) =
        if norm_ai >= 0 then
          let (_, _, _, s, b) = accessor g norm_ai in (s, b)
        else (0, 0) in
      let (ustride, ubase) =
        if uv_ai >= 0 then
          let (_, _, _, s, b) = accessor g uv_ai in (s, b)
        else (0, 0) in
      let bin = g.bin in
      let f32_at o =
        Int32.float_of_bits (Int32.of_int (u32 bin o)) in
      let verts = Array.make (icount * 8) 0. in
      for k = 0 to icount - 1 do
        let io = ibase + k * istride in
        let vi =
          match icomp with
          | 5125 -> u32 bin io
          | 5123 ->
            Char.code bin.[io] lor (Char.code bin.[io + 1] lsl 8)
          | 5121 -> Char.code bin.[io]
          | c -> fail "index componentType %d" c in
        let o = k * 8 in
        let po = pbase + vi * pstride in
        verts.(o) <- f32_at po;
        verts.(o + 1) <- f32_at (po + 4);
        verts.(o + 2) <- f32_at (po + 8);
        if norm_ai >= 0 then begin
          let no = nbase + vi * nstride in
          verts.(o + 3) <- f32_at no;
          verts.(o + 4) <- f32_at (no + 4);
          verts.(o + 5) <- f32_at (no + 8)
        end else verts.(o + 5) <- 1.;
        if uv_ai >= 0 then begin
          let uo = ubase + vi * ustride in
          verts.(o + 6) <- f32_at uo;
          verts.(o + 7) <- f32_at (uo + 4)
        end;
        if !first_vert then begin
          first_vert := false;
          bbox.(0) <- verts.(o); bbox.(1) <- verts.(o + 1);
          bbox.(2) <- verts.(o + 2); bbox.(3) <- verts.(o);
          bbox.(4) <- verts.(o + 1); bbox.(5) <- verts.(o + 2)
        end;
        bbox.(0) <- min bbox.(0) verts.(o);
        bbox.(1) <- min bbox.(1) verts.(o + 1);
        bbox.(2) <- min bbox.(2) verts.(o + 2);
        bbox.(3) <- max bbox.(3) verts.(o);
        bbox.(4) <- max bbox.(4) verts.(o + 1);
        bbox.(5) <- max bbox.(5) verts.(o + 2)
      done;
      let mat =
        if has_field prim "material" then
          List.nth (as_arr (field g.root "materials"))
            (as_int (field prim "material"))
        else Obj [] in
      let diffuse_tint =
        factor mat ["pbrMetallicRoughness"; "baseColorFactor"]
          [|1.; 1.; 1.; 1.|] in
      let emissive_tint =
        factor mat ["emissiveFactor"] [|0.; 0.; 0.|] in
      let metallic =
        match field (field mat "pbrMetallicRoughness")
                "metallicFactor" with
        | Num v -> v | _ -> 1. in
      let roughness =
        match field (field mat "pbrMetallicRoughness")
                "roughnessFactor" with
        | Num v -> v | _ -> 1. in
      let d = {
        name = Printf.sprintf "%s/%d" name pi;
        diffuse_tex = material_texture g file mat "baseColorTexture";
        emissive_tex = material_texture g file mat "emissiveTexture";
        diffuse_tint;
        emissive_tint;
        metalness = metallic;
        gloss = 1. -. roughness;
        opacity =
          (if Array.length diffuse_tint > 3
           then diffuse_tint.(3) else 1.);
        alpha_blend = as_str (field mat "alphaMode") = "BLEND";
        verts;
      } in
      draws := d :: !draws)
      (as_arr (field mesh "primitives")))
    parts;
  let draws = List.rev !draws in
  let total_verts =
    List.fold_left (fun a d -> a + Array.length d.verts / 8) 0 draws in
  Printf.printf
    "extract: %d draws, %d vertices, %d textures, \
     bbox [%.1f %.1f %.1f]..[%.1f %.1f %.1f]\n%!"
    (List.length draws) total_verts (List.length !textures)
    bbox.(0) bbox.(1) bbox.(2) bbox.(3) bbox.(4) bbox.(5);
  List.iter (fun d ->
    Printf.printf
      "draw %s verts=%d diffuse_tex=%d emissive_tex=%d \
       tint=%.3f,%.3f,%.3f,%.3f emissive=%.3f,%.3f,%.3f \
       metal=%.3f gloss=%.3f blend=%b\n%!"
      d.name (Array.length d.verts / 8) d.diffuse_tex
      d.emissive_tex
      d.diffuse_tint.(0) d.diffuse_tint.(1) d.diffuse_tint.(2)
      d.opacity
      d.emissive_tint.(0) d.emissive_tint.(1) d.emissive_tint.(2)
      d.metalness d.gloss d.alpha_blend) draws;
  Buffer.add_string out "HPC1";
  put_u32 (List.length !textures);
  put_u32 (List.length draws);
  List.iter (fun t ->
    put_u32 t.w; put_u32 t.h; Buffer.add_string out t.rgba)
    !textures;
  List.iter (fun d ->
    put_u32 (Array.length d.verts / 8);
    put_i32 d.diffuse_tex;
    put_i32 d.emissive_tex;
    for c = 0 to 3 do
      put_f32 (if c < Array.length d.diffuse_tint
               then d.diffuse_tint.(c) else 1.)
    done;
    for c = 0 to 2 do
      put_f32 (if c < Array.length d.emissive_tint
               then d.emissive_tint.(c) else 0.)
    done;
    put_f32 d.metalness;
    put_f32 d.gloss;
    put_f32 d.opacity;
    Array.iter put_f32 d.verts) draws;
  let oc = open_out_bin out_path in
  output_string oc (Buffer.contents out);
  close_out oc;
  Printf.printf "extract: wrote %s (%d bytes)\n%!" out_path
    (Buffer.length out)
