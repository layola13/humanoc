(* Generator for examples/playcanvas_anti_aliasing:
   PlayCanvas engine camera-frame/anti-aliasing semantic
   copy (MIT, playcanvas/engine c76b6ff). Upstream scene:
   pbr-house.glb (House 03 PBR, Sketchfab, CC BY 4.0,
   scale 100) + playcanvas-cube.glb (scale 30, orbiting)
   + table-mountain env atlas skybox (skyboxMip 0,
   exposure 2.5) + procedural slanted-bar pattern sign
   (dark panel 14x9, 13 light bars rotZ 17deg, pattern
   scale 4 at (60,56,-112) euler (169,0,180)) +
   directional light euler (40,10,0) intensity 1 shadow
   4096/600 + camera (0,43.33,-237.13) fov 80 focus
   (0,-1.15,-8.05) + CameraFrame ACES, bloom 0.02,
   SMAA high default (methods none/SMAA/TAA/MSAA).
   True-asset route: house + cube are the PlayCanvas
   GLBs themselves, pinned size+md5 fetch, never
   committed, no procedural proxy (house 716 mesh nodes
   all named defaultMaterial; bob disambiguates them as
   defaultMaterial[_N], probed). bob does not apply the
   house baseColorTexture (probed grey), so gen derives
   house_colored.glb from the true asset: same geometry,
   per-part baseColorFactor sampled from the asset's own
   baseColor JPEGs at vertex UVs (see derivation note
   below; registered flat-colour deviation). Env atlas
   is fetched
   pinned for the declaration; bob has no env-atlas
   skybox face, so the sky is compensated by gradient
   sky bands + a muted mountain silhouette strip +
   area fills (registered, not env sampling).
   Pattern sign is true procedural geometry (upstream
   builds it from box primitives too), baked at 1/100
   scale in bob z-up coords; bar width widened x2 vs
   upstream 0.08 so the 854x480 traced frame keeps the
   bars readable (registered deviation).
   BLOCKED: SMAA/TAA/MSAA method switching + debug
   views (2D UI excluded; hb_pc_post has no SMAA slot,
   declared in main.rt), CameraControls input, cube
   orbit/rotate animation (static pose at t=2.37s
   matching the upstream thumbnail), env-atlas IBL
   sampling. bob traced is sole acceptance.
   Run: (cd examples/playcanvas_anti_aliasing && ocaml gen.ml) *)
#load "unix.cma";;
#use "../../tools/glb.ml";;

let fail fmt =
  Printf.ksprintf
    (fun msg -> prerr_endline ("playcanvas_anti_aliasing gen: " ^ msg); exit 1)
    fmt

let md5_hex file =
  let digest = Digest.file file in
  let buf = Buffer.create 32 in
  String.iter
    (fun c -> Printf.bprintf buf "%02x" (Char.code c))
    digest;
  Buffer.contents buf

let matches file size md5 =
  Sys.file_exists file
  && (Unix.stat file).Unix.st_size = size
  && md5_hex file = md5

(* Pinned fetch, same discipline as playcanvas_car gen.ml:
   cached file matching size+md5 is kept (offline reruns),
   anything else downloads and must match or fail loud. *)
let fetch url name size md5 =
  if matches name size md5 then
    Printf.printf "playcanvas_anti_aliasing: %s cached (size+md5 ok)\n%!" name
  else begin
    Printf.printf "playcanvas_anti_aliasing: fetching %s\n%!" url;
    let tmp = name ^ ".tmp" in
    let code =
      Sys.command
        (Printf.sprintf "curl -fsSL -o %s %s"
           (Filename.quote tmp) (Filename.quote url))
    in
    if code <> 0 then fail "curl failed (%d) for %s" code url;
    if not (matches tmp size md5) then begin
      let actual_size =
        if Sys.file_exists tmp then (Unix.stat tmp).Unix.st_size else -1
      in
      let actual_md5 =
        if Sys.file_exists tmp then md5_hex tmp else "<missing>"
      in
      (try Sys.remove tmp with _ -> ());
      fail "%s size/md5 mismatch (want %d md5 %s, got %d md5 %s)"
        name size md5 actual_size actual_md5
    end;
    Sys.rename tmp name
  end

(* ---- procedural geometry helpers (bob z-up) ---- *)

type vec3 = float * float * float

let add (a : vec3) (b : vec3) : vec3 =
  let (ax, ay, az) = a and (bx, by, bz) = b in
  (ax +. bx, ay +. by, az +. bz)

let scale (s : float) ((x, y, z) : vec3) : vec3 = (s *. x, s *. y, s *. z)

(* Append one oriented box (centre, three half-axis vectors)
   to vertex/triangle accumulators. *)
let push_box verts tris centre (u : vec3) (v : vec3) (w : vec3) =
  let base = List.length !verts in
  let corner su sv sw =
    add centre (add (scale su u) (add (scale sv v) (scale sw w)))
  in
  let nrm (x, y, z) =
    let l = sqrt (x *. x +. y *. y +. z *. z) in
    (x /. l, y /. l, z /. l)
  in
  (* 6 faces, each 4 verts with face normal, CCW outside *)
  let faces =
    [ ((1., 0., 0.), nrm u); ((-1., 0., 0.), nrm (scale (-1.) u));
      ((0., 1., 0.), nrm v); ((0., -1., 0.), nrm (scale (-1.) v));
      ((0., 0., 1.), nrm w); ((0., 0., -1.), nrm (scale (-1.) w)) ]
  in
  List.iteri
    (fun fi ((su, sv, sw), normal) ->
       let others =
         if su <> 0. then [ (0., 1., 0.); (0., 0., 1.) ]
         else if sv <> 0. then [ (0., 0., 1.); (1., 0., 0.) ]
         else [ (1., 0., 0.); (0., 1., 0.) ]
       in
       let (a1, a2) =
         match others with [ p; q ] -> (p, q) | _ -> assert false
       in
       let pt s1 s2 =
         let (p1, p2, p3) = a1 and (q1, q2, q3) = a2 in
         corner (su +. s1 *. p1 +. s2 *. q1)
           (sv +. s1 *. p2 +. s2 *. q2)
           (sw +. s1 *. p3 +. s2 *. q3)
       in
       let quad = [ pt (-1.) (-1.); pt 1. (-1.); pt 1. 1.; pt (-1.) 1. ] in
       (* flip winding on negative faces *)
       let quad =
         if su +. sv +. sw < 0. then List.rev quad else quad
       in
       List.iter (fun p -> verts := !verts @ [ (p, normal) ]) quad;
       let b = base + fi * 4 in
       tris := !tris @ [ (b, b + 1, b + 2); (b, b + 2, b + 3) ])
    faces

let write_boxes path boxes =
  let verts = ref [] and tris = ref [] in
  List.iter

    (fun (centre, u, v, w) -> push_box verts tris centre u v w)
    boxes;
  Glb.write path !verts !tris
(* ---- house colour derivation ----
   bob does not apply this asset's baseColorTexture (probed
   2026-12-31: texture, factor-in-original, UV-constant and
   small-PNG variants all render grey; the same factor path
   on a derived file renders colour). Compensation, true
   asset only: decode the asset's own baseColor JPEGs
   (baseline SOF0, 1x1 sampling; DC block-average decode,
   no IDCT needed for per-part mean colour), sample each
   part's vertex UVs, and write house_colored.glb: same
   geometry segment byte-for-byte, one material per part
   with baseColorFactor = sampled mean colour (sRGB
   values; bob factor path calibrated on the probe frame),
   metallic 0, roughness 0.85, doubleSided. Images/
   textures/samplers dropped, bin truncated to geometry.
   Registered deviation: per-part flat colour instead of
   per-texel texture; geometry/normals/UVs are the true
   asset's. *)
module Jpeg_dc = struct
  type huff = { mincode : int array; maxcode : int array;
                valptr : int array; symbols : int array }
  let build_huff counts symbols =
    let mincode = Array.make 16 0 and maxcode = Array.make 16 (-1)
    and valptr = Array.make 16 0 in
    let code = ref 0 and k = ref 0 in
    for l = 0 to 15 do
      if counts.(l) > 0 then begin
        valptr.(l) <- !k;
        mincode.(l) <- !code;
        code := !code + counts.(l);
        maxcode.(l) <- !code - 1;
        k := !k + counts.(l)
      end;
      code := !code lsl 1
    done;
    { mincode; maxcode; valptr; symbols }
  let zigzag =
    [| 0;1;8;16;9;2;3;10;17;24;32;25;18;11;4;5;
       12;19;26;33;40;48;41;34;27;20;13;6;7;14;21;28;
       35;42;49;56;57;50;43;36;29;22;15;23;30;37;44;51;
       58;59;52;45;38;31;39;46;53;60;61;54;47;55;62;63 |]
  (* Returns (width, height, rgb) with each 8x8 block filled
     by its DC average colour. Fails loud on anything but
     baseline 8-bit 3-component 1x1-sampled JPEG. *)
  let decode data =
    let n = String.length data in
    let byte i = Char.code data.[i] in
    if n < 2 || byte 0 <> 0xff || byte 1 <> 0xd8 then
      fail "jpeg: no SOI";
    let qtable = Array.make 4 [||] in
    let hdc = Array.make 4 None and hac = Array.make 4 None in
    let width = ref 0 and height = ref 0 in
    let comp_id = Array.make 3 0 and comp_tq = Array.make 3 0 in
    let sel_dc = Array.make 3 0 and sel_ac = Array.make 3 0 in
    let scan_pos = ref 0 and restart_interval = ref 0 in
    let rec markers i =
      if i + 4 > n then fail "jpeg: truncated markers";
      if byte i <> 0xff then fail "jpeg: expected marker at %d" i;
      let m = byte (i + 1) in
      if m = 0xd9 then fail "jpeg: EOI before scan";
      let len = byte (i + 2) * 256 + byte (i + 3) in
      let seg = i + 4 in
      (match m with
       | 0xdb ->
         let rec go p =
           if p < i + 2 + len then begin
             if byte p lsr 4 <> 0 then
               fail "jpeg: 16-bit quant unsupported";
             qtable.(byte p land 15) <-
               Array.init 64 (fun k -> byte (p + 1 + k));
             go (p + 65)
           end in
         go seg
       | 0xc0 ->
         if byte seg <> 8 then fail "jpeg: precision not 8";
         height := byte (seg + 1) * 256 + byte (seg + 2);
         width := byte (seg + 3) * 256 + byte (seg + 4);
         if byte (seg + 5) <> 3 then fail "jpeg: components not 3";
         for c = 0 to 2 do
           comp_id.(c) <- byte (seg + 6 + c * 3);
           if byte (seg + 7 + c * 3) <> 0x11 then
             fail "jpeg: sampling not 1x1 (unsupported)";
           comp_tq.(c) <- byte (seg + 8 + c * 3)
         done
       | 0xc4 ->
         let rec go p =
           if p < i + 2 + len then begin
             let tc = byte p lsr 4 and th = byte p land 15 in
             let counts = Array.init 16 (fun k -> byte (p + 1 + k)) in
             let total = Array.fold_left (+) 0 counts in
             let symbols =
               Array.init total (fun k -> byte (p + 17 + k)) in
             let h = build_huff counts symbols in
             if tc = 0 then hdc.(th) <- Some h else hac.(th) <- Some h;
             go (p + 17 + total)
           end in
         go seg
       | 0xdd ->
         restart_interval := byte seg * 256 + byte (seg + 1)
       | 0xda ->
         if byte seg <> 3 then fail "jpeg: scan components not 3";
         scan_pos := i + 2 + len;
         for c = 0 to 2 do
           let id = byte (seg + 1 + c * 2) in
           let tt = byte (seg + 2 + c * 2) in
           for k = 0 to 2 do
             if comp_id.(k) = id then begin
               sel_dc.(k) <- tt lsr 4;
               sel_ac.(k) <- tt land 15
             end
           done
         done
       | _ -> ());
      if m <> 0xda then markers (i + 2 + len)
    in
    markers 2;
    if !width = 0 then fail "jpeg: no SOF0";
    let pos = ref !scan_pos in
    let bitbuf = ref 0 and bitcnt = ref 0 in
    let next_byte () =
      if !pos >= n then 0xff
      else begin
        let b = byte !pos in
        incr pos;
        if b = 0xff && !pos < n then begin
          let m = byte !pos in
          if m = 0x00 || (m >= 0xd0 && m <= 0xd7) then incr pos
          else decr pos
        end;
        b
      end in
    let get_bit () =
      if !bitcnt = 0 then begin
        bitbuf := next_byte (); bitcnt := 8
      end;
      decr bitcnt;
      (!bitbuf lsr !bitcnt) land 1 in
    let get_bits k =
      let v = ref 0 in
      for _ = 1 to k do v := (!v lsl 1) lor get_bit () done;
      !v in
    let decode_huff h =
      let code = ref (get_bit ()) in
      let rec go l =
        if l > 15 then fail "jpeg: bad huffman code";
        if h.maxcode.(l) >= 0 && !code <= h.maxcode.(l) then
          h.symbols.(h.valptr.(l) + (!code - h.mincode.(l)))
        else begin
          code := (!code lsl 1) lor get_bit ();
          go (l + 1)
        end in
      go 0 in
    let receive_extend s =
      if s = 0 then 0
      else begin
        let v = get_bits s in
        if v < (1 lsl (s - 1)) then v - ((1 lsl s) - 1) else v
      end in
    let dc_pred = Array.make 3 0 in
    let w = !width and hgt = !height in
    let rgb = Bytes.make (w * hgt * 3) '\000' in
    let blocks_x = (w + 7) / 8 and blocks_y = (hgt + 7) / 8 in
    let mcu_count = ref 0 in
    let dc_val = Array.make 3 0. in
    for by = 0 to blocks_y - 1 do
      for bx = 0 to blocks_x - 1 do
        if !restart_interval > 0 && !mcu_count > 0
           && !mcu_count mod !restart_interval = 0 then begin
          bitcnt := 0;
          Array.fill dc_pred 0 3 0
        end;
        incr mcu_count;
        for c = 0 to 2 do
          let hdc_c = match hdc.(sel_dc.(c)) with
            | Some h -> h | None -> fail "jpeg: missing DC table" in
          let hac_c = match hac.(sel_ac.(c)) with
            | Some h -> h | None -> fail "jpeg: missing AC table" in
          let s = decode_huff hdc_c in
          dc_pred.(c) <- dc_pred.(c) + receive_extend s;
          dc_val.(c) <-
            float_of_int dc_pred.(c)
            *. float_of_int qtable.(comp_tq.(c)).(0) /. 8. +. 128.;
          let k = ref 1 in
          while !k < 64 do
            let rs = decode_huff hac_c in
            let r = rs lsr 4 and s = rs land 15 in
            if s = 0 then begin
              if r = 15 then k := !k + 16 else k := 64
            end else begin
              k := !k + r;
              if !k < 64 then ignore (receive_extend s);
              incr k
            end
          done
        done;
        let yy = dc_val.(0)
        and cb = dc_val.(1) -. 128. and cr = dc_val.(2) -. 128. in
        let clamp v =
          let v = int_of_float (v +. 0.5) in
          if v < 0 then 0 else if v > 255 then 255 else v in
        let rr = Char.chr (clamp (yy +. 1.402 *. cr)) in
        let gg = Char.chr (clamp (yy -. 0.34414 *. cb -. 0.71414 *. cr)) in
        let bb = Char.chr (clamp (yy +. 1.772 *. cb)) in
        for y = 0 to 7 do
          for x = 0 to 7 do
            let px = bx * 8 + x and py = by * 8 + y in
            if px < w && py < hgt then begin
              let o = (py * w + px) * 3 in
              Bytes.set rgb o rr;
              Bytes.set rgb (o + 1) gg;
              Bytes.set rgb (o + 2) bb
            end
          done
        done
      done
    done;
    (w, hgt, rgb)
end

let read_whole path =
  let ic = open_in_bin path in
  let s = really_input_string ic (in_channel_length ic) in
  close_in ic; s

let find_from s sub start =
  let ls = String.length s and lsub = String.length sub in
  let rec go i =
    if i + lsub > ls then raise (Failure ("glb json: " ^ sub))
    else if String.sub s i lsub = sub then i
    else go (i + 1) in
  go start

let int_after s key start =
  let i = find_from s key start + String.length key in
  let j = ref i in
  if !j < String.length s && s.[!j] = '-' then incr j;
  while !j < String.length s && s.[!j] >= '0' && s.[!j] <= '9' do
    incr j
  done;
  (int_of_string (String.sub s i (!j - i)), !j)

let split_objects seg =
  let i = find_from seg "[" 0 in
  let objs = ref [] in
  let depth = ref 0 and start = ref (-1) in
  for p = i to String.length seg - 1 do
    match seg.[p] with
    | '{' -> if !depth = 0 then start := p; incr depth
    | '}' ->
      decr depth;
      if !depth = 0 && !start >= 0 then begin
        objs := String.sub seg !start (p - !start + 1) :: !objs;
        start := -1
      end
    | _ -> ()
  done;
  Array.of_list (List.rev !objs)

let field_int obj key default =
  try fst (int_after obj ("\"" ^ key ^ "\":") 0)
  with _ -> default

let derive_house_colored () =
  let src = "pbr-house.glb" and dst = "house_colored.glb" in
  let fresh =
    Sys.file_exists dst
    && (Unix.stat dst).Unix.st_mtime >= (Unix.stat src).Unix.st_mtime
    && (Unix.stat dst).Unix.st_size > 1000000 in
  if fresh then
    Printf.printf "playcanvas_anti_aliasing: %s cached\n%!" dst
  else begin
    let glb = read_whole src in
    let u32 i =
      Char.code glb.[i] lor (Char.code glb.[i + 1] lsl 8)
      lor (Char.code glb.[i + 2] lsl 16)
      lor (Char.code glb.[i + 3] lsl 24) in
    let json_len = u32 12 in
    let json = String.sub glb 20 json_len in
    let bin_off = 20 + json_len + 8 in
    let seg key = find_from json ("\"" ^ key ^ "\":") 0 in
    let p_accessors = seg "accessors" and p_asset = seg "asset"
    and p_bufferviews = seg "bufferViews" and p_buffers = seg "buffers"
    and p_images = seg "images" and p_materials = seg "materials"
    and p_meshes = seg "meshes" and p_nodes = seg "nodes"
    and p_samplers = seg "samplers" and p_scene = seg "scene"
    and p_scenes = seg "scenes" and p_textures = seg "textures" in
    if not (p_accessors < p_asset && p_asset < p_bufferviews
            && p_bufferviews < p_buffers && p_buffers < p_images
            && p_images < p_materials && p_materials < p_meshes
            && p_meshes < p_nodes && p_nodes < p_samplers
            && p_samplers < p_scene && p_scene < p_scenes
            && p_scenes < p_textures) then
      fail "house glb: unexpected top-level key order";
    let bv_seg =
      String.sub json p_bufferviews (p_buffers - p_bufferviews) in
    let bvs = Array.map (fun o ->
      (field_int o "byteOffset" 0, field_int o "byteLength" 0,
       field_int o "byteStride" 0)) (split_objects bv_seg) in
    let acc_seg = String.sub json p_accessors (p_asset - p_accessors) in
    let accs = Array.map (fun o ->
      (field_int o "bufferView" 0, field_int o "byteOffset" 0,
       field_int o "count" 0)) (split_objects acc_seg) in
    let mesh_seg = String.sub json p_meshes (p_nodes - p_meshes) in
    let parts = ref [] in
    let pos = ref 0 in
    (try while true do
       let (uv_acc, p1) = int_after mesh_seg "\"TEXCOORD_0\":" !pos in
       let (mat, p2) = int_after mesh_seg "\"material\":" p1 in
       parts := (uv_acc, mat) :: !parts;
       pos := p2
     done with _ -> ());
    let parts = Array.of_list (List.rev !parts) in
    let img_seg = String.sub json p_images (p_materials - p_images) in
    let imgs = Array.map (fun o -> field_int o "bufferView" 0)
        (split_objects img_seg) in
    let mat_seg = String.sub json p_materials (p_meshes - p_materials) in
    let tex_seg =
      String.sub json p_textures (String.length json - p_textures) in
    let tex_source = Array.map (fun o -> field_int o "source" 0)
        (split_objects tex_seg) in
    let mat_image = ref [] in
    let pos = ref 0 in
    (try while true do
       let (tex, p1) =
         int_after mat_seg "\"baseColorTexture\":{\"index\":" !pos in
       mat_image := tex_source.(tex) :: !mat_image;
       pos := p1
     done with _ -> ());
    let mat_image = Array.of_list (List.rev !mat_image) in
    if Array.length parts <> 716 || Array.length mat_image <> 2 then
      fail "house glb: parts=%d materials=%d (want 716/2)"
        (Array.length parts) (Array.length mat_image);
    let decoded = Hashtbl.create 4 in
    let get_image img_idx =
      match Hashtbl.find_opt decoded img_idx with
      | Some v -> v
      | None ->
        let (off, len, _) = bvs.(imgs.(img_idx)) in
        let v = Jpeg_dc.decode (String.sub glb (bin_off + off) len) in
        Hashtbl.add decoded img_idx v; v in
    let float_at p =
      let bits =
        Int32.logor (Int32.of_int (Char.code glb.[p]))
          (Int32.logor
             (Int32.shift_left (Int32.of_int (Char.code glb.[p + 1])) 8)
             (Int32.logor
                (Int32.shift_left (Int32.of_int (Char.code glb.[p + 2])) 16)
                (Int32.shift_left
                   (Int32.of_int (Char.code glb.[p + 3])) 24))) in
      Int32.float_of_bits bits in
    let colors = Array.map (fun (uv_acc, mat) ->
      let (bv, acc_off, count) = accs.(uv_acc) in
      let (bv_off, _, stride) = bvs.(bv) in
      let stride = if stride = 0 then 8 else stride in
      let (w, h, rgb) = get_image mat_image.(mat) in
      let sr = ref 0. and sg = ref 0. and sb = ref 0. in
      for v = 0 to count - 1 do
        let p = bin_off + bv_off + acc_off + v * stride in
        let u = float_at p and vv = float_at (p + 4) in
        let u = u -. floor u and vv = vv -. floor vv in
        let x = min (w - 1) (max 0 (int_of_float (u *. float_of_int w))) in
        let y = min (h - 1) (max 0 (int_of_float (vv *. float_of_int h))) in
        let o = (y * w + x) * 3 in
        sr := !sr +. float_of_int (Char.code (Bytes.get rgb o));
        sg := !sg +. float_of_int (Char.code (Bytes.get rgb (o + 1)));
        sb := !sb +. float_of_int (Char.code (Bytes.get rgb (o + 2)))
      done;
      let inv = 1. /. (float_of_int count *. 255.) in
      (!sr *. inv, !sg *. inv, !sb *. inv)) parts in
    let buf = Buffer.create (String.length json) in
    Buffer.add_string buf (String.sub json 0 p_images);
    Buffer.add_string buf "\"materials\":[";
    Array.iteri (fun i (r, g, b) ->
      if i > 0 then Buffer.add_char buf ',';
      Buffer.add_string buf
        (Printf.sprintf
           "{\"name\":\"part%d\",\"doubleSided\":true,\"emissiveFactor\":[0,0,0],\"pbrMetallicRoughness\":{\"baseColorFactor\":[%.5f,%.5f,%.5f,1],\"metallicFactor\":0,\"roughnessFactor\":0.85}}"
           i r g b)) colors;
    Buffer.add_string buf "],";
    let counter = ref 0 in
    let i = ref 0 in
    let key = "\"material\":" in
    let lk = String.length key in
    while !i < String.length mesh_seg do
      if !i + lk <= String.length mesh_seg
         && String.sub mesh_seg !i lk = key then begin
        Buffer.add_string buf key;
        Buffer.add_string buf (string_of_int !counter);
        incr counter;
        i := !i + lk;
        while !i < String.length mesh_seg
              && mesh_seg.[!i] >= '0' && mesh_seg.[!i] <= '9' do
          incr i
        done
      end else begin
        Buffer.add_char buf mesh_seg.[!i]; incr i
      end
    done;
    Buffer.add_string buf (String.sub json p_nodes (p_samplers - p_nodes));
    Buffer.add_string buf
      (String.sub json p_scene (p_textures - p_scene - 1));
    Buffer.add_string buf "}";
    let geo_len = let (o, l, _) = bvs.(3) in o + l in
    let new_json = Buffer.contents buf in
    let new_json =
      let key = "\"buffers\":[{\"byteLength\":" in
      let i = find_from new_json key 0 + String.length key in
      let j = ref i in
      while new_json.[!j] >= '0' && new_json.[!j] <= '9' do incr j done;
      String.sub new_json 0 i ^ string_of_int geo_len
      ^ String.sub new_json !j (String.length new_json - !j) in
    let pad_json =
      let r = String.length new_json mod 4 in
      if r = 0 then new_json else new_json ^ String.make (4 - r) ' ' in
    let pad_bin_len = (geo_len + 3) / 4 * 4 in
    let oc = open_out_bin dst in
    let put_u32 v =
      output_byte oc (v land 0xff);
      output_byte oc ((v lsr 8) land 0xff);
      output_byte oc ((v lsr 16) land 0xff);
      output_byte oc ((v lsr 24) land 0xff) in
    output_string oc "glTF"; put_u32 2;
    put_u32 (12 + 8 + String.length pad_json + 8 + pad_bin_len);
    put_u32 (String.length pad_json); output_string oc "JSON";
    output_string oc pad_json;
    put_u32 pad_bin_len; output_string oc "BIN\000";
    output_string oc (String.sub glb bin_off geo_len);
    for _ = geo_len to pad_bin_len - 1 do output_byte oc 0 done;
    close_out oc;
    Printf.printf
      "playcanvas_anti_aliasing: derived %s (716 part colours sampled)\n%!"
      dst
  end
let () =
  (* True assets, pinned (playcanvas/engine main at fetch
     time 2026-12-31; size+md5 are the pin). *)
  fetch
    "https://raw.githubusercontent.com/playcanvas/engine/main/examples/assets/models/pbr-house.glb"
    "pbr-house.glb" 69782380 "318f958e97bf4450aece4878e7a81c32";
  derive_house_colored ();
  fetch
    "https://raw.githubusercontent.com/playcanvas/engine/main/examples/assets/models/playcanvas-cube.glb"
    "playcanvas-cube.glb" 784132 "ee5ce473acc079324f6b7da8ab010593";
  fetch
    "https://raw.githubusercontent.com/playcanvas/engine/main/examples/assets/cubemaps/table-mountain-env-atlas.png"
    "table-mountain-env-atlas.png" 276961 "5066ab14323bab3b04152e4a59ba15a9";
  (* Pattern sign at 1/100 scale, bob z-up: upstream centre
     pc (60,56,-112) -> bob (0.60,1.12,0.56); panel
     56x36 pc units -> 0.56 wide (bob x) x 0.36 high
     (bob z), thin in bob y, front face toward camera
     (+y). Euler (169,0,180) reads near axis-aligned in
     the thumbnail; baked axis-aligned (registered).
     Centre shifted to (0.95,1.12,0.66) to match the
     upstream thumbnail framing at 854x480 (registered
     thumbnail-pose deviation; upstream centre kept in
     main.rt declaration). *)
  write_boxes "pattern_panel.glb"
    [ ((0.95, 1.12, 0.66), (0.28, 0., 0.), (0., 0.002, 0.),
       (0., 0., 0.18)) ];
  (* 13 bars: local x -6..6 step 1 (x4 scale -> bob x
     offset -0.24..0.24 step 0.04; screen-left is bob +x,
     so bar i sits at 0.60 + (6-i)*0.04 to keep upstream
     order), length 8*4/100 = 0.32, rotZ 17deg reads as
     screen backslash: top toward bob +x. Width widened
     x2 (0.16 local) for traced readability. *)
  let ang = 17. *. Float.pi /. 180. in
  let dir = (sin ang, 0., cos ang) in
  let perp = (cos ang, 0., -.sin ang) in
  for i = 0 to 12 do
    let cx = 0.95 +. float_of_int (6 - i) *. 0.04 in
    write_boxes
      (Printf.sprintf "pattern_bar%d.glb" i)
      [ ((cx, 1.128, 0.66), scale 0.0032 perp, (0., 0.002, 0.),
         scale 0.16 dir) ]
  done;
  (* Sky backdrop: 16 horizontal bands at bob y=-6,
     width 30, z -4..8 (band height 0.75), colours in
     main.rt/.humanoc (sky gradient compensation). *)
  for i = 0 to 31 do
    let zc = 10. -. (float_of_int i +. 0.5) *. 0.625 in
    write_boxes
      (Printf.sprintf "sky_band%d.glb" i)
      [ ((0., -6., zc), (15., 0., 0.), (0., 0.05, 0.),
         (0., 0., 0.3125)) ]
  done;
  (* Mountain silhouettes: two wavy-top strips in front
     of the bands (far y=-5.8, near y=-5.4) for env
     depth compensation. Closed solids. *)
  let write_mountain path y base amp1 amp2 phase =
    let verts = ref [] and tris = ref [] in
    let n = 48 in
    let top i =
      let x = -15. +. 30. *. float_of_int i /. float_of_int n in
      let z =
        base +. amp1 *. sin (float_of_int i *. 0.55 +. phase)
        +. amp2 *. sin (float_of_int i *. 1.37 +. 1.3 +. phase)
      in
      (x, z)
    in
    for i = 0 to n do
      let (x, z) = top i in
      verts :=
        !verts
        @ [ ((x, y, z), (0., 1., 0.));
            ((x, y, -4.), (0., 1., 0.));
            ((x, y -. 0.1, z), (0., -1., 0.));
            ((x, y -. 0.1, -4.), (0., -1., 0.)) ]
    done;
    for i = 0 to n - 1 do
      let b = i * 4 in
      tris :=
        !tris
        @ [ (b, b + 4, b + 5); (b, b + 5, b + 1);
            (b + 2, b + 3, b + 7); (b + 2, b + 7, b + 6);
            (b, b + 2, b + 6); (b, b + 6, b + 4);
            (b + 1, b + 5, b + 7); (b + 1, b + 7, b + 3) ]
    done;
    let e = n * 4 in
    tris :=
      !tris
      @ [ (0, 1, 3); (0, 3, 2);
          (e, e + 2, e + 3); (e, e + 3, e + 1) ];
    Glb.write path !verts !tris
  in
  write_mountain "mountains.glb" (-5.8) 0.30 0.14 0.07 0.;
  write_mountain "mountains_near.glb" (-5.4) 0.02 0.10 0.05 2.1;
  print_endline
    "playcanvas_anti_aliasing: assets pinned + pattern/sky geometry ready"
