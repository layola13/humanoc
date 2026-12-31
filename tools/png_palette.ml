(* Recode palette PNGs to RGB8 PNG (OCaml glue, no Python).
   bob's picture reader accepts only 8/16-bit PNG/JPEG/HDR;
   some upstream textures are 1-bit colormap PNGs (e.g.
   fantasy_ui_borders/panel-border-010.png). The 2026-12-30
   asset audit C loads the true upstream file (pinned fetch,
   size+MD5) and recodes it losslessly here: same pixels,
   RGB8 container, derived file never committed.
   Supports colour type 3 (palette) at bit depths 1/2/4/8,
   non-interlaced, with PLTE and optional tRNS (alpha is
   dropped: bob texture= has no alpha channel surface;
   registered by callers). Full DEFLATE inflate below.
   Usage:
     #use "../../tools/png_palette.ml";;
     Png_palette.recode_rgb8 "panel-border-010.png"
       "panel-border-010-rgb.png"
   Also recode_rgba_rgb8: colour type 6 (RGBA8) -> RGB8,
   alpha dropped, RGB kept byte-identical. For upstream
   AlphaMode::Opaque materials (ssr icon.png) that is
   exactly what the upstream renderer samples; bob
   texture= would otherwise alpha-mask the picture. *)

module Png_palette = struct
  let fail fmt =
    Printf.ksprintf
      (fun msg -> prerr_endline ("png_palette: " ^ msg); exit 1)
      fmt

  (* ---- DEFLATE inflate (RFC 1951) over a zlib stream ---- *)
  type bits = { data : string; mutable pos : int; mutable acc : int;
                mutable nbits : int }

  let make_bits data = { data; pos = 0; acc = 0; nbits = 0 }

  let get_bit b =
    if b.nbits = 0 then begin
      if b.pos >= String.length b.data then fail "inflate: truncated";
      b.acc <- Char.code b.data.[b.pos];
      b.pos <- b.pos + 1;
      b.nbits <- 8
    end;
    let v = b.acc land 1 in
    b.acc <- b.acc lsr 1;
    b.nbits <- b.nbits - 1;
    v

  let get_bits b n =
    let v = ref 0 in
    for i = 0 to n - 1 do
      v := !v lor (get_bit b lsl i)
    done;
    !v

  (* Canonical Huffman: lengths array -> (counts, symbols sorted) *)
  type huff = { counts : int array; symbols : int array }

  let build_huff lengths =
    let counts = Array.make 16 0 in
    Array.iter (fun l -> counts.(l) <- counts.(l) + 1) lengths;
    counts.(0) <- 0;
    let offs = Array.make 16 0 in
    for i = 1 to 14 do
      offs.(i + 1) <- offs.(i) + counts.(i)
    done;
    let total = Array.fold_left (+) 0 counts in
    let symbols = Array.make total 0 in
    Array.iteri
      (fun sym l ->
         if l <> 0 then begin
           symbols.(offs.(l)) <- sym;
           offs.(l) <- offs.(l) + 1
         end)
      lengths;
    { counts; symbols }

  let decode b h =
    let code = ref 0 and first = ref 0 and index = ref 0 in
    let result = ref (-1) in
    for len = 1 to 15 do
      if !result < 0 then begin
        code := (!code lsl 1) lor get_bit b;
        let count = h.counts.(len) in
        if !code - !first < count then
          result := h.symbols.(!index + (!code - !first))
        else begin
          index := !index + count;
          first := (!first + count) lsl 1
        end
      end
    done;
    if !result < 0 then fail "inflate: bad huffman code";
    !result

  let length_base =
    [| 3;4;5;6;7;8;9;10;11;13;15;17;19;23;27;31;35;43;51;59;67;83;99;
       115;131;163;195;227;258 |]
  let length_extra =
    [| 0;0;0;0;0;0;0;0;1;1;1;1;2;2;2;2;3;3;3;3;4;4;4;4;5;5;5;5;0 |]
  let dist_base =
    [| 1;2;3;4;5;7;9;13;17;25;33;49;65;97;129;193;257;385;513;769;
       1025;1537;2049;3073;4097;6145;8193;12289;16385;24577 |]
  let dist_extra =
    [| 0;0;0;0;1;1;2;2;3;3;4;4;5;5;6;6;7;7;8;8;9;9;10;10;11;11;12;
       12;13;13 |]

  let inflate_block b out lit dist =
    let rec loop () =
      let sym = decode b lit in
      if sym < 256 then begin
        Buffer.add_char out (Char.chr sym);
        loop ()
      end else if sym = 256 then ()
      else begin
        let li = sym - 257 in
        if li >= Array.length length_base then
          fail "inflate: bad length symbol %d" sym;
        let len = length_base.(li) + get_bits b length_extra.(li) in
        let dsym = decode b dist in
        if dsym >= Array.length dist_base then
          fail "inflate: bad distance symbol %d" dsym;
        let d = dist_base.(dsym) + get_bits b dist_extra.(dsym) in
        let start = Buffer.length out - d in
        if start < 0 then fail "inflate: distance too far";
        for i = 0 to len - 1 do
          Buffer.add_char out (Buffer.nth out (start + i))
        done;
        loop ()
      end
    in
    loop ()

  let inflate_zlib data =
    if String.length data < 2 then fail "zlib: truncated";
    (* skip 2-byte zlib header; adler32 trailer ignored *)
    let b = make_bits (String.sub data 2 (String.length data - 2)) in
    let out = Buffer.create 4096 in
    let rec blocks () =
      let final = get_bit b in
      let typ = get_bits b 2 in
      (match typ with
       | 0 ->
           b.nbits <- 0;
           if b.pos + 4 > String.length b.data then
             fail "inflate: stored truncated";
           let len =
             Char.code b.data.[b.pos]
             lor (Char.code b.data.[b.pos + 1] lsl 8)
           in
           b.pos <- b.pos + 4;
           if b.pos + len > String.length b.data then
             fail "inflate: stored overrun";
           Buffer.add_substring out b.data b.pos len;
           b.pos <- b.pos + len
       | 1 ->
           let lit_len = Array.init 288 (fun i ->
             if i < 144 then 8 else if i < 256 then 9
             else if i < 280 then 7 else 8) in
           let dist_len = Array.make 32 5 in
           inflate_block b out (build_huff lit_len) (build_huff dist_len)
       | 2 ->
           let hlit = get_bits b 5 + 257 in
           let hdist = get_bits b 5 + 1 in
           let hclen = get_bits b 4 + 4 in
           let order =
             [| 16;17;18;0;8;7;9;6;10;5;11;4;12;3;13;2;14;1;15 |]
           in
           let clen = Array.make 19 0 in
           for i = 0 to hclen - 1 do
             clen.(order.(i)) <- get_bits b 3
           done;
           let chuff = build_huff clen in
           let lengths = Array.make (hlit + hdist) 0 in
           let i = ref 0 in
           while !i < hlit + hdist do
             let sym = decode b chuff in
             if sym < 16 then begin
               lengths.(!i) <- sym;
               i := !i + 1
             end else if sym = 16 then begin
               if !i = 0 then fail "inflate: repeat with no previous";
               let prev = lengths.(!i - 1) in
               let rep = 3 + get_bits b 2 in
               for _ = 1 to rep do
                 lengths.(!i) <- prev;
                 i := !i + 1
               done
             end else if sym = 17 then begin
               let rep = 3 + get_bits b 3 in
               i := !i + rep
             end else begin
               let rep = 11 + get_bits b 7 in
               i := !i + rep
             end
           done;
           let lit = build_huff (Array.sub lengths 0 hlit) in
           let dist = build_huff (Array.sub lengths hlit hdist) in
           inflate_block b out lit dist
       | _ -> fail "inflate: reserved block type");
      if final = 0 then blocks ()
    in
    blocks ();
    Buffer.contents out

  (* ---- PNG read (palette) ---- *)
  let be32 s i =
    (Char.code s.[i] lsl 24) lor (Char.code s.[i + 1] lsl 16)
    lor (Char.code s.[i + 2] lsl 8) lor Char.code s.[i + 3]

  let read_file f =
    let ic = open_in_bin f in
    let s = really_input_string ic (in_channel_length ic) in
    close_in ic; s

  (* ---- PNG write RGB8, stored deflate ---- *)
  let crc_table =
    Array.init 256 (fun n ->
      let c = ref n in
      for _ = 1 to 8 do
        c := if !c land 1 <> 0
          then 0xEDB88320 lxor (!c lsr 1) else !c lsr 1
      done;
      !c)

  let crc32 s =
    let c = ref 0xFFFFFFFF in
    String.iter
      (fun ch ->
         c := crc_table.((!c lxor Char.code ch) land 0xFF)
              lxor (!c lsr 8))
      s;
    !c lxor 0xFFFFFFFF

  let be32_bytes v =
    String.init 4 (fun i -> Char.chr ((v lsr (24 - 8 * i)) land 0xFF))

  let write_png_rgb8 path w h raw =
    (* raw: h rows of w*3 bytes, no filter bytes *)
    let scan = Buffer.create (h * (1 + w * 3)) in
    for y = 0 to h - 1 do
      Buffer.add_char scan '\000';
      Buffer.add_substring scan raw (y * w * 3) (w * 3)
    done;
    let scan = Buffer.contents scan in
    (* zlib: header + stored blocks + adler32 *)
    let z = Buffer.create (String.length scan + 64) in
    Buffer.add_string z "\120\001";
    let pos = ref 0 in
    while !pos < String.length scan do
      let len = min 65535 (String.length scan - !pos) in
      let final = if !pos + len = String.length scan then 1 else 0 in
      Buffer.add_char z (Char.chr final);
      Buffer.add_char z (Char.chr (len land 0xFF));
      Buffer.add_char z (Char.chr ((len lsr 8) land 0xFF));
      let nlen = len lxor 0xFFFF in
      Buffer.add_char z (Char.chr (nlen land 0xFF));
      Buffer.add_char z (Char.chr ((nlen lsr 8) land 0xFF));
      Buffer.add_substring z scan !pos len;
      pos := !pos + len
    done;
    let a = ref 1 and bb = ref 0 in
    String.iter
      (fun ch ->
         a := (!a + Char.code ch) mod 65521;
         bb := (!bb + !a) mod 65521)
      scan;
    Buffer.add_string z (be32_bytes ((!bb lsl 16) lor !a));
    let chunk oc typ data =
      output_string oc (be32_bytes (String.length data));
      output_string oc typ;
      output_string oc data;
      output_string oc (be32_bytes (crc32 (typ ^ data)))
    in
    let oc = open_out_bin path in
    output_string oc "\137PNG\r\n\026\n";
    chunk oc "IHDR"
      (be32_bytes w ^ be32_bytes h ^ "\008\002\000\000\000");
    chunk oc "IDAT" (Buffer.contents z);
    chunk oc "IEND" "";
    close_out oc

  let recode_rgb8 src dst =
    let s = read_file src in
    if String.length s < 8 || String.sub s 0 8 <> "\137PNG\r\n\026\n"
    then fail "%s: not a PNG" src;
    let w = ref 0 and h = ref 0 and depth = ref 0 in
    let palette = ref "" in
    let idat = Buffer.create 1024 in
    let pos = ref 8 in
    while !pos + 8 <= String.length s do
      let len = be32 s !pos in
      let typ = String.sub s (!pos + 4) 4 in
      let data = String.sub s (!pos + 8) len in
      (match typ with
       | "IHDR" ->
           w := be32 data 0;
           h := be32 data 4;
           depth := Char.code data.[8];
           let colour = Char.code data.[9] in
           if colour <> 3 then
             fail "%s: colour type %d, want palette (3)" src colour;
           if Char.code data.[12] <> 0 then
             fail "%s: interlaced PNG unsupported" src
       | "PLTE" -> palette := data
       | "IDAT" -> Buffer.add_string idat data
       | _ -> ());
      pos := !pos + 12 + len
    done;
    if !w = 0 || !palette = "" then fail "%s: missing IHDR/PLTE" src;
    let raw = inflate_zlib (Buffer.contents idat) in
    let row_bytes = (!w * !depth + 7) / 8 in
    if String.length raw < !h * (1 + row_bytes) then
      fail "%s: inflated data short (%d bytes)" src (String.length raw);
    (* unfilter *)
    let rows = Array.make !h "" in
    for y = 0 to !h - 1 do
      let off = y * (1 + row_bytes) in
      let filter = Char.code raw.[off] in
      let row = Bytes.of_string (String.sub raw (off + 1) row_bytes) in
      let prev = if y = 0 then Bytes.make row_bytes '\000'
        else Bytes.of_string rows.(y - 1) in
      for x = 0 to row_bytes - 1 do
        let a = if x = 0 then 0 else Char.code (Bytes.get row (x - 1)) in
        let bb = Char.code (Bytes.get prev x) in
        let c = if x = 0 then 0 else Char.code (Bytes.get prev (x - 1)) in
        let v = Char.code (Bytes.get row x) in
        let r = match filter with
          | 0 -> v
          | 1 -> v + a
          | 2 -> v + bb
          | 3 -> v + (a + bb) / 2
          | 4 ->
              let p = a + bb - c in
              let pa = abs (p - a) and pb = abs (p - bb)
              and pc = abs (p - c) in
              let pr = if pa <= pb && pa <= pc then a
                else if pb <= pc then bb else c in
              v + pr
          | _ -> fail "%s: bad filter %d" src filter
        in
        Bytes.set row x (Char.chr (r land 0xFF))
      done;
      rows.(y) <- Bytes.to_string row
    done;
    (* expand palette indices to RGB *)
    let out = Bytes.make (!w * !h * 3) '\000' in
    let per_byte = 8 / !depth in
    let mask = (1 lsl !depth) - 1 in
    for y = 0 to !h - 1 do
      for x = 0 to !w - 1 do
        let byte = Char.code rows.(y).[x / per_byte] in
        let shift = 8 - !depth * (x mod per_byte + 1) in
        let idx = (byte lsr shift) land mask in
        if idx * 3 + 2 >= String.length !palette then
          fail "%s: palette index %d out of range" src idx;
        let o = (y * !w + x) * 3 in
        Bytes.set out o !palette.[idx * 3];
        Bytes.set out (o + 1) !palette.[idx * 3 + 1];
        Bytes.set out (o + 2) !palette.[idx * 3 + 2]
      done
    done;
    write_png_rgb8 dst !w !h (Bytes.to_string out);
    Printf.printf "png_palette: %s -> %s (%dx%d palette depth %d)\n%!"
      src dst !w !h !depth

  (* RGBA8 (colour type 6) -> RGB8, alpha dropped. *)
  let recode_rgba_rgb8 src dst =
    let s = read_file src in
    if String.length s < 8 || String.sub s 0 8 <> "\137PNG\r\n\026\n"
    then fail "%s: not a PNG" src;
    let w = ref 0 and h = ref 0 in
    let idat = Buffer.create 1024 in
    let pos = ref 8 in
    while !pos + 8 <= String.length s do
      let len = be32 s !pos in
      let typ = String.sub s (!pos + 4) 4 in
      let data = String.sub s (!pos + 8) len in
      (match typ with
       | "IHDR" ->
           w := be32 data 0;
           h := be32 data 4;
           if Char.code data.[8] <> 8 || Char.code data.[9] <> 6 then
             fail "%s: depth %d colour %d, want RGBA8 (8/6)" src
               (Char.code data.[8]) (Char.code data.[9]);
           if Char.code data.[12] <> 0 then
             fail "%s: interlaced PNG unsupported" src
       | "IDAT" -> Buffer.add_string idat data
       | _ -> ());
      pos := !pos + 12 + len
    done;
    if !w = 0 then fail "%s: missing IHDR" src;
    let raw = inflate_zlib (Buffer.contents idat) in
    let row_bytes = !w * 4 in
    if String.length raw < !h * (1 + row_bytes) then
      fail "%s: inflated data short (%d bytes)" src (String.length raw);
    let rows = Array.make !h "" in
    for y = 0 to !h - 1 do
      let off = y * (1 + row_bytes) in
      let filter = Char.code raw.[off] in
      let row = Bytes.of_string (String.sub raw (off + 1) row_bytes) in
      let prev = if y = 0 then Bytes.make row_bytes '\000'
        else Bytes.of_string rows.(y - 1) in
      for x = 0 to row_bytes - 1 do
        let a = if x < 4 then 0 else Char.code (Bytes.get row (x - 4)) in
        let bb = Char.code (Bytes.get prev x) in
        let c = if x < 4 then 0 else Char.code (Bytes.get prev (x - 4)) in
        let v = Char.code (Bytes.get row x) in
        let r = match filter with
          | 0 -> v
          | 1 -> v + a
          | 2 -> v + bb
          | 3 -> v + (a + bb) / 2
          | 4 ->
              let p = a + bb - c in
              let pa = abs (p - a) and pb = abs (p - bb)
              and pc = abs (p - c) in
              let pr = if pa <= pb && pa <= pc then a
                else if pb <= pc then bb else c in
              v + pr
          | _ -> fail "%s: bad filter %d" src filter
        in
        Bytes.set row x (Char.chr (r land 0xFF))
      done;
      rows.(y) <- Bytes.to_string row
    done;
    let out = Bytes.make (!w * !h * 3) '\000' in
    for y = 0 to !h - 1 do
      for x = 0 to !w - 1 do
        let i = x * 4 and o = (y * !w + x) * 3 in
        Bytes.set out o rows.(y).[i];
        Bytes.set out (o + 1) rows.(y).[i + 1];
        Bytes.set out (o + 2) rows.(y).[i + 2]
      done
    done;
    write_png_rgb8 dst !w !h (Bytes.to_string out);
    Printf.printf "png_palette: %s -> %s (%dx%d RGBA8, alpha dropped)\n%!"
      src dst !w !h
end
