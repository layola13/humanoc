(* ---- minimal JSON (catapult GLB) ---- *)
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
let nums j = List.map as_num (as_arr j)

let drop_fields keys = function
  | Obj fields ->
    Obj (List.filter (fun (k, _) -> not (List.mem k keys)) fields)
  | j -> j

let set_field key v = function
  | Obj fields ->
    Obj ((key, v) :: List.filter (fun (k, _) -> k <> key) fields)
  | j -> j

(* ---- matrices ---- *)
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

let mat_trs t q s =
  let (x, y, z, w) =
    match q with [ x; y; z; w ] -> (x, y, z, w) | _ -> (0., 0., 0., 1.) in
  let (sx, sy, sz) =
    match s with [ a; b; c ] -> (a, b, c) | _ -> (1., 1., 1.) in
  let (tx, ty, tz) =
    match t with [ a; b; c ] -> (a, b, c) | _ -> (0., 0., 0.) in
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
  r.(0) <- r.(0) *. sx; r.(1) <- r.(1) *. sx; r.(2) <- r.(2) *. sx;
  r.(4) <- r.(4) *. sy; r.(5) <- r.(5) *. sy; r.(6) <- r.(6) *. sy;
  r.(8) <- r.(8) *. sz; r.(9) <- r.(9) *. sz; r.(10) <- r.(10) *. sz;
  r.(12) <- tx; r.(13) <- ty; r.(14) <- tz; r

(* ---- bake catapult: Shot t=0 skin + entity transform ---- *)
let bake_catapult () =
  let d = read_bin "catapult.glb" in
  if String.sub d 0 4 <> "glTF" then fail "catapult.glb not GLB";
  let jl = u32 d 12 in
  let root = parse_json (String.sub d 20 jl) in
  let bin_off = 20 + jl in
  let bl = u32 d bin_off in
  let bin = Bytes.of_string (String.sub d (bin_off + 8) bl) in
  let nodes = as_arr (field root "nodes") in
  let meshes = as_arr (field root "meshes") in
  let materials = as_arr (field root "materials") in
  let images = as_arr (field root "images") in
  let accessors = as_arr (field root "accessors") in
  let views = as_arr (field root "bufferViews") in
  Printf.printf
    "playcanvas_catapult: catapult census %d nodes %d meshes \
     %d materials %d images\n%!"
    (List.length nodes) (List.length meshes)
    (List.length materials) (List.length images);
  if List.length meshes <> 3 || List.length materials <> 3 then
    fail "catapult census drift";
  let acc_range ai =
    let acc = List.nth accessors ai in
    let view = List.nth views (as_int (field acc "bufferView")) in
    let off = as_int (field view "byteOffset")
              + as_int (field acc "byteOffset") in
    let stride =
      match field view "byteStride" with
      | Num v -> int_of_float v | _ -> 0 in
    (off, as_int (field acc "count"), stride,
     as_int (field acc "componentType")) in
  let get_f32 off =
    Int32.float_of_bits
      (Int32.of_int (u32 (Bytes.unsafe_to_string bin) off)) in
  let put_f32 off v =
    let b = Int32.bits_of_float v in
    for i = 0 to 3 do
      Bytes.set bin (off + i)
        (Char.chr (Int32.to_int
                     (Int32.logand
                        (Int32.shift_right_logical b (8 * i)) 0xffl)))
    done in
  (* node TRS, Shot clip sampled at t=0 *)
  let nn = List.length nodes in
  let parent = Array.make nn (-1) in
  List.iteri (fun i node ->
    List.iter (fun c -> parent.(as_int c) <- i)
      (as_arr (field node "children"))) nodes;
  let trans = Array.of_list
      (List.map (fun n -> nums (field n "translation")) nodes) in
  let rot = Array.of_list
      (List.map (fun n -> nums (field n "rotation")) nodes) in
  let scl = Array.of_list
      (List.map (fun n -> nums (field n "scale")) nodes) in
  let anims = as_arr (field root "animations") in
  let shot =
    List.find_opt (fun a ->
      let name = as_str (field a "name") in
      let n = String.length name in
      let rec has i =
        i + 4 <= n
        && (String.sub name i 4 = "Shot" || has (i + 1)) in
      has 0) anims in
  let shot = match shot with
    | Some a -> a | None -> fail "catapult Shot clip missing" in
  let samplers = as_arr (field shot "samplers") in
  List.iter (fun ch ->
    let smp = List.nth samplers (as_int (field ch "sampler")) in
    let (toff, _, _, _) = acc_range (as_int (field smp "input")) in
    let t0 = get_f32 toff in
    if abs_float t0 > 0.001 then
      fail "Shot clip first key t=%g, want 0" t0;
    let node = as_int (field (field ch "target") "node") in
    let (ooff, _, _, _) = acc_range (as_int (field smp "output")) in
    match as_str (field (field ch "target") "path") with
    | "translation" ->
      trans.(node) <- [ get_f32 ooff; get_f32 (ooff + 4);
                        get_f32 (ooff + 8) ]
    | "rotation" ->
      rot.(node) <- [ get_f32 ooff; get_f32 (ooff + 4);
                      get_f32 (ooff + 8); get_f32 (ooff + 12) ]
    | "scale" ->
      scl.(node) <- [ get_f32 ooff; get_f32 (ooff + 4);
                      get_f32 (ooff + 8) ]
    | p -> fail "Shot clip unsupported path %s" p)
    (as_arr (field shot "channels"));
  let global = Array.make nn [||] in
  let done_ = Array.make nn false in
  let rec compute i =
    if not done_.(i) then begin
      let local =
        match field (List.nth nodes i) "matrix" with
        | Arr l when List.length l = 16 ->
          Array.of_list (List.map as_num l)
        | _ -> mat_trs trans.(i) rot.(i) scl.(i) in
      global.(i) <-
        if parent.(i) < 0 then local
        else (compute parent.(i); mat_mul global.(parent.(i)) local);
      done_.(i) <- true
    end in
  for i = 0 to nn - 1 do compute i done;
  (* entity: pos (0,14,2), yaw 166 (aimYaw 14), scale 0.026 *)
  let entity = mat_trs [ 0.; 14.; 2. ] [ 0.; 0.99255; 0.; 0.12187 ]
      [ 0.026; 0.026; 0.026 ] in
  let skin = List.hd (as_arr (field root "skins")) in
  let joints = List.map as_int (as_arr (field skin "joints")) in
  let (ibm_off, _, _, _) =
    acc_range (as_int (field skin "inverseBindMatrices")) in
  let skin_mats =
    Array.of_list (List.mapi (fun ji node ->
      let ibm = Array.init 16
          (fun k -> get_f32 (ibm_off + ji * 64 + k * 4)) in
      mat_mul entity (mat_mul global.(node) ibm)) joints) in
  let baked = ref 0 and deduped = ref 0 in
  let new_accessors = ref accessors in
  List.iter (fun mesh ->
    List.iter (fun prim ->
      let attrs = field prim "attributes" in
      let pos_acc = as_int (field attrs "POSITION") in
      let (poff, pcount, pstride0, _) = acc_range pos_acc in
      let pstride = if pstride0 = 0 then 12 else pstride0 in
      let (noff, _, nstride0, _) =
        acc_range (as_int (field attrs "NORMAL")) in
      let nstride = if nstride0 = 0 then 12 else nstride0 in
      let (joff, _, jstride0, jtype) =
        acc_range (as_int (field attrs "JOINTS_0")) in
      let jstride = if jstride0 = 0 then 8 else jstride0 in
      let (woff, _, wstride0, _) =
        acc_range (as_int (field attrs "WEIGHTS_0")) in
      let wstride = if wstride0 = 0 then 16 else wstride0 in
      let joint_at o k =
        if jtype = 5123 then u16 (Bytes.unsafe_to_string bin) (o + k * 2)
        else Char.code (Bytes.get bin (o + k)) in
      let mins = [| 1e9; 1e9; 1e9 |] and maxs = [| -1e9; -1e9; -1e9 |] in
      for v = 0 to pcount - 1 do
        let po = poff + v * pstride in
        let p = (get_f32 po, get_f32 (po + 4), get_f32 (po + 8)) in
        let no = noff + v * nstride in
        let nrm = (get_f32 no, get_f32 (no + 4), get_f32 (no + 8)) in
        let acc_p = ref (0., 0., 0.) and acc_n = ref (0., 0., 0.) in
        let wsum = ref 0. in
        for k = 0 to 3 do
          let w = get_f32 (woff + v * wstride + k * 4) in
          if w > 0. then begin
            let j = joint_at (joff + v * jstride) k in
            if j >= Array.length skin_mats then
              fail "joint index %d out of range" j;
            wsum := !wsum +. w;
            let (x, y, z) = mat_apply skin_mats.(j) p in
            let (ax, ay, az) = !acc_p in
            acc_p := (ax +. w *. x, ay +. w *. y, az +. w *. z);
            let (x, y, z) = mat_normal skin_mats.(j) nrm in
            let (ax, ay, az) = !acc_n in
            acc_n := (ax +. w *. x, ay +. w *. y, az +. w *. z)
          end
        done;
        if abs_float (!wsum -. 1.) > 0.05 then
          fail "skin weights sum %g" !wsum;
        let (x, y, z) = !acc_p in
        put_f32 po x; put_f32 (po + 4) y; put_f32 (po + 8) z;
        List.iteri (fun a v ->
          mins.(a) <- min mins.(a) v; maxs.(a) <- max maxs.(a) v)
          [ x; y; z ];
        let (x, y, z) = !acc_n in
        let l = sqrt (x *. x +. y *. y +. z *. z) in
        let (x, y, z) =
          if l = 0. then (0., 1., 0.) else (x /. l, y /. l, z /. l) in
        put_f32 no x; put_f32 (no + 4) y; put_f32 (no + 8) z
      done;
      new_accessors :=
        List.mapi (fun ai acc ->
          if ai <> pos_acc then acc
          else
            set_field "min"
              (Arr (List.map (fun v -> Num v) (Array.to_list mins)))
              (set_field "max"
                 (Arr (List.map (fun v -> Num v) (Array.to_list maxs)))
                 acc)) !new_accessors;
      (* exact-duplicate triangles -> degenerate (bob verify) *)
      let (ioff, icount, _, itype) =
        acc_range (as_int (field prim "indices")) in
      let idx_at t k =
        if itype = 5125 then
          u32 (Bytes.unsafe_to_string bin) (ioff + (t * 3 + k) * 4)
        else u16 (Bytes.unsafe_to_string bin) (ioff + (t * 3 + k) * 2) in
      let seen = Hashtbl.create 8192 in
      for t = 0 to icount / 3 - 1 do
        let key =
          List.sort compare
            (List.map (fun k ->
               let p = poff + idx_at t k * pstride in
               (u32 (Bytes.unsafe_to_string bin) p,
                u32 (Bytes.unsafe_to_string bin) (p + 4),
                u32 (Bytes.unsafe_to_string bin) (p + 8)))
               [ 0; 1; 2 ]) in
        if Hashtbl.mem seen key then begin
          incr deduped;
          let bytes = if itype = 5125 then 12 else 6 in
          for k = 0 to bytes - 1 do
            Bytes.set bin (ioff + t * bytes + k) '\000'
          done
        end else Hashtbl.add seen key ()
      done;
      baked := !baked + pcount)
      (as_arr (field mesh "primitives"))) meshes;
  let root =
    drop_fields
      [ "extensionsUsed"; "extensionsRequired"; "skins";
        "animations" ] root in
  let root = set_field "accessors" (Arr !new_accessors) root in
  let root = set_field "nodes"
      (Arr (List.map
              (drop_fields
                 [ "matrix"; "translation"; "rotation"; "scale";
                   "skin" ]) nodes)) root in
  let root = set_field "meshes"
      (Arr (List.map (fun mesh ->
         set_field "primitives"
           (Arr (List.map (fun prim ->
              set_field "attributes"
                (drop_fields [ "JOINTS_0"; "WEIGHTS_0" ]
                   (field prim "attributes")) prim)
              (as_arr (field mesh "primitives")))) mesh) meshes)) root in
  (* bob part path reads baseColorFactor, not texture
     (probed): wood/hay factor colours, textures kept *)
  let root = set_field "materials"
      (Arr (List.mapi (fun i m ->
         let m = drop_fields [ "extensions" ] m in
         let factor =
           if i = 2 then Arr [ Num 0.65; Num 0.55; Num 0.30; Num 1. ]
           else Arr [ Num 0.42; Num 0.30; Num 0.19; Num 1. ] in
         set_field "pbrMetallicRoughness"
           (set_field "baseColorFactor" factor
              (field m "pbrMetallicRoughness")) m) materials)) root in
  (* webp -> PNG via ffmpeg, append, rewire *)
  let binout = Buffer.create bl in
  Buffer.add_bytes binout bin;
  let new_views = ref views in
  let new_images =
    List.mapi (fun i im ->
      if as_str (field im "mimeType") <> "image/webp" then im
      else begin
        let view = List.nth views (as_int (field im "bufferView")) in
        let off = as_int (field view "byteOffset") in
        let len = as_int (field view "byteLength") in
        let webp = Printf.sprintf "ctex%d.webp" i in
        let png = Printf.sprintf "ctex%d.png" i in
        write_bin webp (Bytes.sub_string bin off len);
        let code = Sys.command
            (Printf.sprintf "ffmpeg -y -loglevel error -i %s %s"
               (Filename.quote webp) (Filename.quote png)) in
        if code <> 0 then
          fail "ffmpeg webp->png failed (%d) for %s" code webp;
        let data = read_bin png in
        (try Sys.remove webp with _ -> ());
        (try Sys.remove png with _ -> ());
        pad4 binout '\000';
        let png_off = Buffer.length binout in
        Buffer.add_string binout data;
        new_views := !new_views @
          [ Obj [ ("buffer", Num 0.);
                  ("byteOffset", Num (float png_off));
                  ("byteLength", Num (float (String.length data))) ] ];
        Obj [ ("mimeType", Str "image/png");
              ("bufferView", Num (float (List.length !new_views - 1))) ]
      end) images in
  let textures = as_arr (field root "textures") in
  let new_textures = List.map (fun tex ->
    match field (field tex "extensions") "EXT_texture_webp" with
    | Null -> tex
    | ext ->
      set_field "source" (field ext "source")
        (drop_fields [ "extensions" ] tex)) textures in
  let root = set_field "images" (Arr new_images) root in
  let root = set_field "textures" (Arr new_textures) root in
  let root = set_field "bufferViews" (Arr !new_views) root in
  let root = set_field "buffers"
      (Arr [ Obj [ ("byteLength",
                    Num (float (Buffer.length binout))) ] ]) root in
  let jbuf = Buffer.create 65536 in
  json_to_string jbuf root;
  write_glb "catapult_baked.glb" (Buffer.contents jbuf) binout;
  Printf.printf
    "playcanvas_catapult: catapult_baked.glb written \
     (%d verts skinned Shot t=0, %d dup tris degenerated)\n%!"
    !baked !deduped
