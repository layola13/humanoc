(* Shared generated-texture PNG writer for example gen.ml
   (OCaml glue). The asset examples need picture stand-ins for
   upstream artwork (bevy bird, panel border, sand photo):
   each deterministic pattern keeps the semantic role (pixel
   icon / border / sand / paint / ...) and aspect of the asset
   it stands in for; upstream artwork is not reproduced.
   Generated .png are gitignored, regenerated every render.
   Extracted from the 18 asset_* gen.ml copies (one shared
   implementation, no per-example duplication).

   Usage: #use "../../tools/texture_png.ml";;
          Texture_png.write_texture dir "picture.png" "icon" 320 240 *)

module Texture_png = struct
  (* Minimal PNG writer: RGB8, stored deflate blocks.
     Generated texture assets never enter the repo. *)
  let crc_table =
    Array.init 256 (fun n ->
      let c = ref n in
      for _ = 1 to 8 do
        c := if !c land 1 <> 0 then 0xEDB88320 lxor (!c lsr 1) else !c lsr 1
      done; !c)
  let crc32 s =
    let c = ref 0xFFFFFFFF in
    String.iter (fun ch ->
      c := crc_table.((!c lxor Char.code ch) land 0xFF) lxor (!c lsr 8)) s;
    !c lxor 0xFFFFFFFF
  let adler32 s =
    let a = ref 1 and b = ref 0 in
    String.iter (fun ch ->
      a := (!a + Char.code ch) mod 65521;
      b := (!b + !a) mod 65521) s;
    (!b lsl 16) lor !a
  let be32 n = String.init 4 (fun i -> Char.chr ((n lsr (24 - 8 * i)) land 0xFF))
  let png_chunk oc typ data =
    output_string oc (be32 (String.length data));
    output_string oc typ;
    output_string oc data;
    output_string oc (be32 (crc32 (typ ^ data)))
  let write_png path w h pixel =
    let raw = Buffer.create (h * (1 + 3 * w)) in
    for y = 0 to h - 1 do
      Buffer.add_char raw '\000';
      for x = 0 to w - 1 do
        let r, g, b = pixel x y in
        Buffer.add_char raw (Char.chr r);
        Buffer.add_char raw (Char.chr g);
        Buffer.add_char raw (Char.chr b)
      done
    done;
    let raw = Buffer.contents raw in
    let z = Buffer.create (String.length raw + 64) in
    Buffer.add_string z "\x78\x01";
    let n = String.length raw in
    let rec blocks i =
      let len = min 65535 (n - i) in
      Buffer.add_char z (if i + len >= n then '\001' else '\000');
      Buffer.add_char z (Char.chr (len land 0xFF));
      Buffer.add_char z (Char.chr ((len lsr 8) land 0xFF));
      let nlen = len lxor 0xFFFF in
      Buffer.add_char z (Char.chr (nlen land 0xFF));
      Buffer.add_char z (Char.chr ((nlen lsr 8) land 0xFF));
      Buffer.add_substring z raw i len;
      if i + len < n then blocks (i + len) in
    blocks 0;
    Buffer.add_string z (be32 (adler32 raw));
    let oc = open_out_bin path in
    output_string oc "\137PNG\r\n\026\n";
    png_chunk oc "IHDR" (be32 w ^ be32 h ^ "\008\002\000\000\000");
    png_chunk oc "IDAT" (Buffer.contents z);
    png_chunk oc "IEND" "";
    close_out oc
  
  (* Deterministic hash noise in [0,255]. *)
  let noise x y =
    let h = (x * 374761393 + y * 668265263) land 0x7fffffff in
    let h = (h lxor (h lsr 13)) * 1274126177 land 0x7fffffff in
    (h lsr 8) land 0xFF
  
  (* 5x7 pixel glyphs for the digits in "42". *)
  let glyph4 = [ "...#."; "..##."; ".#.#."; "#..#."; "#####"; "...#."; "...#." ]
  let glyph2 = [ ".###."; "#...#"; "....#"; "...#."; "..#.."; ".#..."; "#####" ]
  
  (* Generated picture stand-ins. Upstream artwork (bevy bird,
     panel border, sand photo) is not reproduced; each pattern
     keeps the semantic role (pixel icon / border / sand / paint)
     and aspect of the asset it stands in for. *)
  let pattern kind w h x y =
    let fx = float x /. float w and fy = float y /. float h in
    match kind with
    | "checker" ->
        if (x / 32 + y / 32) mod 2 = 0 then (238, 238, 240) else (40, 44, 52)
    | "border" ->
        let m = 14 in
        if x < m || y < m || x >= w - m || y >= h - m then (146, 96, 44)
        else if x < m + 6 || y < m + 6 || x >= w - m - 6 || y >= h - m - 6
        then (222, 184, 110)
        else (96, 64, 36)
    | "pixel_dark" | "pixel_big" ->
        let cell = if kind = "pixel_big" then 32 else 12 in
        let cx = x / cell and cy = y / cell in
        let gw = w / cell and gh = h / cell in
        let dx = float (cx - gw / 2) /. float (max 1 (gw / 2)) in
        let dy = float (cy - gh / 2) /. float (max 1 (gh / 2)) in
        if dx *. dx +. dy *. dy < 0.45 then (32, 34, 40)
        else if noise cx cy > 200 then (70, 76, 88)
        else (236, 238, 242)
    | "pixel_light" ->
        let cell = 12 in
        let cx = x / cell and cy = y / cell in
        let gw = w / cell and gh = h / cell in
        let dx = float (cx - gw / 2) /. float (max 1 (gw / 2)) in
        let dy = float (cy - gh / 2) /. float (max 1 (gh / 2)) in
        if dx *. dx +. dy *. dy < 0.45 then (240, 242, 246)
        else if noise cx cy > 200 then (90, 100, 118)
        else (34, 38, 48)
    | "icon" ->
        let dx = fx -. 0.5 and dy = fy -. 0.45 in
        if dx *. dx +. dy *. dy < 0.09 then (238, 240, 244)
        else if fy > 0.72 && fy < 0.8 && fx > 0.25 && fx < 0.75
        then (238, 240, 244)
        else (36, 40, 50)
    | "sand" ->
        let n = noise x y / 3 in
        (196 + n / 2, 168 + n / 3, 116 + n / 4)
    | "paint" ->
        let band = int_of_float (fy *. 6.) in
        let wobble = sin (fx *. 12. +. float band) *. 0.03 in
        if abs_float (fy -. (float band /. 6.) -. 0.08 -. wobble) < 0.035
        then
          [| (239, 68, 68); (249, 115, 22); (234, 179, 8);
             (34, 197, 94); (59, 130, 246); (139, 92, 246) |].(band mod 6)
        else (246, 246, 248)
    | "bars_green" ->
        if y mod 36 >= 10 && y mod 36 < 24 && x > 24
           && x < w - 24 - (y / 36 * 37 mod 90)
        then (50, 168, 82) else (30, 34, 40)
    | "textlines" ->
        if y mod 30 >= 8 && y mod 30 < 19 && x > 20
           && x < w - 20 - (y / 30 * 53 mod 110)
        then (232, 234, 238) else (34, 38, 46)
    | "num42" ->
        let scale = max 1 (w / 64) in
        let gx = (x - w / 2 + 7 * scale) / scale in
        let gy = (y - h / 2 + 3 * scale) / scale in
        let lit =
          if gy < 0 || gy >= 7 then false
          else if gx >= 0 && gx < 5 then (List.nth glyph4 gy).[gx] = '#'
          else if gx >= 7 && gx < 12 then (List.nth glyph2 gy).[gx - 7] = '#'
          else false in
        if lit then (245, 158, 11) else (32, 36, 44)
    | "globe" ->
        if noise (x / 18) (y / 18) > 150 then (52, 168, 96)
        else (44, 96, 196)
    | _ -> failwith ("unknown pattern " ^ kind)
  
  let write_texture dir file kind w h =
    write_png (dir ^ "/" ^ file) w h (pattern kind w h)
end
