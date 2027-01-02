(* Generator for examples/playcanvas_car:
   PlayCanvas engine demos/car-showcase (MIT,
   playcanvas/engine c76b6ff) semantic copy; task name
   "car". Upstream assets: car-concept.glb (Draco +
   WebP, bob refuses Draco -- probed, docs/
   PLAYCANVAS_EVAL.md) and car-showroom.glb (WebP
   baked emissive, bob loads geometry + emissive).
   True-asset route: the car is the SAME model from its
   original source, Khronos glTF-Sample-Assets
   CarConcept glTF-Binary (uncompressed, CC BY 4.0,
   Eric Chadwick / Darmstadt Graphics Group GmbH),
   fetched pinned size+md5, never committed; the
   showroom is the PlayCanvas asset itself, pinned
   size+md5, never committed. No procedural proxy.
   Default configuration shown: Carmine Candy paint,
   default wheels/calipers/interior, doors/clamshells
   closed, studio + lights on, paint camera shot.
   BLOCKED: configurator UI (2D excluded, user
   2026-12-31), material sweep animation, door/clamshell
   hinge animation, cabin camera flight, idle orbit
   input, env-atlas box-projected IBL (area strip lights
   compensate; global environment declaration in main.rt:
   showroom envAtlas, skyboxIntensity 2.6, roomBox centre
   (0,2.5,0) half (9,2.5,11) y-up -> environment=
   showroom:2.6:0,0,2.5:9,11,2.5 bob z-up, single source
   for the fast/GPU env pass, never shader-hardcoded;
   Floor metalness 0.7 / PlatformTop 0.85 upstream are
   written by the showroom material patch below),
   volumetric headlight beams (fog would
   haze the room; spot headlights only), iridescence /
   material variants switching (bob takes base variant).
   Run: (cd examples/playcanvas_car && ocaml gen.ml) *)
#load "unix.cma";;

let fail fmt =
  Printf.ksprintf
    (fun msg -> prerr_endline ("playcanvas_car gen: " ^ msg); exit 1)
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

(* Pinned fetch, same discipline as tools/bevy_asset.ml:
   cached file matching size+md5 is kept (offline reruns),
   anything else downloads and must match or fail loud. *)
let fetch url name size md5 =
  if matches name size md5 then
    Printf.printf "playcanvas_car: %s cached (size+md5 ok)\n%!" name
  else begin
    Printf.printf "playcanvas_car: fetching %s\n%!" url;
    let tmp = name ^ ".tmp" in
    let code =
      Sys.command
        (Printf.sprintf "curl -fsSL -o %s %s"
           (Filename.quote tmp) (Filename.quote url))
    in
    if code <> 0 then fail "curl failed (%d) for %s" code url;
    if not (matches tmp size md5) then begin
      let actual_size =
        if Sys.file_exists tmp then (Unix.stat tmp).Unix.st_size
        else -1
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

(* The project form rejects spaces in part @node names;
   the car's "License Plate" node is renamed in place
   with an equal-length byte patch after the pinned
   md5 verification (geometry/materials untouched,
   deterministic). Already-patched cache is kept. *)
let patch_license_plate file =
  let ic = open_in_bin file in
  let data = really_input_string ic (in_channel_length ic) in
  close_in ic;
  let needle = "License Plate" and repl = "License_Plate" in
  let n = String.length needle and m = String.length data in
  let buf = Buffer.create m in
  let count = ref 0 in
  let rec go i =
    if i + n > m then Buffer.add_string buf (String.sub data i (m - i))
    else if String.sub data i n = needle then begin
      Buffer.add_string buf repl;
      incr count;
      go (i + n)
    end else begin
      Buffer.add_char buf data.[i];
      go (i + 1)
    end
  in
  go 0;
  if !count = 0 then
    Printf.printf "playcanvas_car: %s already patched\n%!" file
  else begin
    let oc = open_out_bin file in
    output_string oc (Buffer.contents buf);
    close_out oc;
    Printf.printf "playcanvas_car: patched %d node names in %s\n%!"
      !count file
  end

(* ---- Showroom material compensation ----
   bob drops the showroom's WebP baked lightmaps (PNG/JPEG
   only), leaving flat emissive factors: panels blown
   gray-white ([1,1,1] x 6.6 with the warm gradient map
   gone), walls/floor near black, and the floor with no
   roughnessFactor (it lived in the dropped metallic-
   roughness map, so roughness defaults to 1 and the
   planar reflection vanishes). After the pinned fetch
   we rewrite the GLB JSON materials deterministically:
   warm-cream panel emissive with a generated gradient
   PNG (dark top -> bright bottom, the StonePanel baked
   pattern) in the panel image slot, warm-dark wall /
   ceiling / floor emissive averages, and the upstream
   runtime reflective setup (example.mjs: Floor diffuse
   0.5 metalness 0.7, PlatformTop metalness 0.85; here
   baseColor is scaled down for bob's traced area-light
   exposure) with a generated floor-tile PNG in the
   dropped Floor-normal slot. Generated PNGs fit the
   original WebP bufferViews, so no offsets shift.
   Geometry and node structure are untouched. *)

let read_bin file =
  let ic = open_in_bin file in
  let data = really_input_string ic (in_channel_length ic) in
  close_in ic; data

let write_bin file data =
  let oc = open_out_bin file in
  output_string oc data; close_out oc

let replace_once s old repl =
  let n = String.length old and m = String.length s in
  let rec find i =
    if i + n > m then -1
    else if String.sub s i n = old then i else find (i + 1)
  in
  let i = find 0 in
  if i < 0 then fail "showroom patch: pattern not found: %s" old;
  String.sub s 0 i ^ repl ^ String.sub s (i + n) (m - i - n)

(* Minimal stored-zlib grayscale PNG encoder (no external
   tools: the render Action installs only OCaml). *)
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
            lxor (!c lsr 8)) s;
  !c lxor 0xFFFFFFFF

let adler32 s =
  let a = ref 1 and b = ref 0 in
  String.iter
    (fun ch ->
       a := (!a + Char.code ch) mod 65521;
       b := (!b + !a) mod 65521) s;
  (!b lsl 16) lor !a

let be32 v =
  String.init 4 (fun i -> Char.chr ((v lsr (24 - 8 * i)) land 255))

let png_chunk typ data =
  be32 (String.length data) ^ typ ^ data
  ^ be32 (crc32 (typ ^ data))

let png_gray w h px =
  let raw = Buffer.create (h * (w + 1)) in
  for y = 0 to h - 1 do
    Buffer.add_char raw '\000';
    for x = 0 to w - 1 do
      Buffer.add_char raw (Char.chr (px x y))
    done
  done;
  let raw = Buffer.contents raw in
  let z = Buffer.create (String.length raw + 64) in
  Buffer.add_string z "\x78\x01";
  let n = String.length raw in
  let rec blocks off =
    let len = min 65535 (n - off) in
    Buffer.add_char z (if off + len >= n then '\001' else '\000');
    Buffer.add_char z (Char.chr (len land 255));
    Buffer.add_char z (Char.chr (len lsr 8));
    let nlen = len lxor 0xFFFF in
    Buffer.add_char z (Char.chr (nlen land 255));
    Buffer.add_char z (Char.chr (nlen lsr 8));
    Buffer.add_string z (String.sub raw off len);
    if off + len < n then blocks (off + len)
  in
  blocks 0;
  Buffer.add_string z (be32 (adler32 raw));
  "\x89PNG\r\n\x1a\n"
  ^ png_chunk "IHDR" (be32 w ^ be32 h ^ "\x08\x00\x00\x00\x00")
  ^ png_chunk "IDAT" (Buffer.contents z)
  ^ png_chunk "IEND" ""

let clamp255 v = max 0 (min 255 (int_of_float (v *. 255.0)))

(* Stone-panel baked gradient: darker top, bright warm
   bottom, soft side falloff (image row 0 = panel top,
   matching the upstream StonePanel orientation). *)
let panel_png =
  png_gray 64 128 (fun x y ->
    let v = float_of_int y /. 127.0 in
    let u = float_of_int x /. 63.0 in
    (* 0.55 base (line6): panel top luma 99 vs original
       109, bottom 165 vs 169 -- flatten, not brighten.
       Divided by 1.62 (line2 GPU fast wall calibration):
       panel emissiveStrength 7.5 -> 22 below; the divisor
       is empirically tuned so bob's panel luma is
       unchanged (153 vs 152 traced) while the GPU
       fast frame, which drops emissiveTexture and reads
       the flat factor x strength, gets panels at bob
       brightness instead of 0.43x. Fast calibration value
       registered in FAST.md, traced params unchanged. *)
    let grad = 0.55 +. 0.45 *. (v ** 1.5) in
    let edge = 0.78 +. 0.22 *. sin (3.14159265 *. u) in
    clamp255 (grad *. edge /. 1.62))

(* Flat dark emissive maps (line2 GPU fast wall
   calibration): wall/ceiling/floor/platform emissive
   factors are raised to fast-frame brightness below;
   bob multiplies factor x map, so a flat dark map keeps
   bob's effective emissive at the line6 values while the
   GPU fast frame (emissiveTexture dropped, flat factor
   read) sees the raised factor. The fast frame has no
   GI/env bounce, so walls presented at luma ~1 vs bob
   ~14-22 before this; see FAST.md. *)
let flat_png byte = png_gray 8 8 (fun _ _ -> byte)
let wall_map_png = flat_png 75
let ceiling_map_png = flat_png 140
let floor_map_png = flat_png 54
let platform_map_png = flat_png 54

(* Floor tiles: 8x8 over the room plane, dark grout. *)
let floor_png =
  png_gray 128 128 (fun x y ->
    if x mod 16 < 1 || y mod 16 < 1 then 60
    else 205 + ((x / 16 * 7 + y / 16 * 13) mod 5) * 6)

let showroom_patched file =
  Sys.file_exists file
  && (let data = read_bin file in
      let needle = "Walls-fastcal" in
      let n = String.length needle and m = String.length data in
      let rec go i =
        i + n <= m
        && (String.sub data i n = needle || go (i + 1))
      in
      go 0)

let patch_showroom file =
  let d = read_bin file in
  let u32 off =
    Char.code d.[off] + 256 * Char.code d.[off + 1]
    + 65536 * Char.code d.[off + 2]
    + 16777216 * Char.code d.[off + 3]
  in
  if String.sub d 0 4 <> "glTF" then fail "showroom: not a GLB";
  let jl = u32 12 in
  let json = String.sub d 20 jl in
  let bin_off = 20 + jl + 8 in
  let bin = Bytes.of_string
      (String.sub d bin_off (String.length d - bin_off)) in
  let j = json in
  (* Ceiling / Wall / Floor baked emissive averages, warm.
     Wall/ceiling raised (line6 fast wall calibration
     2026-12-31): bob drops the WebP baked maps, so the
     flat factor alone left walls at luma ~21-24 vs the
     original thumbnail's ~32 while panels already matched
     (~144 vs ~146); distribution fix, not exposure. *)
  (* Fast-raised factors (line2, see flat_png above):
     ceiling [0.09,0.072,0.05] -> [0.55,0.45,0.32] with
     map 140, wall [0.13,0.1,0.068] -> [1,0.85,0.6] x
     strength 1.6 with map 75, floor [0.02,0.016,0.011]
     -> [0.5,0.42,0.33] with map 54 (platform likewise);
     map bytes empirically tuned so bob traced luma is
     unchanged (mean 51.9 vs 51.7, wall 20.4 vs 20.7). *)
  let j = replace_once j
      "\"emissiveFactor\":[0.07782582938671112,0.07782582938671112,0.07782582938671112]"
      "\"emissiveFactor\":[0.55,0.45,0.32]" in
  let j = replace_once j
      "\"emissiveFactor\":[0.027691692113876343,0.027691692113876343,0.027691692113876343],\"emissiveTexture\":{\"index\":6}"
      "\"emissiveFactor\":[1,0.85,0.6],\"emissiveTexture\":{\"index\":6},\"extensions\":{\"KHR_materials_emissive_strength\":{\"emissiveStrength\":1.6}}" in
  let j = replace_once j
      "\"emissiveFactor\":[0.06336459517478943,0.06336459517478943,0.06336459517478943]"
      "\"emissiveFactor\":[0.5,0.42,0.33]" in
  (* Floor: upstream metalness 0.7 + tile map + sharp
     roughness (was default 1 once the map dropped).
     baseColor darkened (line6 fast calibration): at 0.22
     the drawn floor read mid-grey (p50 31-38 vs original
     24, tiles washed); original floor is near-black
     glossy, reflection carried by metalness. *)
  let j = replace_once j
      "\"baseColorFactor\":[0.029999999329447746,0.029999999329447746,0.03200000151991844,1],\"metallicRoughnessTexture\":{\"index\":3}"
      "\"baseColorFactor\":[0.07,0.07,0.075,1],\"baseColorTexture\":{\"index\":2},\"roughnessFactor\":0.16,\"metallicFactor\":0.7" in
  let j = replace_once j
      ",\"normalTexture\":{\"index\":2},\"occlusionTexture\":{\"index\":3}"
      "" in
  (* PlatformTop: upstream metalness 0.85 *)
  let j = replace_once j
      "\"baseColorFactor\":[0.012000000104308128,0.012000000104308128,0.013000000268220901,1],\"roughnessFactor\":0.05000000074505806,\"metallicFactor\":0"
      "\"baseColorFactor\":[0.09,0.09,0.095,1],\"roughnessFactor\":0.12,\"metallicFactor\":0.85" in
  let j = replace_once j
      "\"emissiveFactor\":[0.008115021511912346,0.008115021511912346,0.008115021511912346]"
      "\"emissiveFactor\":[0.5,0.42,0.33]" in
  (* Light strips warm white; panels warm cream gradient *)
  let j = replace_once j
      "\"emissiveFactor\":[0.949999988079071,0.9700000286102295,1]"
      "\"emissiveFactor\":[1,0.96,0.9]" in
  let j = replace_once j
      "\"emissiveFactor\":[1,1,1],\"emissiveTexture\":{\"index\":4},\"extensions\":{\"KHR_materials_emissive_strength\":{\"emissiveStrength\":6.599999904632568}}"
      "\"emissiveFactor\":[1,0.78,0.5],\"emissiveTexture\":{\"index\":4},\"extensions\":{\"KHR_materials_emissive_strength\":{\"emissiveStrength\":22}}" in
  (* Repurpose dropped WebP slots 2 (Floor-normal) and
     4 (StonePanel) as standard PNG sources *)
  let j = replace_once j
      "{\"sampler\":0,\"extensions\":{\"EXT_texture_webp\":{\"source\":2}}}"
      "{\"sampler\":0,\"source\":2}" in
  let j = replace_once j
      "{\"sampler\":0,\"extensions\":{\"EXT_texture_webp\":{\"source\":4}}}"
      "{\"sampler\":0,\"source\":4}" in
  let j = replace_once j
      "{\"name\":\"Floor-normal\",\"mimeType\":\"image/webp\",\"bufferView\":2}"
      "{\"name\":\"Floor-tiles\",\"mimeType\":\"image/png\",\"bufferView\":2}" in
  let j = replace_once j
      "{\"name\":\"StonePanel\",\"mimeType\":\"image/webp\",\"bufferView\":4}"
      "{\"name\":\"StonePanel-gradient\",\"mimeType\":\"image/png\",\"bufferView\":4}" in
  (* Flat dark emissive maps in the dropped WebP lightmap
     slots 0/1/5/6 (ceiling/floor/platform/wall), same
     repurpose as slots 2/4 above. *)
  let j =
    List.fold_left
      (fun j (slot, name) ->
         let j = replace_once j
             (Printf.sprintf
                "{\"sampler\":0,\"extensions\":{\"EXT_texture_webp\":{\"source\":%d}}}"
                slot)
             (Printf.sprintf "{\"sampler\":0,\"source\":%d}" slot)
         in
         replace_once j
           (Printf.sprintf
              "\"name\":\"%s-lightmap\",\"mimeType\":\"image/webp\",\"bufferView\":%d"
              name slot)
           (Printf.sprintf
              "\"name\":\"%s-fastcal\",\"mimeType\":\"image/png\",\"bufferView\":%d"
              name slot))
      j
      [ (0, "Ceiling"); (1, "Floor"); (5, "PlatformTop");
        (6, "Walls") ]
  in
  (* bufferViews 2 (off 129504, len 21576) and 4 (off
     269624, len 8742): generated PNGs fit inside *)
  if String.length floor_png > 21576
     || String.length panel_png > 8742 then
    fail "showroom patch: generated PNG exceeds its slot";
  let j = replace_once j
      "\"byteOffset\":129504,\"byteLength\":21576"
      (Printf.sprintf "\"byteOffset\":129504,\"byteLength\":%d"
         (String.length floor_png)) in
  let j = replace_once j
      "\"byteOffset\":269624,\"byteLength\":8742"
      (Printf.sprintf "\"byteOffset\":269624,\"byteLength\":%d"
         (String.length panel_png)) in
  let j =
    List.fold_left
      (fun j (off, len, png) ->
         if String.length png > len then
           fail "showroom patch: flat PNG exceeds its slot";
         replace_once j
           (Printf.sprintf "\"byteOffset\":%d,\"byteLength\":%d"
              off len)
           (Printf.sprintf "\"byteOffset\":%d,\"byteLength\":%d"
              off (String.length png)))
      j
      [ (48816, 35818, ceiling_map_png);
        (84640, 44862, floor_map_png);
        (278368, 26822, platform_map_png);
        (305192, 59174, wall_map_png) ]
  in
  Bytes.blit_string floor_png 0 bin 129504
    (String.length floor_png);
  Bytes.blit_string panel_png 0 bin 269624
    (String.length panel_png);
  Bytes.blit_string ceiling_map_png 0 bin 48816
    (String.length ceiling_map_png);
  Bytes.blit_string floor_map_png 0 bin 84640
    (String.length floor_map_png);
  Bytes.blit_string platform_map_png 0 bin 278368
    (String.length platform_map_png);
  Bytes.blit_string wall_map_png 0 bin 305192
    (String.length wall_map_png);
  let pad = (4 - (String.length j mod 4)) mod 4 in
  let j = j ^ String.make pad ' ' in
  let bin = Bytes.to_string bin in
  let total = 20 + String.length j + 8 + String.length bin in
  let hdr = Bytes.of_string (String.sub d 0 20) in
  let put off v =
    for k = 0 to 3 do
      Bytes.set hdr (off + k)
        (Char.chr ((v lsr (8 * k)) land 255))
    done
  in
  put 8 total; put 12 (String.length j);
  write_bin file
    (Bytes.to_string hdr ^ j
     ^ String.sub d (20 + jl) 8 ^ bin);
  Printf.printf
    "playcanvas_car: showroom materials patched (panel gradient + floor tiles PNG)\n%!"

(* ---- CarConcept node split + glass normalization ----
   bob splits multi-primitive meshes into Name_NN / part_NN
   parts (12 nodes: interior panels, rims, tires), names
   that exist in no GLB node, so the gpu-scene package
   (@node per part, one material per part) cannot state
   them. Rewrite the GLB JSON deterministically: one node
   + one single-primitive mesh per bob part, named
   Base / Base_p1 (unnamed tire nodes take their wheel
   group name + Tire), node TRS/matrix and children
   preserved (children ride the first primitive node),
   primitives/materials/accessors/BIN verbatim. Geometry
   and materials are untouched, so the bob traced frame
   is unchanged; main.rt/.humanoc name the split parts.
   Glass: transmission has no fast face, and the material
   states no baseColorFactor (white), which would draw a
   white canopy in the fast frame; state the dark tint
   bob's transmission glass already reads as (upstream
   tinted glass), roughness 0.05. Bob keeps transmission. *)

type json = JNull | JBool of bool | JNum of float
  | JStr of string | JArr of json list
  | JObj of (string * json) list

let json_parse s =
  let n = String.length s and pos = ref 0 in
  let ws () =
    while !pos < n
          && (s.[!pos] = ' ' || s.[!pos] = '\n'
              || s.[!pos] = '\r' || s.[!pos] = '\t')
    do incr pos done
  in
  let rec value () =
    ws ();
    match s.[!pos] with
    | '{' ->
      incr pos; ws ();
      if s.[!pos] = '}' then (incr pos; JObj [])
      else
        let rec items acc =
          ws ();
          let k = string () in
          ws ();
          if s.[!pos] <> ':' then fail "car json: colon";
          incr pos;
          let v = value () in
          ws ();
          match s.[!pos] with
          | ',' -> incr pos; items ((k, v) :: acc)
          | '}' -> incr pos; JObj (List.rev ((k, v) :: acc))
          | c -> fail "car json: obj %c" c
        in items []
    | '[' ->
      incr pos; ws ();
      if s.[!pos] = ']' then (incr pos; JArr [])
      else
        let rec items acc =
          let v = value () in
          ws ();
          match s.[!pos] with
          | ',' -> incr pos; items (v :: acc)
          | ']' -> incr pos; JArr (List.rev (v :: acc))
          | c -> fail "car json: arr %c" c
        in items []
    | '"' -> JStr (string ())
    | 't' -> pos := !pos + 4; JBool true
    | 'f' -> pos := !pos + 5; JBool false
    | 'n' -> pos := !pos + 4; JNull
    | _ ->
      let start = !pos in
      while !pos < n
            && (match s.[!pos] with
                | '0' .. '9' | '-' | '+' | '.' | 'e' | 'E' -> true
                | _ -> false)
      do incr pos done;
      JNum (float_of_string (String.sub s start (!pos - start)))
  and string () =
    if s.[!pos] <> '"' then fail "car json: string";
    incr pos;
    let b = Buffer.create 32 in
    while s.[!pos] <> '"' do
      if s.[!pos] = '\\' then begin
        incr pos;
        (match s.[!pos] with
         | 'n' -> Buffer.add_char b '\n'
         | 't' -> Buffer.add_char b '\t'
         | 'r' -> Buffer.add_char b '\r'
         | 'u' ->
           let h =
             int_of_string ("0x" ^ String.sub s (!pos + 1) 4)
           in
           pos := !pos + 4;
           if h < 128 then Buffer.add_char b (Char.chr h)
           else if h < 2048 then begin
             Buffer.add_char b (Char.chr (0xC0 lor (h lsr 6)));
             Buffer.add_char b (Char.chr (0x80 lor (h land 63)))
           end else begin
             Buffer.add_char b (Char.chr (0xE0 lor (h lsr 12)));
             Buffer.add_char b
               (Char.chr (0x80 lor ((h lsr 6) land 63)));
             Buffer.add_char b (Char.chr (0x80 lor (h land 63)))
           end
         | c -> Buffer.add_char b c);
        incr pos
      end else begin
        Buffer.add_char b s.[!pos];
        incr pos
      end
    done;
    incr pos;
    Buffer.contents b
  in
  value ()

let json_print j =
  let b = Buffer.create 65536 in
  let rec go = function
    | JNull -> Buffer.add_string b "null"
    | JBool v -> Buffer.add_string b (if v then "true" else "false")
    | JNum v ->
      if v = floor v && abs_float v < 1.0e15 then
        Buffer.add_string b (string_of_int (int_of_float v))
      else
        Buffer.add_string b (Printf.sprintf "%.17g" v)
    | JStr s ->
      Buffer.add_char b '"';
      String.iter
        (fun c ->
           match c with
           | '"' -> Buffer.add_string b "\\\""
           | '\\' -> Buffer.add_string b "\\\\"
           | c when Char.code c < 32 ->
             Buffer.add_string b
               (Printf.sprintf "\\u%04x" (Char.code c))
           | c -> Buffer.add_char b c)
        s;
      Buffer.add_char b '"'
    | JArr items ->
      Buffer.add_char b '[';
      List.iteri
        (fun i v -> if i > 0 then Buffer.add_char b ','; go v)
        items;
      Buffer.add_char b ']'
    | JObj pairs ->
      Buffer.add_char b '{';
      List.iteri
        (fun i (k, v) ->
           if i > 0 then Buffer.add_char b ',';
           go (JStr k);
           Buffer.add_char b ':';
           go v)
        pairs;
      Buffer.add_char b '}'
  in
  go j;
  Buffer.contents b

let jget j k =
  match j with
  | JObj pairs ->
    (try Some (List.assoc k pairs) with Not_found -> None)
  | _ -> None

let jarr = function Some (JArr l) -> l | _ -> []
let jstr = function Some (JStr s) -> s | _ -> ""

let jset j k v =
  match j with
  | JObj pairs ->
    if List.mem_assoc k pairs then
      JObj (List.map
              (fun (k2, v2) -> if k2 = k then (k, v) else (k2, v2))
              pairs)
    else JObj (pairs @ [ (k, v) ])
  | _ -> fail "car json: set on non-object"

let car_split_done file =
  Sys.file_exists file
  && (let data = read_bin file in
      let needle = "\"InteriorMid_p1\"" in
      let n = String.length needle and m = String.length data in
      let rec go i =
        i + n <= m
        && (String.sub data i n = needle || go (i + 1))
      in
      go 0)

let split_car file =
  let d = read_bin file in
  let u32 off =
    Char.code d.[off] + 256 * Char.code d.[off + 1]
    + 65536 * Char.code d.[off + 2]
    + 16777216 * Char.code d.[off + 3]
  in
  if String.sub d 0 4 <> "glTF" then fail "car: not a GLB";
  let jl = u32 12 in
  let root = json_parse (String.sub d 20 jl) in
  let bin_chunk = String.sub d (20 + jl) (String.length d - 20 - jl) in
  let nodes = jarr (jget root "nodes") in
  let meshes = jarr (jget root "meshes") in
  let parent = Array.make (List.length nodes) (-1) in
  List.iteri
    (fun i nd ->
       List.iter
         (function
           | JNum c -> parent.(int_of_float c) <- i
           | _ -> fail "car: child index not a number")
         (jarr (jget nd "children")))
    nodes;
  let new_meshes = ref [] in
  let new_nodes = ref [] in
  let first_node = Array.make (List.length nodes) (-1) in
  (* split sibling node indices per original node: they must
     stay reachable in the scene graph (bob traverses it and
     ignores unreachable nodes), as siblings of the first
     primitive node under the same parent. *)
  let siblings = Array.make (List.length nodes) [] in
  let seen = ref [] in
  List.iteri
    (fun i nd ->
       match jget nd "mesh" with
       | Some (JNum mf) ->
         let mesh = List.nth meshes (int_of_float mf) in
         let prims = jarr (jget mesh "primitives") in
         if prims = [] then fail "car: mesh without primitives";
         let base =
           let name = jstr (jget nd "name") in
           if name <> "" then name
           else if parent.(i) >= 0 then
             jstr (jget (List.nth nodes parent.(i)) "name")
             ^ "Tire"
           else fail "car: unnamed root mesh node %d" i
         in
         List.iteri
           (fun pi prim ->
              let name =
                if pi = 0 then base
                else Printf.sprintf "%s_p%d" base pi
              in
              if List.mem name !seen then
                fail "car: split name collision %s" name;
              seen := name :: !seen;
              let mesh_idx = List.length !new_meshes in
              new_meshes :=
                !new_meshes
                @ [ JObj [ ("name", JStr name);
                           ("primitives", JArr [ prim ]) ] ];
              let node_idx = List.length !new_nodes in
              if pi = 0 then first_node.(i) <- node_idx
              else siblings.(i) <- siblings.(i) @ [ node_idx ];
              let pairs =
                [ ("name", JStr name);
                  ("mesh", JNum (float_of_int mesh_idx)) ]
              in
              let pairs =
                List.fold_left
                  (fun acc k ->
                     match jget nd k with
                     | Some v -> acc @ [ (k, v) ]
                     | None -> acc)
                  pairs
                  [ "translation"; "rotation"; "scale"; "matrix" ]
              in
              let pairs =
                if pi = 0 then
                  match jget nd "children" with
                  | Some v -> pairs @ [ ("children", v) ]
                  | None -> pairs
                else pairs
              in
              new_nodes := !new_nodes @ [ JObj pairs ])
           prims
       | _ ->
         first_node.(i) <- List.length !new_nodes;
         new_nodes := !new_nodes @ [ nd ])
    nodes;
  (* remap children + scene roots to first-primitive nodes *)
  let remap j =
    JArr
      (List.map
         (function
           | JNum c ->
             JNum (float_of_int first_node.(int_of_float c))
           | _ -> fail "car: node index not a number")
         (jarr (Some j)))
  in
  let new_nodes =
    List.map
      (fun nd ->
         match jget nd "children" with
         | Some c -> jset nd "children" (remap c)
         | None -> nd)
      !new_nodes
  in
  (* attach split siblings under the original parent (or
     scene roots when the original node was a root) *)
  let extra_children = Array.make (List.length new_nodes) [] in
  let extra_roots = ref [] in
  Array.iteri
    (fun i sibs ->
       if sibs <> [] then
         if parent.(i) >= 0 then
           extra_children.(first_node.(parent.(i))) <-
             extra_children.(first_node.(parent.(i))) @ sibs
         else extra_roots := !extra_roots @ sibs)
    siblings;
  let new_nodes =
    List.mapi
      (fun idx nd ->
         if extra_children.(idx) = [] then nd
         else
           let cur = jarr (jget nd "children") in
           jset nd "children"
             (JArr
                (cur
                 @ List.map
                     (fun c -> JNum (float_of_int c))
                     extra_children.(idx))))
      new_nodes
  in
  let scenes =
    List.map
      (fun sc ->
         match jget sc "nodes" with
         | Some ns ->
           jset sc "nodes"
             (match remap ns with
              | JArr roots ->
                JArr
                  (roots
                   @ List.map
                       (fun c -> JNum (float_of_int c))
                       !extra_roots)
              | _ -> fail "car: scene roots not array")
         | None -> sc)
      (jarr (jget root "scenes"))
  in
  (* glass dark tint (see header) *)
  let materials =
    List.map
      (fun m ->
         if jstr (jget m "name") = "Glass" then
           let pbr =
             match jget m "pbrMetallicRoughness" with
             | Some p -> p
             | None -> JObj []
           in
           let pbr =
             jset pbr "baseColorFactor"
               (JArr [ JNum 0.015; JNum 0.015; JNum 0.02; JNum 1.0 ])
           in
           let pbr = jset pbr "roughnessFactor" (JNum 0.05) in
           jset m "pbrMetallicRoughness" pbr
         else m)
      (jarr (jget root "materials"))
  in
  let root = jset root "meshes" (JArr !new_meshes) in
  let root = jset root "nodes" (JArr new_nodes) in
  let root = jset root "scenes" (JArr scenes) in
  let root = jset root "materials" (JArr materials) in
  let j = json_print root in
  let pad = (4 - (String.length j mod 4)) mod 4 in
  let j = j ^ String.make pad ' ' in
  let total = 20 + String.length j + String.length bin_chunk in
  let hdr = Bytes.of_string (String.sub d 0 20) in
  let put off v =
    for k = 0 to 3 do
      Bytes.set hdr (off + k)
        (Char.chr ((v lsr (8 * k)) land 255))
    done
  in
  put 8 total;
  put 12 (String.length j);
  write_bin file (Bytes.to_string hdr ^ j ^ bin_chunk);
  Printf.printf
    "playcanvas_car: CarConcept split %d nodes -> %d parts, \
     glass tinted\n%!"
    (List.length nodes) (List.length new_nodes)

let () =
  (* Khronos original, uncompressed (PlayCanvas copy is
     Draco-compressed and bob refuses it, probed). *)
  if car_split_done "CarConcept.glb" then
    Printf.printf "playcanvas_car: CarConcept.glb cached (split)\n%!"
  else begin
    if not (Sys.file_exists "CarConcept.glb"
            && (Unix.stat "CarConcept.glb").Unix.st_size
               = 11778688)
    then
      fetch
        "https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Assets/main/Models/CarConcept/glTF-Binary/CarConcept.glb"
        "CarConcept.glb" 11778688
        "dee527d30d1989d6e5902e1c883b47b8";
    patch_license_plate "CarConcept.glb";
    split_car "CarConcept.glb"
  end;
  (* PlayCanvas showroom, pinned fetch + material
     compensation patch (see above); patched cache kept. *)
  if showroom_patched "car-showroom.glb" then
    Printf.printf
      "playcanvas_car: car-showroom.glb cached (patched)\n%!"
  else begin
    fetch
      "https://raw.githubusercontent.com/playcanvas/engine/main/examples/assets/models/car-showroom.glb"
      "car-showroom.glb" 373764
      "86442e10bd196239e180123e993834ab";
    patch_showroom "car-showroom.glb"
  end;
  print_endline "playcanvas_car: CarConcept.glb + car-showroom.glb ready"
