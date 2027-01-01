(* Generator for examples/playcanvas_taa.
   PlayCanvas camera-frame/taa semantic copy (engine MIT;
   house "House 03 PBR" Sketchfab CC BY 4.0, credited in
   upstream example.mjs). True assets, pinned fetch
   size+md5, never committed, no procedural proxy for
   house/cube:
   - pbr-house.glb (716 mesh primitives, 2 materials,
     6 textures, no Draco/WebP): bob part=@node loads one
     mesh node per part, so 716 parts would re-parse the
     70 MB GLB 716 times (probed >4 min, killed). Here the
     primitives are merged by material into house_mat0 /
     house_mat1 GLBs: vertex positions/normals/tangents/
     uvs/indices and texture bytes are copied verbatim
     (root matrices net to identity, verified in-code),
     exact-duplicate triangles dropped (upstream doubled
     faces make bob verify fail closed; count printed).
     Geometry/materials are the upstream asset's own.
   - playcanvas-cube.glb: canvas/play nodes patched in
     place (equal-or-shorter JSON, space padded): node
     scale 0.01 -> 0.003 (= 0.01 x upstream entity scale
     30 / 100 scene scale), translation -> (0,0,1.3)
     glTF = upstream orbit t=0 position (0,0,130)/100,
     behind the house as in the upstream thumbnail.
   - backdrop.glb: procedural sky/mountain/sun-glow
     compensation for the table-mountain env-atlas
     skybox (bob has no env-atlas sky sampling; the
     atlas itself is registered in main.rt, not fetched
     as a texture). Registered compensation, not a
     stand-in for a loadable model.
   Scene scale 1/100 upstream, bob z-up (x,-z,y).
   Run: (cd examples/playcanvas_taa && ocaml gen.ml) *)
#load "unix.cma";;

let fail fmt =
  Printf.ksprintf
    (fun msg -> prerr_endline ("playcanvas_taa gen: " ^ msg); exit 1)
    fmt

let md5_hex file =
  let digest = Digest.file file in
  let buf = Buffer.create 32 in
  String.iter
    (fun c -> Printf.bprintf buf "%02x" (Char.code c)) digest;
  Buffer.contents buf

let matches file size md5 =
  Sys.file_exists file
  && (Unix.stat file).Unix.st_size = size
  && md5_hex file = md5

(* Pinned fetch, same discipline as playcanvas_car:
   cached size+md5 kept, else download and verify loud. *)
let fetch url name size md5 =
  if matches name size md5 then
    Printf.printf "playcanvas_taa: %s cached (size+md5 ok)\n%!" name
  else begin
    Printf.printf "playcanvas_taa: fetching %s\n%!" url;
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
  in
  let v = value () in ws (); v

let jget j k =
  match j with
  | Obj l -> (try List.assoc k l with Not_found -> fail "json: no %s" k)
  | _ -> fail "json: get %s on non-object" k

let jgeto j k =
  match j with Obj l -> List.assoc_opt k l | _ -> None

let jarr = function Arr l -> l | _ -> fail "json: expected array"
let jnum = function Num v -> v | _ -> fail "json: expected number"
let jint j = int_of_float (jnum j)
let jstr = function Str s -> s | _ -> fail "json: expected string"

(* ---- house merge by material ---- *)
let merge_house () =
  let data = read_bin "pbr-house.glb" in
  if String.sub data 0 4 <> "glTF" then fail "house: not a GLB";
  let jlen = u32 data 12 in
  let root = parse_json (String.sub data 20 jlen) in
  let boff = 20 + jlen + 8 in
  let bin = String.sub data boff (String.length data - boff) in
  let nodes = jarr (jget root "nodes") in
  let matrix i =
    Array.of_list
      (List.map jnum (jarr (jget (List.nth nodes i) "matrix"))) in
  let mul a b =
    Array.init 16 (fun k ->
      let c = k / 4 and r = k mod 4 in
      a.(r) *. b.(c * 4) +. a.(4 + r) *. b.(c * 4 + 1)
      +. a.(8 + r) *. b.(c * 4 + 2) +. a.(12 + r) *. b.(c * 4 + 3)) in
  let net = mul (matrix 0) (matrix 1) in
  Array.iteri
    (fun k v ->
       let want = if k mod 5 = 0 then 1. else 0. in
       if abs_float (v -. want) > 1e-5 then
         fail "house root matrices do not net to identity (k=%d %g)" k v)
    net;
  let accessors = jarr (jget root "accessors") in
  let views = jarr (jget root "bufferViews") in
  let acc_off a =
    let acc = List.nth accessors a in
    let bv = List.nth views (jint (jget acc "bufferView")) in
    let vo = match jgeto bv "byteOffset" with
      | Some v -> jint v | None -> 0 in
    let ao = match jgeto acc "byteOffset" with
      | Some v -> jint v | None -> 0 in
    if jint (jget acc "componentType") <> 5126
       && jint (jget acc "componentType") <> 5125
    then fail "house accessor %d componentType not f32/u32" a;
    (vo + ao, jint (jget acc "count")) in
  let prims =
    List.concat_map
      (fun m -> jarr (jget m "primitives"))
      (jarr (jget root "meshes")) in
  if List.length prims <> 716 then
    fail "house primitives %d, want 716 (pinned asset drift)"
      (List.length prims);
  let materials = jarr (jget root "materials") in
  let images = jarr (jget root "images") in
  let textures = jarr (jget root "textures") in
  for mat = 0 to 1 do
    let mine =
      List.filter (fun p -> jint (jget p "material") = mat) prims in
    let pos = Buffer.create 1024 and nor = Buffer.create 1024
    and tan = Buffer.create 1024 and uv = Buffer.create 1024
    and idx = Buffer.create 1024 in
    let vbase = ref 0 and dropped = ref 0 and kept = ref 0 in
    let mn = ref (1e9, 1e9, 1e9) and mx = ref (-1e9, -1e9, -1e9) in
    let seen = Hashtbl.create 32768 in
    List.iter
      (fun p ->
         let attrs = jget p "attributes" in
         let (po, cnt) = acc_off (jint (jget attrs "POSITION")) in
         let (no, _) = acc_off (jint (jget attrs "NORMAL")) in
         let (to_, _) = acc_off (jint (jget attrs "TANGENT")) in
         let (uo, _) = acc_off (jint (jget attrs "TEXCOORD_0")) in
         let vpos v =
           (f32 bin (po + v * 12), f32 bin (po + v * 12 + 4),
            f32 bin (po + v * 12 + 8)) in
         for v = 0 to cnt - 1 do
           let (x, y, z) = vpos v in
           let (a, b, c) = !mn in
           mn := (min a x, min b y, min c z);
           let (a, b, c) = !mx in
           mx := (max a x, max b y, max c z);
           Buffer.add_substring pos bin (po + v * 12) 12;
           Buffer.add_substring nor bin (no + v * 12) 12;
           Buffer.add_substring tan bin (to_ + v * 16) 16;
           Buffer.add_substring uv bin (uo + v * 8) 8
         done;
         let (io, icnt) = acc_off (jint (jget p "indices")) in
         if icnt mod 3 <> 0 then fail "house indices not triangles";
         for t = 0 to icnt / 3 - 1 do
           let a = u32 bin (io + t * 12)
           and b = u32 bin (io + t * 12 + 4)
           and c = u32 bin (io + t * 12 + 8) in
           let key =
             let ps = List.sort compare [vpos a; vpos b; vpos c] in
             String.concat ";"
               (List.map
                  (fun (x, y, z) ->
                     Printf.sprintf "%ld,%ld,%ld"
                       (Int32.bits_of_float x) (Int32.bits_of_float y)
                       (Int32.bits_of_float z))
                  ps) in
           if Hashtbl.mem seen key then incr dropped
           else begin
             Hashtbl.add seen key ();
             incr kept;
             add_u32 idx (!vbase + a);
             add_u32 idx (!vbase + b);
             add_u32 idx (!vbase + c)
           end
         done;
         vbase := !vbase + cnt)
      mine;
    let m = List.nth materials mat in
    let pbr = jget m "pbrMetallicRoughness" in
    let img_of key src =
      let t = jint (jget (jget src key) "index") in
      jint (jget (List.nth textures t) "source") in
    let img_ids =
      [ img_of "baseColorTexture" pbr;
        img_of "metallicRoughnessTexture" pbr;
        img_of "normalTexture" m ] in
    let img_bufs =
      List.map
        (fun ii ->
           let im = List.nth images ii in
           let bv = List.nth views (jint (jget im "bufferView")) in
           let vo = match jgeto bv "byteOffset" with
             | Some v -> jint v | None -> 0 in
           (jstr (jget im "mimeType"),
            String.sub bin vo (jint (jget bv "byteLength"))))
        img_ids in
    let binout = Buffer.create 1024 in
    let offsets = ref [] in
    List.iter
      (fun b ->
         offsets := Buffer.length binout :: !offsets;
         Buffer.add_buffer binout b; pad4 binout '\000')
      [pos; nor; tan; uv; idx];
    let img_offsets =
      List.map
        (fun (_, d) ->
           let o = Buffer.length binout in
           Buffer.add_string binout d; pad4 binout '\000'; o)
        img_bufs in
    let offs = List.rev !offsets in
    let lens = List.map Buffer.length [pos; nor; tan; uv; idx] in
    let nv = !vbase and ni = !kept * 3 in
    let (mnx, mny, mnz) = !mn and (mxx, mxy, mxz) = !mx in
    let name = Printf.sprintf "house_mat%d" mat in
    let view_json =
      String.concat ","
        (List.map2
           (fun o l ->
              Printf.sprintf
                "{\"buffer\":0,\"byteOffset\":%d,\"byteLength\":%d}" o l)
           offs lens)
      ^ ","
      ^ String.concat ","
          (List.map2
             (fun o (_, d) ->
                Printf.sprintf
                  "{\"buffer\":0,\"byteOffset\":%d,\"byteLength\":%d}"
                  o (String.length d))
             img_offsets img_bufs) in
    let json =
      Printf.sprintf
        "{\"asset\":{\"version\":\"2.0\",\"generator\":\
         \"humanoc playcanvas_taa gen merge\"},\
         \"scene\":0,\"scenes\":[{\"nodes\":[0]}],\
         \"nodes\":[{\"name\":\"%s\",\"mesh\":0}],\
         \"meshes\":[{\"name\":\"%s\",\"primitives\":[{\"attributes\":\
         {\"POSITION\":0,\"NORMAL\":1,\"TANGENT\":2,\"TEXCOORD_0\":3},\
         \"indices\":4,\"material\":0}]}],\
         \"materials\":[{\"name\":\"%s\",\"doubleSided\":true,\
         \"normalTexture\":{\"index\":2},\"occlusionTexture\":{\"index\":1},\
         \"pbrMetallicRoughness\":{\"baseColorTexture\":{\"index\":0},\
         \"metallicRoughnessTexture\":{\"index\":1}}}],\
         \"textures\":[{\"sampler\":0,\"source\":0},\
         {\"sampler\":0,\"source\":1},{\"sampler\":0,\"source\":2}],\
         \"images\":[%s],\
         \"samplers\":[{\"magFilter\":9729,\"minFilter\":9987,\
         \"wrapS\":10497,\"wrapT\":10497}],\
         \"accessors\":[\
         {\"bufferView\":0,\"componentType\":5126,\"count\":%d,\
         \"type\":\"VEC3\",\"min\":[%.9g,%.9g,%.9g],\
         \"max\":[%.9g,%.9g,%.9g]},\
         {\"bufferView\":1,\"componentType\":5126,\"count\":%d,\
         \"type\":\"VEC3\"},\
         {\"bufferView\":2,\"componentType\":5126,\"count\":%d,\
         \"type\":\"VEC4\"},\
         {\"bufferView\":3,\"componentType\":5126,\"count\":%d,\
         \"type\":\"VEC2\"},\
         {\"bufferView\":4,\"componentType\":5125,\"count\":%d,\
         \"type\":\"SCALAR\"}],\
         \"bufferViews\":[%s],\"buffers\":[{\"byteLength\":%d}]}"
        name name name
        (String.concat ","
           (List.mapi
              (fun i (mime, _) ->
                 Printf.sprintf "{\"mimeType\":\"%s\",\"bufferView\":%d}"
                   mime (5 + i))
              img_bufs))
        nv mnx mny mnz mxx mxy mxz nv nv nv ni view_json
        (Buffer.length binout) in
    write_glb (name ^ ".glb") json binout;
    Printf.printf
      "playcanvas_taa: %s.glb prims=%d verts=%d tris=%d \
       duplicate-tris-dropped=%d\n%!"
      name (List.length mine) nv !kept !dropped
  done

(* ---- cube node patch (t=0 orbit pose, 1/100 scale) ---- *)
let patch_cube () =
  let d = read_bin "playcanvas-cube.glb" in
  let jlen = u32 d 12 in
  let json = String.sub d 20 jlen in
  let repl s old nw want =
    let n = String.length old and m = String.length s in
    let buf = Buffer.create m and i = ref 0 and c = ref 0 in
    while !i < m do
      if !i + n <= m && String.sub s !i n = old then begin
        Buffer.add_string buf nw; i := !i + n; incr c
      end else begin
        Buffer.add_char buf s.[!i]; incr i
      end
    done;
    if !c <> want then
      fail "cube patch %S found %d, want %d" old !c want;
    Buffer.contents buf in
  let json =
    repl json "0.0099999997764825821" "0.003" 6 in
  let json =
    repl json "[0,0,-2.6464460916031385E-06]" "[0,0,1.3]" 2 in
  if String.length json > jlen then fail "cube patch grew JSON";
  let json = json ^ String.make (jlen - String.length json) ' ' in
  write_bin "cube.glb"
    (String.sub d 0 20 ^ json
     ^ String.sub d (20 + jlen) (String.length d - 20 - jlen));
  print_endline "playcanvas_taa: cube.glb patched (scale 0.003, t=0 orbit)"

(* ---- backdrop: env-atlas sky compensation ---- *)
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

(* RGB PNG, stored-zlib (no external tools). px x y with
   y from top, returns (r,g,b) 0..1. *)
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
  (r1 +. (r2 -. r1) *. t, g1 +. (g2 -. g1) *. t, b1 +. (b2 -. b1) *. t)

(* Sky gradient + sun glow upper right + two soft mountain
   ridges + warm olive foreground, matching the upstream
   thumbnail's table-mountain env backdrop impression. *)
let backdrop_png () =
  let w = 1024 and h = 512 in
  png_rgb w h (fun x y ->
    let u = float_of_int x /. float_of_int w in
    let v = 1. -. float_of_int y /. float_of_int h in
    let sky =
      mix3 (0.90, 0.91, 0.90) (0.38, 0.58, 0.86)
        (smooth 0.34 0.62 v) in
    let sky =
      mix3 sky (0.70, 0.80, 0.92) (smooth 0.34 0.50 v *. 0.45) in
    let du = u -. 0.18 and dv = (v -. 0.50) *. 1.6 in
    let glow = exp (-. (du *. du +. dv *. dv) *. 8.) in
    let c = mix3 sky (1.0, 0.98, 0.92) (glow *. 0.95) in
    let ridge1 =
      0.385 +. 0.045 *. sin (u *. 9. +. 1.7)
      +. 0.03 *. sin (u *. 23. +. 0.4) in
    let c =
      mix3 c (0.40, 0.52, 0.62)
        (smooth (ridge1 +. 0.035) (ridge1 -. 0.035) v *. 0.85) in
    let ridge2 =
      0.325 +. 0.04 *. sin (u *. 7. +. 4.2)
      +. 0.025 *. sin (u *. 19. +. 2.1) in
    let c =
      mix3 c (0.45, 0.47, 0.37)
        (smooth (ridge2 +. 0.03) (ridge2 -. 0.03) v *. 0.9) in
    let blotch =
      0.5 +. 0.5 *. sin (u *. 31. +. sin (v *. 40.) *. 2.)
      *. sin (v *. 55. +. u *. 12.) in
    let fore =
      mix3 (0.50, 0.48, 0.36) (0.68, 0.62, 0.48) blotch in
    let c = mix3 c fore (smooth 0.30 0.20 v) in
    let c = mix3 c (0.85, 0.80, 0.68) (glow *. smooth 0.36 0.12 v *. 0.4) in
    c)

let write_backdrop () =
  (* Plane x[-26,26] at scene y=-8, z[-18,20] (extended
     down killing the bottom background band, line6
     attack-90 round, same fix as anti-aliasing); glTF (x,z,-y)
     so y_gltf = z_scene, z_gltf = 8. Normal toward camera
     scene +y = glTF -z. UV v=0 at bottom (z_scene=-6). *)
  let png = backdrop_png () in
  let pos = Buffer.create 64 and nor = Buffer.create 64
  and uv = Buffer.create 64 and idx = Buffer.create 64 in
  List.iter
    (fun (x, z, uu, vv) ->
       add_f32 pos x; add_f32 pos z; add_f32 pos 8.;
       add_f32 nor 0.; add_f32 nor 0.; add_f32 nor (-1.);
       add_f32 uv uu; add_f32 uv vv)
    [ (-26., -18., 0., 1.); (26., -18., 1., 1.);
      (26., 20., 1., 0.); (-26., 20., 0., 0.) ];
  List.iter (add_u32 idx) [0; 1; 2; 0; 2; 3];
  let binout = Buffer.create 1024 in
  let offsets = ref [] in
  List.iter
    (fun b ->
       offsets := Buffer.length binout :: !offsets;
       Buffer.add_buffer binout b; pad4 binout '\000')
    [pos; nor; uv; idx];
  let img_off = Buffer.length binout in
  Buffer.add_string binout png; pad4 binout '\000';
  let offs = List.rev !offsets in
  let lens = List.map Buffer.length [pos; nor; uv; idx] in
  let view_json =
    String.concat ","
      (List.map2
         (fun o l ->
            Printf.sprintf
              "{\"buffer\":0,\"byteOffset\":%d,\"byteLength\":%d}" o l)
         offs lens)
    ^ Printf.sprintf
        ",{\"buffer\":0,\"byteOffset\":%d,\"byteLength\":%d}"
        img_off (String.length png) in
  let json =
    Printf.sprintf
      "{\"asset\":{\"version\":\"2.0\",\"generator\":\
       \"humanoc playcanvas_taa gen backdrop\"},\
       \"scene\":0,\"scenes\":[{\"nodes\":[0]}],\
       \"nodes\":[{\"name\":\"backdrop\",\"mesh\":0}],\
       \"meshes\":[{\"name\":\"backdrop\",\"primitives\":[{\"attributes\":\
       {\"POSITION\":0,\"NORMAL\":1,\"TEXCOORD_0\":2},\
       \"indices\":3,\"material\":0}]}],\
       \"materials\":[{\"name\":\"backdrop\",\"doubleSided\":true,\
       \"emissiveFactor\":[0.9,0.9,0.9],\"emissiveTexture\":{\"index\":0},\
       \"pbrMetallicRoughness\":{\"baseColorTexture\":{\"index\":0},\
       \"baseColorFactor\":[0.75,0.75,0.75,1],\
       \"metallicFactor\":0,\"roughnessFactor\":1}}],\
       \"textures\":[{\"sampler\":0,\"source\":0}],\
       \"images\":[{\"mimeType\":\"image/png\",\"bufferView\":4}],\
       \"samplers\":[{\"magFilter\":9729,\"minFilter\":9987,\
       \"wrapS\":33071,\"wrapT\":33071}],\
       \"accessors\":[\
       {\"bufferView\":0,\"componentType\":5126,\"count\":4,\
       \"type\":\"VEC3\",\"min\":[-26,-18,8],\"max\":[26,20,8]},\
       {\"bufferView\":1,\"componentType\":5126,\"count\":4,\"type\":\"VEC3\"},\
       {\"bufferView\":2,\"componentType\":5126,\"count\":4,\"type\":\"VEC2\"},\
       {\"bufferView\":3,\"componentType\":5125,\"count\":6,\"type\":\"SCALAR\"}],\
       \"bufferViews\":[%s],\"buffers\":[{\"byteLength\":%d}]}"
      view_json (Buffer.length binout) in
  write_glb "backdrop.glb" json binout;
  print_endline "playcanvas_taa: backdrop.glb written"

let () =
  fetch
    "https://raw.githubusercontent.com/playcanvas/engine/main/examples/assets/models/pbr-house.glb"
    "pbr-house.glb" 69782380 "318f958e97bf4450aece4878e7a81c32";
  fetch
    "https://raw.githubusercontent.com/playcanvas/engine/main/examples/assets/models/playcanvas-cube.glb"
    "playcanvas-cube.glb" 784132 "ee5ce473acc079324f6b7da8ab010593";
  merge_house ();
  patch_cube ();
  write_backdrop ();
  print_endline "playcanvas_taa: house_mat0/1.glb + cube.glb + backdrop.glb ready"
