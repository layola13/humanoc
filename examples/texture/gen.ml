(* Generator for examples/texture: Bevy examples/3d/texture.rs
   semantic copy (MIT/Apache-2.0 bevy). Upstream loads the
   bevy logo texture (aspect 0.25) onto three 8x2 Rectangle
   quads, all unlit with AlphaMode::Blend, each rotated -PI/5
   about X: the normal material at z=1.5, a red-modulated one
   (base colour srgba(1,0,0,0.5)) at the origin and a
   blue-modulated one (srgba(0,0,1,0.5)) at z=-1.5. Camera
   (3,5,8) looking at the origin, no lights (unlit).
   Bevy Y-up (x,y,z) -> humanoc Z-up (x,-z,y): quad centres
   (0,-1.5,0) normal, (0,0,0) red, (0,1.5,0) blue; camera
   (3,-8,5). The -PI/5 X-rotation maps the quad width axis
   to (1,0,0), its height axis to (0,sin(PI/5),cos(PI/5))
   and its normal to (0,-cos(PI/5),sin(PI/5)).

   The texture surface is real now: texture= part key ->
   bob mat(texture="logo.png", tscale=4) photo map, colour
   tint from the part colour, Blend alpha 0.5 from
   mat=<part>;alpha=0.5. logo.png is generated here (checker
   ground + "bevy" pixel wordmark, 256x64 = upstream aspect
   0.25) and never committed; the driver stages it beside
   the .pipe from the build-pipe #hb-asset manifest.
   Approximations:
   - Boxed world-space mapping, not UV: our GLB parts carry
     no UVs, so bob boxes the picture on at
     tscale tile metres; the wordmark repeats/crops with the
     tile instead of fitting the quad exactly as upstream
     UV sampling does. normal_tex=/uv=true would need a UV
     part (bob fails loudly without one, probed).
   - The upstream logo artwork (bird + wordmark, transparent
     background) is not reproduced; the generated picture is
     a checker + wordmark stand-in with the same aspect.
   - unlit: approximated by matte/plastic presets under an
     even frontal area light + weak sun (upstream has no
     lights at all); shading is therefore not perfectly flat.
   Run: (cd examples/texture && ocaml gen.ml)
   Parts are GLB via hb_geometry (tools/hb_geometry.ml glue) (AGENTS.md default). *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/bevy_asset.ml";;

(* Quad geometry is hb_geometry's cuboid under --basis
   (scene axes u/v/n); the logo picture is generated here
   (PNG writer below) and staged beside the .pipe by the
   driver from the build-pipe #hb-asset manifest. Scene
   composition lives in main.rt. *)
let pi = acos (-1.)

(* Minimal PNG writer: RGB8, stored (uncompressed) deflate
   blocks. Generated texture assets never enter the repo. *)
let crc_table =
  Array.init 256 (fun n ->
    let c = ref n in
    for _ = 1 to 8 do
      c := if !c land 1 <> 0 then 0xEDB88320 lxor (!c lsr 1) else !c lsr 1
    done;
    !c)

let crc32 s =
  let c = ref 0xFFFFFFFF in
  String.iter
    (fun ch ->
      c := crc_table.((!c lxor Char.code ch) land 0xFF) lxor (!c lsr 8))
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
    if i + len < n then blocks (i + len)
  in
  blocks 0;
  Buffer.add_string z (be32 (adler32 raw));
  let oc = open_out_bin path in
  output_string oc "\137PNG\r\n\026\n";
  png_chunk oc "IHDR" (be32 w ^ be32 h ^ "\008\002\000\000\000");
  png_chunk oc "IDAT" (Buffer.contents z);
  png_chunk oc "IEND" "";
  close_out oc

(* 5x7 pixel font for the "bevy" wordmark. *)
let glyphs =
  [ [ "#...."; "#...."; "####."; "#...#"; "#...#"; "#...#"; "####." ];
    [ "....."; "....."; ".###."; "#...#"; "#####"; "#...."; ".###." ];
    [ "....."; "....."; "#...#"; "#...#"; "#...#"; ".#.#."; "..#.." ];
    [ "....."; "....."; "#...#"; "#...#"; ".#.#."; "..#.."; ".##.." ] ]

(* 256x64 picture: light checker ground, dark wordmark
   centred (each font pixel 4x4 picture pixels). *)
let logo_pixel x y =
  let cell = 16 in
  let ground =
    if (x / cell + y / cell) mod 2 = 0 then (238, 238, 240)
    else (196, 200, 208)
  in
  let gx = (x - 68) / 4 and gy = (y - 18) / 4 in
  if x < 68 || y < 18 || gy >= 7 then ground
  else
    let letter = gx / 7 and col = gx mod 7 in
    if letter >= 4 || col >= 5 then ground
    else if (List.nth (List.nth glyphs letter) gy).[col] = '#' then
      (32, 32, 38)
    else ground

(* bob uv=true samples the picture vertically flipped (no flip
   surface; lighting/billboard precedent), so the pinned logo
   is decoded here and rewritten row-flipped as
   bevy_logo_flip.png: same artwork, generated, never
   committed. Pure OCaml inflate (zlib/deflate) + PNG
   unfilter for RGBA8, fail-loud on any other shape. *)
module Flip_png = struct
  let fail m = failwith ("texture flip: " ^ m)
  let read_all path =
    let ic = open_in_bin path in
    let n = in_channel_length ic in
    let b = Bytes.create n in
    really_input ic b 0 n; close_in ic; b
  let be32_at b i =
    (Char.code (Bytes.get b i) lsl 24)
    lor (Char.code (Bytes.get b (i + 1)) lsl 16)
    lor (Char.code (Bytes.get b (i + 2)) lsl 8)
    lor Char.code (Bytes.get b (i + 3))
  (* deflate bit reader, LSB first *)
  type bits = { data : bytes; mutable pos : int; mutable acc : int;
                mutable nbits : int }
  let get_bits st k =
    while st.nbits < k do
      if st.pos >= Bytes.length st.data then fail "inflate eof";
      st.acc <- st.acc lor (Char.code (Bytes.get st.data st.pos)
                            lsl st.nbits);
      st.pos <- st.pos + 1; st.nbits <- st.nbits + 8
    done;
    let v = st.acc land ((1 lsl k) - 1) in
    st.acc <- st.acc lsr k; st.nbits <- st.nbits - k; v
  (* canonical Huffman: lengths -> (code,len) per symbol *)
  let huff lengths =
    let maxlen = Array.fold_left max 0 lengths in
    let bl_count = Array.make (maxlen + 1) 0 in
    Array.iter (fun l -> if l > 0 then bl_count.(l) <- bl_count.(l) + 1)
      lengths;
    let next = Array.make (maxlen + 1) 0 in
    let code = ref 0 in
    for i = 1 to maxlen do
      code := (!code + bl_count.(i - 1)) lsl 1; next.(i) <- !code
    done;
    Array.mapi (fun _ l ->
      if l = 0 then (0, 0)
      else let c = next.(l) in next.(l) <- c + 1; (c, l)) lengths
  let decode st table =
    let code = ref 0 and len = ref 0 and found = ref (-1) in
    while !found < 0 do
      code := (!code lsl 1) lor get_bits st 1; incr len;
      if !len > 15 then fail "huffman overrun";
      Array.iteri (fun sym (c, l) ->
        if l = !len && c = !code then found := sym) table
    done; !found
  let length_base = [|3;4;5;6;7;8;9;10;11;13;15;17;19;23;27;31;35;43;
    51;59;67;83;99;115;131;163;195;227;258|]
  let length_extra = [|0;0;0;0;0;0;0;0;1;1;1;1;2;2;2;2;3;3;3;3;4;4;
    4;4;5;5;5;5;0|]
  let dist_base = [|1;2;3;4;5;7;9;13;17;25;33;49;65;97;129;193;257;
    385;513;769;1025;1537;2049;3073;4097;6145;8193;12289;16385;
    24577|]
  let dist_extra = [|0;0;0;0;1;1;2;2;3;3;4;4;5;5;6;6;7;7;8;8;9;9;
    10;10;11;11;12;12;13;13|]
  let inflate data =
    (* zlib header 2 bytes, adler trailer ignored *)
    let st = { data; pos = 2; acc = 0; nbits = 0 } in
    let out = Buffer.create 65536 in
    let rec block () =
      let bfinal = get_bits st 1 and btype = get_bits st 2 in
      (match btype with
       | 0 ->
         st.acc <- 0; st.nbits <- 0;
         let len = Char.code (Bytes.get data st.pos)
                   lor (Char.code (Bytes.get data (st.pos + 1)) lsl 8) in
         st.pos <- st.pos + 4;
         Buffer.add_subbytes out data st.pos len;
         st.pos <- st.pos + len
       | 1 | 2 ->
         let lit_len, dist_len =
           if btype = 1 then
             (Array.init 288 (fun i ->
                if i < 144 then 8 else if i < 256 then 9
                else if i < 280 then 7 else 8),
              Array.make 32 5)
           else begin
             let hlit = get_bits st 5 + 257 in
             let hdist = get_bits st 5 + 1 in
             let hclen = get_bits st 4 + 4 in
             let order = [|16;17;18;0;8;7;9;6;10;5;11;4;12;3;13;2;
                           14;1;15|] in
             let clen = Array.make 19 0 in
             for i = 0 to hclen - 1 do
               clen.(order.(i)) <- get_bits st 3
             done;
             let ctab = huff clen in
             let lens = Array.make (hlit + hdist) 0 in
             let i = ref 0 in
             while !i < hlit + hdist do
               let sym = decode st ctab in
               if sym < 16 then (lens.(!i) <- sym; incr i)
               else if sym = 16 then begin
                 let prev = lens.(!i - 1) in
                 let rep = 3 + get_bits st 2 in
                 for _ = 1 to rep do lens.(!i) <- prev; incr i done
               end else if sym = 17 then
                 i := !i + 3 + get_bits st 3
               else i := !i + 11 + get_bits st 7
             done;
             (Array.sub lens 0 hlit, Array.sub lens hlit hdist)
           end in
         let lit_tab = huff lit_len and dist_tab = huff dist_len in
         let rec syms () =
           let sym = decode st lit_tab in
           if sym < 256 then begin
             Buffer.add_char out (Char.chr sym); syms ()
           end else if sym = 256 then ()
           else begin
             let li = sym - 257 in
             if li >= 29 then fail "bad length symbol";
             let len = length_base.(li)
                       + get_bits st length_extra.(li) in
             let dsym = decode st dist_tab in
             if dsym >= 30 then fail "bad dist symbol";
             let dist = dist_base.(dsym)
                        + get_bits st dist_extra.(dsym) in
             let start = Buffer.length out - dist in
             if start < 0 then fail "dist too far";
             for k = 0 to len - 1 do
               Buffer.add_char out (Buffer.nth out (start + k))
             done;
             syms ()
           end in
         syms ()
       | _ -> fail "bad deflate btype");
      if bfinal = 0 then block ()
    in
    block (); Buffer.to_bytes out
  let paeth a b c =
    let p = a + b - c in
    let pa = abs (p - a) and pb = abs (p - b) and pc = abs (p - c) in
    if pa <= pb && pa <= pc then a else if pb <= pc then b else c
  let flip src dst =
    let b = read_all src in
    if Bytes.length b < 8
       || Bytes.sub_string b 1 3 <> "PNG" then fail "not png";
    let w = ref 0 and h = ref 0 in
    let idat = Buffer.create 16384 in
    let pos = ref 8 in
    while !pos + 8 <= Bytes.length b do
      let len = be32_at b !pos in
      let typ = Bytes.sub_string b (!pos + 4) 4 in
      if typ = "IHDR" then begin
        w := be32_at b (!pos + 8); h := be32_at b (!pos + 12);
        if Char.code (Bytes.get b (!pos + 16)) <> 8
           || Char.code (Bytes.get b (!pos + 17)) <> 6
        then fail "need RGBA8"
      end else if typ = "IDAT" then
        Buffer.add_subbytes idat b (!pos + 8) len;
      pos := !pos + 12 + len
    done;
    let raw = inflate (Buffer.to_bytes idat) in
    let stride = !w * 4 in
    if Bytes.length raw <> !h * (stride + 1) then fail "raw size";
    let px = Bytes.create (!h * stride) in
    for y = 0 to !h - 1 do
      let f = Char.code (Bytes.get raw (y * (stride + 1))) in
      for x = 0 to stride - 1 do
        let cur = Char.code (Bytes.get raw (y * (stride + 1) + 1 + x)) in
        let left = if x >= 4 then Char.code (Bytes.get px (y * stride + x - 4)) else 0 in
        let up = if y > 0 then Char.code (Bytes.get px ((y - 1) * stride + x)) else 0 in
        let ul = if x >= 4 && y > 0
                 then Char.code (Bytes.get px ((y - 1) * stride + x - 4)) else 0 in
        let pred = match f with
          | 0 -> 0 | 1 -> left | 2 -> up
          | 3 -> (left + up) / 2 | 4 -> paeth left up ul
          | _ -> fail "bad filter" in
        Bytes.set px (y * stride + x) (Char.chr ((cur + pred) land 0xFF))
      done
    done;
    (* write RGBA PNG, rows flipped, stored deflate *)
    let raw_out = Buffer.create (!h * (stride + 1)) in
    for y = !h - 1 downto 0 do
      Buffer.add_char raw_out '\000';
      Buffer.add_subbytes raw_out px (y * stride) stride
    done;
    let raw_s = Buffer.contents raw_out in
    let z = Buffer.create (String.length raw_s + 64) in
    Buffer.add_string z "\x78\x01";
    let n = String.length raw_s in
    let rec blocks i =
      let len = min 65535 (n - i) in
      Buffer.add_char z (if i + len >= n then '\001' else '\000');
      Buffer.add_char z (Char.chr (len land 0xFF));
      Buffer.add_char z (Char.chr ((len lsr 8) land 0xFF));
      let nlen = len lxor 0xFFFF in
      Buffer.add_char z (Char.chr (nlen land 0xFF));
      Buffer.add_char z (Char.chr ((nlen lsr 8) land 0xFF));
      Buffer.add_substring z raw_s i len;
      if i + len < n then blocks (i + len)
    in
    blocks 0;
    Buffer.add_string z (be32 (adler32 raw_s));
    let oc = open_out_bin dst in
    output_string oc "\137PNG\r\n\026\n";
    png_chunk oc "IHDR" (be32 !w ^ be32 !h ^ "\008\006\000\000\000");
    png_chunk oc "IDAT" (Buffer.contents z);
    png_chunk oc "IEND" "";
    close_out oc
end

let () =
  let u = (1., 0., 0.) in
  let v = (0., sin (pi /. 5.), cos (pi /. 5.)) in
  let n = (0., -.cos (pi /. 5.), sin (pi /. 5.)) in
  let quads =
    [ ("quad_normal.glb", (0., -1.5, 0.));
      ("quad_red.glb", (0., 0., 0.));
      ("quad_blue.glb", (0., 1.5, 0.)) ]
  in
  List.iter
    (fun (name, centre) ->
      Hb_geometry.obox_scene name centre (u, v, n) (4., 1., 0.03))
    quads;
  (* Real upstream logo (redo 2026-12-30 line3): pinned
     branding/bevy_logo_dark.png, size+md5 verified, never
     committed; sampled by quad UV (texture uv=true). The
     checker wordmark generator above is retired. *)
  Bevy_asset.fetch "assets/branding"
    [ ("bevy_logo_dark.png", 15161,
       "349e63bd89af69ef8301f7a4f167a699") ];
  Flip_png.flip "bevy_logo_dark.png" "bevy_logo_flip.png";
  print_endline "texture: 3 quads + bevy_logo_flip.png ready"
