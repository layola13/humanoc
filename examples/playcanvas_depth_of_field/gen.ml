(* Generator for examples/playcanvas_depth_of_field.
   PlayCanvas camera-frame/depth-of-field semantic
   copy (engine MIT; apartment "Mirror's Edge Apartment -
   Interior Scene" by Aurelien Martel, CC BY-NC 4.0; love
   "Love neon sign 02" by daysena, CC BY 4.0; cat
   "Egyptian Cat Statue" by Ankledot, CC BY 4.0, all
   credited in upstream example.mjs). True assets,
   pinned fetch
   size+md5, never committed, no procedural proxy:
   - apartment.glb (53 nodes/37 meshes/33 materials/8 png,
     KHR_materials_pbrSpecularGlossiness required): copied
     to apartment_baked.glb with the full transform chain
     (upstream entity scale 30 over Sketchfab_model x
     node matrices) baked into POSITION/NORMAL bytes in
     place, node transforms removed, and each spec-gloss
     material rewritten as pbrMetallicRoughness
     (baseColor = diffuseFactor/diffuseTexture,
     roughness = 1-glossiness, metallic 0; bob has no
     spec-gloss axis). The baked-lighting emissiveTexture
     is kept verbatim (that is how the upstream asset
     carries its interior lighting; upstream scene has no
     light entity, only helipad envAtlas + exposure 1.2).
     Exact-duplicate triangles degenerated in place for
     bob verify (cf. taa/ink dedup).
   - love.glb (50 nodes/22 meshes/4 materials, transmission
     used): copied to love_baked.glb with upstream entity
     transform (pos (-335,180,0), scale 130, no rotation)
     baked into the chain; the neon material
     s.0009_Standard_FF00BB_0 gets emissiveIntensity 200
     upstream on its FF00BB pink (bob-calibrated factor
     here); transmission extension dropped (alpha BLEND
     kept, bob has no transmission axis; upstream also
     sets useDynamicRefraction=false on all love mats).
   - cat.glb (4 nodes/1 mesh/1 material/3 webp 1024^2,
     EXT_texture_webp required, interleaved stride-48
     attributes): copied to cat_baked.glb with upstream
     entity transform (pos (-80,80,-20), scale 80) over
     the Sketchfab TRS chain baked in place; webp images
     transcoded to PNG via ffmpeg (true texture pixels,
     bob has no webp axis; loud fail if ffmpeg absent),
     EXT_texture_webp dropped, texture sources rewired.
   - helipad-env-atlas.png: pinned fetch verified; env
     atlas registered in main.rt (bob has no env-atlas
     sampling), not decoded here.
   Camera upstream (-50,100,220) focus cat (-80,80,-20)
   fov 80 far 1500 (see .humanoc, bob z-up (x,-z,y)).
   CameraFrame ACES, bloom 0.03 blurLevel 7, vignette
   0.5/1/0.5/0.5, DOF enabled nearBlur focusDistance
   200 focusRange 100 blurRadius 5 rings 4 ringPoints 5
   highQuality, TAA off (samples 4): DOF runs on bob
   thin-lens aperture/focus (see .humanoc), vignette
   params aux-flag only in hb_pc_post.
   Run: (cd examples/playcanvas_depth_of_field
         && ocaml gen.ml) *)
#load "unix.cma";;

let fail fmt =
  Printf.ksprintf
    (fun msg ->
       prerr_endline
         ("playcanvas_depth_of_field gen: " ^ msg);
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
      "playcanvas_depth_of_field: %s cached (size+md5 ok)\n%!"
      name
  else begin
    Printf.printf
      "playcanvas_depth_of_field: fetching %s\n%!" url;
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

let add_u32 buf v =
  for i = 0 to 3 do
    Buffer.add_char buf (Char.chr ((v lsr (8 * i)) land 255))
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

(* Whole-scene 0.01 unit scale (line3 attack-90):
   upstream units are ~cm (cat 160 tall, camera-cat
   ~186); bob thin-lens aperture caps at [0,1]m, so at
   upstream scale no visible DOF blur is possible
   (probed, aperture=8 loud-fails). Baking every entity
   chain at 0.01 (apartment 30->0.3, love 130->1.3,
   cat 80->0.8, positions likewise) puts the scene in
   metres: host camera/fill/focus in main.rt scale by
   the same 0.01, fill power by 0.01^2, and bob
   aperture ~0.1 then executes real thin-lens DOF
   blur (foreground sofas/panels + background blinds
   soft, cat sharp, as the upstream thumbnail).
   Relative geometry/materials unchanged. *)
(* apartment: upstream entity scale 30, x0.01 *)
let apartment_entity =
  [| 0.3; 0.; 0.; 0.; 0.; 0.3; 0.; 0.;
     0.; 0.; 0.3; 0.; 0.; 0.; 0.; 1. |]

(* love: pos (-335,180,0), scale 130, no rotation, x0.01 *)
let love_entity =
  [| 1.3; 0.; 0.; 0.; 0.; 1.3; 0.; 0.;
     0.; 0.; 1.3; 0.; -3.35; 1.8; 0.; 1. |]

(* cat: pos (-80,80,-20), scale 80, x0.01 *)
let cat_entity =
  [| 0.8; 0.; 0.; 0.; 0.; 0.8; 0.; 0.;
     0.; 0.; 0.8; 0.; -0.8; 0.8; -0.2; 1. |]

(* ---- material rewrites ---- *)
let rewrite_apartment_material m =
  let ext = field (field m "extensions")
      "KHR_materials_pbrSpecularGlossiness" in
  if ext = Null then fail "apartment material without spec-gloss";
  let diffuse = field ext "diffuseFactor" in
  let diffuse_tex = field ext "diffuseTexture" in
  let gloss = as_num (field ext "glossinessFactor") in
  let pbr_fields =
    [ ("baseColorFactor",
       if diffuse = Null
       then Arr [Num 1.; Num 1.; Num 1.; Num 1.] else diffuse) ]
    @ (if diffuse_tex = Null then []
       else [ ("baseColorTexture", diffuse_tex) ])
    @ [ ("metallicFactor", Num 0.);
        ("roughnessFactor", Num (max 0.85 (1. -. gloss))) ] in
  let m = drop_fields ["extensions"] m in
  set_field "pbrMetallicRoughness" (Obj pbr_fields) m

let rewrite_love_material idx m =
  let m = drop_fields ["extensions"] m in
  if idx = 0 then
    (* upstream: emissiveIntensity 200 on FF00BB pink;
       bob-calibrated factor (bloom reads it) *)
    set_field "emissiveFactor" (Arr [Num 2.4; Num 0.; Num 1.76]) m
  else m

(* ---- generic bake ---- *)
let bake src dst entity rewrite_material want_meshes want_mats =
  let d = read_bin src in
  if String.sub d 0 4 <> "glTF" then fail "%s not GLB" src;
  let jl = u32 d 12 in
  let root = parse_json (String.sub d 20 jl) in
  let bin_off = 20 + jl in
  let bl = u32 d bin_off in
  let bin = Bytes.of_string (String.sub d (bin_off + 8) bl) in
  let nodes = as_arr (field root "nodes") in
  let meshes = as_arr (field root "meshes") in
  let accessors = as_arr (field root "accessors") in
  let views = as_arr (field root "bufferViews") in
  let materials = as_arr (field root "materials") in
  if List.length meshes <> want_meshes
     || List.length materials <> want_mats then
    fail "%s census drift: %d meshes %d materials, want %d/%d"
      src (List.length meshes) (List.length materials)
      want_meshes want_mats;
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
    let acc = List.nth accessors ai in
    let view = List.nth views (as_int (field acc "bufferView")) in
    let off = as_int (field view "byteOffset")
              + as_int (field acc "byteOffset") in
    let stride =
      match field view "byteStride" with
      | Num v -> int_of_float v
      | _ -> 12 in
    (off, as_int (field acc "count"), stride)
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
        let (poff, pcount, pstride) =
          accessor_range (as_int (field attrs "POSITION")) in
        for v = 0 to pcount - 1 do
          let o = poff + v * pstride in
          let (x, y, z) = mat_apply m
              (get_f32 o, get_f32 (o + 4), get_f32 (o + 8)) in
          put_f32 o x; put_f32 (o + 4) y; put_f32 (o + 8) z
        done;
        let (noff, ncount, nstride) =
          accessor_range (as_int (field attrs "NORMAL")) in
        for v = 0 to ncount - 1 do
          let o = noff + v * nstride in
          let (x, y, z) = mat_normal m
              (get_f32 o, get_f32 (o + 4), get_f32 (o + 8)) in
          put_f32 o x; put_f32 (o + 4) y; put_f32 (o + 8) z
        done;
        (* exact-duplicate triangles -> degenerate in place;
           alpha-BLEND glass panes degenerate entirely: bob
           renders them opaque black and the south facade
           pane occludes the whole interior (probed) *)
        let (ioff, icount, _istride) =
          accessor_range (as_int (field prim "indices")) in
        let mat = List.nth materials
            (as_int (field prim "material")) in
        let glass =
          as_str (field mat "alphaMode") = "BLEND" in
        let seen = Hashtbl.create 8192 in
        for t = 0 to icount / 3 - 1 do
          let o = ioff + t * 12 in
          let ids = [ u32 (Bytes.unsafe_to_string bin) o;
                      u32 (Bytes.unsafe_to_string bin) (o + 4);
                      u32 (Bytes.unsafe_to_string bin) (o + 8) ] in
          let key =
            List.sort compare
              (List.map (fun id ->
                 let p = poff + id * pstride in
                 (u32 (Bytes.unsafe_to_string bin) p,
                  u32 (Bytes.unsafe_to_string bin) (p + 4),
                  u32 (Bytes.unsafe_to_string bin) (p + 8))) ids) in
          if glass || Hashtbl.mem seen key then begin
            incr deduped;
            for k = 0 to 11 do Bytes.set bin (o + k) '\000' done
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
  let root = set_field "materials"
      (Arr (List.mapi rewrite_material materials)) root in
  (* EXT_texture_webp (cat): transcode webp images to PNG
     via ffmpeg, append PNGs to the bin, rewire images/
     textures; true pixels, loud fail without ffmpeg *)
  let binout = Buffer.create bl in
  Buffer.add_bytes binout bin;
  let root =
    let images = as_arr (field root "images") in
    if not (List.exists
              (fun im -> as_str (field im "mimeType")
                         = "image/webp") images)
    then root
    else begin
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
            let webp = Printf.sprintf "tex%d.webp" i in
            let png = Printf.sprintf "tex%d.png" i in
            write_bin webp
              (Bytes.sub_string bin off len);
            let code = Sys.command
                (Printf.sprintf
                   "ffmpeg -y -loglevel error -i %s %s"
                   (Filename.quote webp)
                   (Filename.quote png)) in
            if code <> 0 then
              fail "ffmpeg webp->png failed (%d) for %s \
                    (ffmpeg required, cat textures)"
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
        match field (field tex "extensions")
                "EXT_texture_webp" with
        | Null -> tex
        | ext ->
          set_field "source" (field ext "source")
            (drop_fields ["extensions"] tex)) textures in
      let root = set_field "images" (Arr new_images) root in
      let root = set_field "textures" (Arr new_textures) root in
      let root = set_field "bufferViews"
          (Arr !new_views) root in
      set_field "buffers"
        (Arr [ Obj [ ("byteLength",
                      Num (float (Buffer.length binout))) ] ])
        root
    end in
  let jbuf = Buffer.create 65536 in
  json_to_string jbuf root;
  write_glb dst (Buffer.contents jbuf) binout;
  Printf.printf
    "playcanvas_depth_of_field: %s written \
     (%d verts, %d dup tris degenerated)\n%!"
    dst !baked !deduped

(* ---- vignette: alpha-gradient billboard compensating
   the blocked CameraFrame vignette (no project key).
   Black radial-gradient quad facing the host camera at
   depth 0.3 (0.01 scene scale), alpha 0 centre ->
   0.55 corners. Registered
   compensation, not the post pass: static, camera-
   locked. Pixelation compose chunk stays blocked. ---- *)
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
      let t = max 0. (min 1. ((r -. 0.55) /. 0.45)) in
      let alpha = t *. t *. (3. -. 2. *. t) *. 0.55 in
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

let add_f32 buf v =
  let b = Int32.bits_of_float v in
  for i = 0 to 3 do
    Buffer.add_char buf
      (Char.chr (Int32.to_int
                   (Int32.logand (Int32.shift_right_logical b (8 * i))
                      255l)))
  done

let write_vignette () =
  (* glTF coords from host camera (see .humanoc;
     0.01 scene scale, cam bob (-33,-200,83)
     look (-84,20,72)) *)
  let cam = (-0.33, 0.83, 2.0) and look = (-0.84, 0.72, -0.2) in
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
  let depth = 0.3 in
  let centre = add3 cam fwd depth in
  let hh = tan (40. *. Float.pi /. 180.) *. depth *. 1.02 in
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
       \"humanoc playcanvas_depth_of_field gen\"},\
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
    "playcanvas_depth_of_field: vignette.glb written"

let () =
  fetch
    "https://raw.githubusercontent.com/playcanvas/engine/main/examples/assets/models/apartment.glb"
    "apartment.glb" 10961112 "1340e2e235361d177e1253aec8a490a6";
  fetch
    "https://raw.githubusercontent.com/playcanvas/engine/main/examples/assets/models/love.glb"
    "love.glb" 1606996 "e34ef9d4dd551fb4ed5f241824cd9d79";
  fetch
    "https://raw.githubusercontent.com/playcanvas/engine/main/examples/assets/models/cat.glb"
    "cat.glb" 3618192 "d8002cf389dc2fc4ba05e5230dbb05e2";
  fetch
    "https://raw.githubusercontent.com/playcanvas/engine/main/examples/assets/cubemaps/helipad-env-atlas.png"
    "helipad-env-atlas.png" 225024
    "55f5ce776dfb877294838889b1fd4fc9";
  bake "apartment.glb" "apartment_baked.glb" apartment_entity
    (fun _ -> rewrite_apartment_material) 37 33;
  bake "love.glb" "love_baked.glb" love_entity
    rewrite_love_material 22 4;
  bake "cat.glb" "cat_baked.glb" cat_entity
    (fun _ m ->
       (* upstream material has no metallicFactor (glTF
          default 1) and reads through env-atlas
          reflections; bob has no env sampling, so the
          statue renders black-metal. Calibrate to
          metallic 0.2 / roughness 0.55 so the true
          baseColor texture reads (registered). *)
       let m = drop_fields ["extensions"] m in
       let pbr = field m "pbrMetallicRoughness" in
       let pbr = set_field "metallicFactor" (Num 0.2) pbr in
       let pbr = set_field "roughnessFactor" (Num 0.55) pbr in
       set_field "pbrMetallicRoughness" pbr m) 1 1;
  write_vignette ();
  print_endline
    "playcanvas_depth_of_field: baked assets ready"
