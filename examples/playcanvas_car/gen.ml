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
   compensate), volumetric headlight beams (fog would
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
       109, bottom 165 vs 169 -- flatten, not brighten. *)
    let grad = 0.55 +. 0.45 *. (v ** 1.5) in
    let edge = 0.78 +. 0.22 *. sin (3.14159265 *. u) in
    clamp255 (grad *. edge))

(* Floor tiles: 8x8 over the room plane, dark grout. *)
let floor_png =
  png_gray 128 128 (fun x y ->
    if x mod 16 < 1 || y mod 16 < 1 then 60
    else 205 + ((x / 16 * 7 + y / 16 * 13) mod 5) * 6)

let showroom_patched file =
  Sys.file_exists file
  && (let data = read_bin file in
      let needle = "StonePanel-gradient" in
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
  let j = replace_once j
      "\"emissiveFactor\":[0.07782582938671112,0.07782582938671112,0.07782582938671112]"
      "\"emissiveFactor\":[0.09,0.072,0.05]" in
  let j = replace_once j
      "\"emissiveFactor\":[0.027691692113876343,0.027691692113876343,0.027691692113876343]"
      "\"emissiveFactor\":[0.13,0.1,0.068]" in
  let j = replace_once j
      "\"emissiveFactor\":[0.06336459517478943,0.06336459517478943,0.06336459517478943]"
      "\"emissiveFactor\":[0.02,0.016,0.011]" in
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
      "\"emissiveFactor\":[0.02,0.016,0.012]" in
  (* Light strips warm white; panels warm cream gradient *)
  let j = replace_once j
      "\"emissiveFactor\":[0.949999988079071,0.9700000286102295,1]"
      "\"emissiveFactor\":[1,0.96,0.9]" in
  let j = replace_once j
      "\"emissiveFactor\":[1,1,1],\"emissiveTexture\":{\"index\":4},\"extensions\":{\"KHR_materials_emissive_strength\":{\"emissiveStrength\":6.599999904632568}}"
      "\"emissiveFactor\":[1,0.78,0.5],\"emissiveTexture\":{\"index\":4},\"extensions\":{\"KHR_materials_emissive_strength\":{\"emissiveStrength\":7.5}}" in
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
  Bytes.blit_string floor_png 0 bin 129504
    (String.length floor_png);
  Bytes.blit_string panel_png 0 bin 269624
    (String.length panel_png);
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

let () =
  (* Khronos original, uncompressed (PlayCanvas copy is
     Draco-compressed and bob refuses it, probed). *)
  if Sys.file_exists "CarConcept.glb"
     && (Unix.stat "CarConcept.glb").Unix.st_size = 11778688
     && not (matches "CarConcept.glb" 11778688
               "dee527d30d1989d6e5902e1c883b47b8")
  then
    Printf.printf "playcanvas_car: CarConcept.glb cached (patched)\n%!"
  else
    fetch
      "https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Assets/main/Models/CarConcept/glTF-Binary/CarConcept.glb"
      "CarConcept.glb" 11778688
      "dee527d30d1989d6e5902e1c883b47b8";
  patch_license_plate "CarConcept.glb";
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
