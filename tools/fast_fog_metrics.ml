(* fast_fog_metrics.ml -- line6 light-shaft quantitative acceptance.
   Frame formats found in-tree (2026-12-31):
     bob preview  preview/png/<example>.png  PNG RGB8 854x480
     fast/GPU     build/gpu-fog*.ppm         PPM P6, 427x240
                  (half res) / 854x480 (upsampled)
   Existing probes (fog_probe/calibration_probe) shell out to
   ffmpeg PNG->PPM; this tool decodes both natively (OCaml only,
   no Python, no ffmpeg) so a bob PNG and a fast PPM can be put
   on one ruler.  DEFLATE inflate adapted from tools/png_palette.ml.
   PNG: colour types 0/2/3/4/6, depth 8/16 (palette 1/2/4/8),
   non-interlaced; alpha ignored (frames are opaque).
   PPM: P6/P5 binary (maxval <=255, or 65535 big-endian), P3/P2.
   Anything else fails loud, never guessed.

   Metrics (luminance Y = .2126R+.7152G+.0722B, sRGB byte domain
   0..255; both frame kinds are 8-bit display-referred, so byte
   domain is the honest common ruler -- NOT linear HDR):
     mean, p5/p50/p95/p99          global exposure / wash-out
     dark<16, dark<32, bright>200  dark-field preservation:
                                   fog that lifts valleys shows
                                   up as dark fraction collapsing
     column profile over a vertical band (default y 10%..75%,
       excludes sky/sun disc at top and ground bounce at bottom;
       --band a:b to move it), box-smoothed (~w/128):
       col_p5/col_p50/col_p95
       peak_valley = col_p95/col_p5        shaft separation
       michelson   = (p95-p5)/(p95+p5)     bounded form
       top10_bot10 = mean(top decile cols)/mean(bottom decile)
       grad_mean / grad_p95  |d(col)/dx| of smoothed profile,
                             bytes per column: edge crispness
       peaks: local maxima (radius w/64) with prominence
              >= max(3B, 8% of col p95-p5) and height >= col_p70;
              count + (x, height, prominence) list.  One merged
              blob = 1 peak; separated shafts = several.
   With exactly two files a B/A ratio table is printed (bob
   first, fast second is the intended order).  NOTE: ratios are
   only an acceptance gate for the SAME scene/camera; different
   scenes give a ruler sanity check, not a verdict.
   bob traced stays sole acceptance truth; fast/GPU frames never
   enter preview/ledger (docs/FAST_PIPELINE.md).  This tool only
   measures; it writes nothing.

   Run:
     ocaml tools/fast_fog_metrics.ml --selftest
     ocaml tools/fast_fog_metrics.ml preview/png/volumetric_fog.png \
       build/gpu-fog-upsample.ppm
     ocaml tools/fast_fog_metrics.ml --tsv preview/png/*.png *)

let fail fmt =
  Printf.ksprintf (fun m -> prerr_endline ("fast_fog_metrics: " ^ m);
                   exit 1) fmt

type image = { w : int; h : int; rgb : bytes (* w*h*3, 8-bit *) }

let read_file path =
  let ic = try open_in_bin path
    with Sys_error e -> fail "%s" e in
  let n = in_channel_length ic in
  let s = really_input_string ic n in
  close_in ic; s

(* ---------- DEFLATE inflate (adapted from png_palette.ml) ---------- *)
type bits = { data : string; mutable pos : int; mutable acc : int;
              mutable nbits : int }
let make_bits data = { data; pos = 0; acc = 0; nbits = 0 }
let get_bit b =
  if b.nbits = 0 then begin
    if b.pos >= String.length b.data then fail "inflate: truncated";
    b.acc <- Char.code b.data.[b.pos];
    b.pos <- b.pos + 1; b.nbits <- 8
  end;
  let v = b.acc land 1 in
  b.acc <- b.acc lsr 1; b.nbits <- b.nbits - 1; v
let get_bits b n =
  let v = ref 0 in
  for i = 0 to n - 1 do v := !v lor (get_bit b lsl i) done; !v

type huff = { counts : int array; symbols : int array }
let build_huff lengths =
  let counts = Array.make 16 0 in
  Array.iter (fun l -> counts.(l) <- counts.(l) + 1) lengths;
  counts.(0) <- 0;
  let offs = Array.make 16 0 in
  for i = 1 to 14 do offs.(i + 1) <- offs.(i) + counts.(i) done;
  let symbols = Array.make (Array.fold_left (+) 0 counts) 0 in
  Array.iteri (fun sym l ->
    if l <> 0 then begin symbols.(offs.(l)) <- sym;
      offs.(l) <- offs.(l) + 1 end) lengths;
  { counts; symbols }
let decode b h =
  let code = ref 0 and first = ref 0 and index = ref 0 in
  let result = ref (-1) in
  for len = 1 to 15 do
    if !result < 0 then begin
      code := (!code lsl 1) lor get_bit b;
      let count = h.counts.(len) in
      if !code - !first < count
      then result := h.symbols.(!index + (!code - !first))
      else begin index := !index + count;
        first := (!first + count) lsl 1 end
    end
  done;
  if !result < 0 then fail "inflate: bad huffman code";
  !result

let length_base =
  [|3;4;5;6;7;8;9;10;11;13;15;17;19;23;27;31;35;43;51;59;67;83;99;
    115;131;163;195;227;258|]
let length_extra =
  [|0;0;0;0;0;0;0;0;1;1;1;1;2;2;2;2;3;3;3;3;4;4;4;4;5;5;5;5;0|]
let dist_base =
  [|1;2;3;4;5;7;9;13;17;25;33;49;65;97;129;193;257;385;513;769;
    1025;1537;2049;3073;4097;6145;8193;12289;16385;24577|]
let dist_extra =
  [|0;0;0;0;1;1;2;2;3;3;4;4;5;5;6;6;7;7;8;8;9;9;10;10;11;11;12;12;
    13;13|]

let inflate_block b out lit dist =
  let rec loop () =
    let sym = decode b lit in
    if sym < 256 then begin Buffer.add_char out (Char.chr sym); loop () end
    else if sym = 256 then ()
    else begin
      let li = sym - 257 in
      if li >= 29 then fail "inflate: bad length symbol %d" sym;
      let len = length_base.(li) + get_bits b length_extra.(li) in
      let dsym = decode b dist in
      if dsym >= 30 then fail "inflate: bad distance symbol %d" dsym;
      let d = dist_base.(dsym) + get_bits b dist_extra.(dsym) in
      let start = Buffer.length out - d in
      if start < 0 then fail "inflate: distance too far";
      for i = 0 to len - 1 do
        Buffer.add_char out (Buffer.nth out (start + i))
      done;
      loop ()
    end
  in loop ()

let inflate_zlib data =
  if String.length data < 2 then fail "inflate: short zlib stream";
  let b = make_bits data in
  b.pos <- 2; (* skip zlib header; adler32 trailer ignored *)
  let out = Buffer.create 65536 in
  let rec blocks () =
    let last = get_bit b in
    (match get_bits b 2 with
     | 0 ->
       b.nbits <- 0;
       if b.pos + 4 > String.length data then fail "inflate: stored truncated";
       let len = Char.code data.[b.pos] lor (Char.code data.[b.pos+1] lsl 8) in
       b.pos <- b.pos + 4;
       if b.pos + len > String.length data then fail "inflate: stored overrun";
       Buffer.add_substring out data b.pos len;
       b.pos <- b.pos + len
     | 1 ->
       let lit_len = Array.init 288 (fun i ->
         if i < 144 then 8 else if i < 256 then 9
         else if i < 280 then 7 else 8) in
       inflate_block b out (build_huff lit_len)
         (build_huff (Array.make 30 5))
     | 2 ->
       let hlit = get_bits b 5 + 257 in
       let hdist = get_bits b 5 + 1 in
       let hclen = get_bits b 4 + 4 in
       let order = [|16;17;18;0;8;7;9;6;10;5;11;4;12;3;13;2;14;1;15|] in
       let clen = Array.make 19 0 in
       for i = 0 to hclen - 1 do clen.(order.(i)) <- get_bits b 3 done;
       let chuff = build_huff clen in
       let lens = Array.make (hlit + hdist) 0 in
       let i = ref 0 in
       while !i < hlit + hdist do
         let sym = decode b chuff in
         if sym < 16 then begin lens.(!i) <- sym; incr i end
         else if sym = 16 then begin
           if !i = 0 then fail "inflate: repeat with no previous";
           let prev = lens.(!i - 1) in
           let rep = 3 + get_bits b 2 in
           for _ = 1 to rep do lens.(!i) <- prev; incr i done
         end else if sym = 17 then
           i := !i + 3 + get_bits b 3
         else if sym = 18 then
           i := !i + 11 + get_bits b 7
         else fail "inflate: bad code-length symbol %d" sym
       done;
       inflate_block b out
         (build_huff (Array.sub lens 0 hlit))
         (build_huff (Array.sub lens hlit hdist))
     | _ -> fail "inflate: reserved block type");
    if last = 0 then blocks ()
  in
  blocks (); Buffer.contents out

(* ---------- PNG ---------- *)
let be32 s i =
  (Char.code s.[i] lsl 24) lor (Char.code s.[i+1] lsl 16)
  lor (Char.code s.[i+2] lsl 8) lor Char.code s.[i+3]

let read_png path s =
  if String.length s < 8 || String.sub s 0 8 <> "\137PNG\r\n\026\n"
  then fail "%s: not a PNG" path;
  let w = ref 0 and h = ref 0 and depth = ref 0 and colour = ref (-1) in
  let palette = ref "" in
  let idat = Buffer.create 65536 in
  let pos = ref 8 in
  while !pos + 8 <= String.length s do
    let len = be32 s !pos in
    let typ = String.sub s (!pos + 4) 4 in
    if !pos + 12 + len > String.length s
    then fail "%s: truncated chunk %s" path typ;
    let data = String.sub s (!pos + 8) len in
    (match typ with
     | "IHDR" ->
       w := be32 data 0; h := be32 data 4;
       depth := Char.code data.[8]; colour := Char.code data.[9];
       if Char.code data.[12] <> 0
       then fail "%s: interlaced PNG unsupported" path
     | "PLTE" -> palette := data
     | "IDAT" -> Buffer.add_string idat data
     | _ -> ());
    pos := !pos + 12 + len
  done;
  if !w <= 0 || !h <= 0 then fail "%s: missing IHDR" path;
  let channels = match !colour with
    | 0 | 3 -> 1 | 2 -> 3 | 4 -> 2 | 6 -> 4
    | c -> fail "%s: colour type %d unsupported" path c in
  if !colour = 3 then begin
    if not (List.mem !depth [1;2;4;8])
    then fail "%s: palette depth %d unsupported" path !depth;
    if !palette = "" then fail "%s: palette PNG without PLTE" path
  end else if not (List.mem !depth [8;16]) then
    fail "%s: depth %d unsupported (want 8/16)" path !depth;
  let raw = inflate_zlib (Buffer.contents idat) in
  let row_bytes = (!w * channels * !depth + 7) / 8 in
  let bpp = max 1 (channels * !depth / 8) in
  if String.length raw < !h * (1 + row_bytes)
  then fail "%s: inflated data short (%d bytes)" path (String.length raw);
  (* unfilter in place into rows *)
  let rows = Bytes.make (!h * row_bytes) '\000' in
  for y = 0 to !h - 1 do
    let off = y * (1 + row_bytes) in
    let filter = Char.code raw.[off] in
    let dst = y * row_bytes in
    for x = 0 to row_bytes - 1 do
      let a = if x < bpp then 0
        else Char.code (Bytes.get rows (dst + x - bpp)) in
      let bb = if y = 0 then 0
        else Char.code (Bytes.get rows (dst - row_bytes + x)) in
      let c = if x < bpp || y = 0 then 0
        else Char.code (Bytes.get rows (dst - row_bytes + x - bpp)) in
      let v = Char.code raw.[off + 1 + x] in
      let r = match filter with
        | 0 -> v | 1 -> v + a | 2 -> v + bb
        | 3 -> v + (a + bb) / 2
        | 4 ->
          let p = a + bb - c in
          let pa = abs (p - a) and pb = abs (p - bb)
          and pc = abs (p - c) in
          v + (if pa <= pb && pa <= pc then a
               else if pb <= pc then bb else c)
        | f -> fail "%s: bad filter %d" path f in
      Bytes.set rows (dst + x) (Char.chr (r land 0xFF))
    done
  done;
  (* expand to RGB8 (16-bit: high byte; alpha dropped) *)
  let rgb = Bytes.make (!w * !h * 3) '\000' in
  let sample x y ch = (* 8-bit sample of channel ch at pixel x,y *)
    let i = (y * row_bytes) + (x * channels + ch) * (!depth / 8) in
    Char.code (Bytes.get rows i) in
  for y = 0 to !h - 1 do
    for x = 0 to !w - 1 do
      let o = (y * !w + x) * 3 in
      let r, g, b = match !colour with
        | 0 | 4 -> let v = sample x y 0 in (v, v, v)
        | 2 | 6 -> (sample x y 0, sample x y 1, sample x y 2)
        | 3 ->
          let per = 8 / !depth and mask = (1 lsl !depth) - 1 in
          let byte = Char.code (Bytes.get rows
                        (y * row_bytes + x / per)) in
          let idx = (byte lsr (8 - !depth * (x mod per + 1))) land mask in
          if idx * 3 + 2 >= String.length !palette
          then fail "%s: palette index %d out of range" path idx;
          (Char.code !palette.[idx*3], Char.code !palette.[idx*3+1],
           Char.code !palette.[idx*3+2])
        | _ -> assert false in
      Bytes.set rgb o (Char.chr r);
      Bytes.set rgb (o+1) (Char.chr g);
      Bytes.set rgb (o+2) (Char.chr b)
    done
  done;
  { w = !w; h = !h; rgb }

(* ---------- PPM/PGM ---------- *)
let read_ppm path s =
  let n = String.length s in
  let pos = ref 0 in
  let token () =
    let rec skip () =
      if !pos < n then
        match s.[!pos] with
        | ' ' | '\t' | '\n' | '\r' -> incr pos; skip ()
        | '#' -> while !pos < n && s.[!pos] <> '\n' do incr pos done; skip ()
        | _ -> () in
    skip ();
    let start = !pos in
    while !pos < n && not (List.mem s.[!pos] [' ';'\t';'\n';'\r';'#'])
      do incr pos done;
    if start = !pos then fail "%s: truncated PPM header" path;
    String.sub s start (!pos - start) in
  let magic = token () in
  let channels, binary = match magic with
    | "P6" -> (3, true) | "P5" -> (1, true)
    | "P3" -> (3, false) | "P2" -> (1, false)
    | m -> fail "%s: not PPM/PGM (magic %s)" path m in
  let int_tok what =
    match int_of_string_opt (token ()) with
    | Some v -> v | None -> fail "%s: bad PPM %s" path what in
  let w = int_tok "width" and h = int_tok "height" in
  let maxval = int_tok "maxval" in
  if w <= 0 || h <= 0 || maxval <= 0 || maxval > 65535
  then fail "%s: bad PPM geometry %dx%d maxval %d" path w h maxval;
  let scale v = if maxval = 255 then v else v * 255 / maxval in
  let rgb = Bytes.make (w * h * 3) '\000' in
  if binary then begin
    incr pos; (* single whitespace after maxval *)
    let bps = if maxval > 255 then 2 else 1 in
    if n - !pos < w * h * channels * bps
    then fail "%s: PPM raster short (%d bytes)" path (n - !pos);
    for i = 0 to w * h - 1 do
      let get ch =
        let j = !pos + (i * channels + ch) * bps in
        scale (if bps = 1 then Char.code s.[j]
               else (Char.code s.[j] lsl 8) lor Char.code s.[j+1]) in
      let r, g, b = if channels = 3
        then (get 0, get 1, get 2)
        else let v = get 0 in (v, v, v) in
      Bytes.set rgb (i*3) (Char.chr r);
      Bytes.set rgb (i*3+1) (Char.chr g);
      Bytes.set rgb (i*3+2) (Char.chr b)
    done
  end else
    for i = 0 to w * h - 1 do
      let get () = scale (int_tok "sample") in
      let r, g, b = if channels = 3
        then let r = get () in let g = get () in (r, g, get ())
        else let v = get () in (v, v, v) in
      Bytes.set rgb (i*3) (Char.chr r);
      Bytes.set rgb (i*3+1) (Char.chr g);
      Bytes.set rgb (i*3+2) (Char.chr b)
    done;
  { w; h; rgb }

let read_image path =
  let s = read_file path in
  if String.length s >= 8 && String.sub s 0 8 = "\137PNG\r\n\026\n"
  then read_png path s
  else if String.length s >= 2 && s.[0] = 'P'
          && List.mem s.[1] ['2';'3';'5';'6']
  then read_ppm path s
  else fail "%s: unknown frame format (want PNG or PPM/PGM)" path

(* ---------- metrics ---------- *)
type metrics = {
  path : string; w : int; h : int;
  mean : float; p5 : float; p50 : float; p95 : float; p99 : float;
  dark16 : float; dark32 : float; bright200 : float; sat250 : float;
  col_p5 : float; col_p50 : float; col_p95 : float;
  peak_valley : float; michelson : float; top10_bot10 : float;
  grad_mean : float; grad_p95 : float;
  peaks : (int * float * float) list; (* x, height, prominence *)
  band : float * float;
}

let pct_sorted a q = (* a sorted ascending, q in 0..1 *)
  let n = Array.length a in
  if n = 0 then 0.
  else begin
    let idx = q *. float_of_int (n - 1) in
    let lo = int_of_float idx in
    let hi = min (n - 1) (lo + 1) in
    a.(lo) +. (a.(hi) -. a.(lo)) *. (idx -. float_of_int lo)
  end

let compute path img band =
  let { w; h; rgb } = img in
  let npix = w * h in
  let hist = Array.make 256 0 in
  let sum = ref 0. in
  let lum = Array.make npix 0. in
  for i = 0 to npix - 1 do
    let r = float_of_int (Char.code (Bytes.get rgb (i*3))) in
    let g = float_of_int (Char.code (Bytes.get rgb (i*3+1))) in
    let b = float_of_int (Char.code (Bytes.get rgb (i*3+2))) in
    let y = 0.2126 *. r +. 0.7152 *. g +. 0.0722 *. b in
    lum.(i) <- y; sum := !sum +. y;
    let k = max 0 (min 255 (int_of_float (y +. 0.5))) in
    hist.(k) <- hist.(k) + 1
  done;
  let pct_hist q =
    let target = q *. float_of_int npix in
    let acc = ref 0 and res = ref 255 in
    for k = 0 to 255 do
      if !acc < int_of_float target || k = 0 then begin
        acc := !acc + hist.(k);
        if float_of_int !acc >= target && !res = 255 then res := k
      end
    done;
    float_of_int !res in
  let frac_below t =
    let c = ref 0 in
    for k = 0 to t - 1 do c := !c + hist.(k) done;
    float_of_int !c /. float_of_int npix in
  let frac_above t =
    let c = ref 0 in
    for k = t + 1 to 255 do c := !c + hist.(k) done;
    float_of_int !c /. float_of_int npix in
  (* column profile over band *)
  let y0 = max 0 (int_of_float (fst band *. float_of_int h)) in
  let y1 = min h (max (y0 + 1)
                    (int_of_float (snd band *. float_of_int h))) in
  let col = Array.make w 0. in
  for y = y0 to y1 - 1 do
    for x = 0 to w - 1 do col.(x) <- col.(x) +. lum.(y * w + x) done
  done;
  let rows = float_of_int (y1 - y0) in
  for x = 0 to w - 1 do col.(x) <- col.(x) /. rows done;
  (* box smooth, width ~w/128 (odd, >=3): kills per-pixel noise,
     keeps shaft-width structure *)
  let sw = let v = max 3 (w / 128) in if v mod 2 = 0 then v + 1 else v in
  let half = sw / 2 in
  let scol = Array.make w 0. in
  let prefix = Array.make (w + 1) 0. in
  for x = 0 to w - 1 do prefix.(x+1) <- prefix.(x) +. col.(x) done;
  for x = 0 to w - 1 do
    let a = max 0 (x - half) and b = min w (x + half + 1) in
    scol.(x) <- (prefix.(b) -. prefix.(a)) /. float_of_int (b - a)
  done;
  let sorted = Array.copy scol in
  Array.sort compare sorted;
  let col_p5 = pct_sorted sorted 0.05 in
  let col_p50 = pct_sorted sorted 0.50 in
  let col_p70 = pct_sorted sorted 0.70 in
  let col_p95 = pct_sorted sorted 0.95 in
  let decile = max 1 (w / 10) in
  let mean_range a lo hi =
    let s = ref 0. in
    for i = lo to hi - 1 do s := !s +. a.(i) done;
    !s /. float_of_int (hi - lo) in
  let bot10 = mean_range sorted 0 decile in
  let top10 = mean_range sorted (w - decile) w in
  (* gradient of smoothed profile *)
  let grads = Array.make (max 1 (w - 1)) 0. in
  for x = 0 to w - 2 do grads.(x) <- abs_float (scol.(x+1) -. scol.(x)) done;
  let gsorted = Array.copy grads in
  Array.sort compare gsorted;
  (* peaks with prominence *)
  let radius = max 4 (w / 64) in
  let prom_min = max 3.0 (0.08 *. (col_p95 -. col_p5)) in
  (* plateau-aware: saturated shafts have flat tops, so group
     contiguous local-max columns and take the group centre.
     1e-4 B tolerance: prefix-sum smoothing leaves float dust
     on flat profiles that would fragment plateaus *)
  let is_max x =
    let v = scol.(x) in
    v >= col_p70 &&
    (let ok = ref true in
     for d = -radius to radius do
       let xx = x + d in
       if xx >= 0 && xx < w && scol.(xx) > v +. 1e-4 then ok := false
     done; !ok) in
  let cands = ref [] in
  let x = ref 0 in
  while !x < w do
    if is_max !x then begin
      let x0 = !x in
      while !x < w && is_max !x do incr x done;
      let x1 = !x - 1 in
      let cx = (x0 + x1) / 2 and v = scol.((x0 + x1) / 2) in
      (* topographic prominence: scan each side until higher
         ground or the edge, tracking the lowest saddle; a peak
         group touching an edge is judged on its interior side
         only (broad diagonal shafts often peak at the frame
         edge and must not read as 0 peaks) *)
      let lmin = ref v and xx = ref (x0 - 1) in
      while !xx >= 0 && scol.(!xx) <= v +. 1e-4 do
        lmin := min !lmin scol.(!xx); decr xx
      done;
      let rmin = ref v and xx = ref (x1 + 1) in
      while !xx < w && scol.(!xx) <= v +. 1e-4 do
        rmin := min !rmin scol.(!xx); incr xx
      done;
      let prom =
        if x0 = 0 && x1 = w - 1 then 0.
        else if x0 = 0 then v -. !rmin
        else if x1 = w - 1 then v -. !lmin
        else v -. max !lmin !rmin in
      if prom >= prom_min then cands := (cx, v, prom) :: !cands
    end else incr x
  done;
  let by_prom = List.sort (fun (_,_,a) (_,_,b) -> compare b a) !cands in
  let peaks = ref [] in
  List.iter (fun (x, v, p) ->
    if List.for_all (fun (px, _, _) -> abs (px - x) > radius) !peaks
    then peaks := (x, v, p) :: !peaks) by_prom;
  let peaks = List.sort (fun (a,_,_) (b,_,_) -> compare a b) !peaks in
  { path; w; h; band;
    mean = !sum /. float_of_int npix;
    p5 = pct_hist 0.05; p50 = pct_hist 0.50;
    p95 = pct_hist 0.95; p99 = pct_hist 0.99;
    dark16 = frac_below 16; dark32 = frac_below 32;
    bright200 = frac_above 200; sat250 = frac_above 250;
    col_p5; col_p50; col_p95;
    peak_valley = col_p95 /. max 1.0 col_p5;
    michelson = (col_p95 -. col_p5) /. max 1.0 (col_p95 +. col_p5);
    top10_bot10 = top10 /. max 1.0 bot10;
    grad_mean = mean_range grads 0 (Array.length grads);
    grad_p95 = pct_sorted gsorted 0.95;
    peaks }

let print_human m =
  Printf.printf "%s  %dx%d  band y %.2f..%.2f\n" m.path m.w m.h
    (fst m.band) (snd m.band);
  Printf.printf
    "  mean %.2f  p5 %.0f p50 %.0f p95 %.0f p99 %.0f\n"
    m.mean m.p5 m.p50 m.p95 m.p99;
  Printf.printf
    "  dark<16 %.3f  dark<32 %.3f  bright>200 %.3f  sat>250 %.3f\n"
    m.dark16 m.dark32 m.bright200 m.sat250;
  Printf.printf
    "  col p5 %.2f p50 %.2f p95 %.2f  peak_valley %.3f  \
     michelson %.3f  top10/bot10 %.3f\n"
    m.col_p5 m.col_p50 m.col_p95 m.peak_valley m.michelson
    m.top10_bot10;
  Printf.printf "  col grad mean %.3f p95 %.3f B/col  peaks %d"
    m.grad_mean m.grad_p95 (List.length m.peaks);
  List.iter (fun (x, v, p) -> Printf.printf "  [x=%d h=%.1f prom=%.1f]"
                x v p) m.peaks;
  Printf.printf "\n%!"

let tsv_header =
  "path\tw\th\tmean\tp5\tp50\tp95\tp99\tdark16\tdark32\tbright200\t\
   sat250\tcol_p5\tcol_p50\tcol_p95\tpeak_valley\tmichelson\t\
   top10_bot10\tgrad_mean\tgrad_p95\tpeaks"
let print_tsv m =
  Printf.printf
    "%s\t%d\t%d\t%.2f\t%.0f\t%.0f\t%.0f\t%.0f\t%.3f\t%.3f\t%.3f\t\
     %.3f\t%.2f\t%.2f\t%.2f\t%.3f\t%.3f\t%.3f\t%.3f\t%.3f\t%d\n%!"
    m.path m.w m.h m.mean m.p5 m.p50 m.p95 m.p99 m.dark16 m.dark32
    m.bright200 m.sat250 m.col_p5 m.col_p50 m.col_p95 m.peak_valley
    m.michelson m.top10_bot10 m.grad_mean m.grad_p95
    (List.length m.peaks)

let print_compare a b =
  let row name va vb =
    Printf.printf "  %-14s A %9.3f  B %9.3f  B/A %s\n" name va vb
      (if abs_float va < 1e-9 then "  n/a"
       else Printf.sprintf "%7.3f" (vb /. va)) in
  Printf.printf "compare B/A  (A=%s  B=%s)\n" a.path b.path;
  Printf.printf "  (gate only if same scene/camera; else ruler check)\n";
  row "mean" a.mean b.mean;
  row "p95" a.p95 b.p95;
  row "dark<32" a.dark32 b.dark32;
  row "peak_valley" a.peak_valley b.peak_valley;
  row "michelson" a.michelson b.michelson;
  row "top10/bot10" a.top10_bot10 b.top10_bot10;
  row "grad_p95" a.grad_p95 b.grad_p95;
  Printf.printf "  %-14s A %9d  B %9d\n%!" "peaks"
    (List.length a.peaks) (List.length b.peaks)

(* ---------- selftest ---------- *)
let selftest () =
  let failures = ref 0 in
  let check name cond =
    if cond then Printf.printf "ok   %s\n%!" name
    else begin incr failures; Printf.printf "FAIL %s\n%!" name end in
  let approx a b tol = abs_float (a -. b) <= tol in
  let grey_img w h f =
    let rgb = Bytes.make (w * h * 3) '\000' in
    for y = 0 to h - 1 do
      for x = 0 to w - 1 do
        let v = max 0 (min 255 (f x y)) in
        let o = (y * w + x) * 3 in
        Bytes.set rgb o (Char.chr v);
        Bytes.set rgb (o+1) (Char.chr v);
        Bytes.set rgb (o+2) (Char.chr v)
      done
    done;
    { w; h; rgb } in
  (* uniform: no separation, no peaks *)
  let m = compute "uniform" (grey_img 256 128 (fun _ _ -> 100))
            (0.10, 0.75) in
  check "uniform mean=100" (approx m.mean 100. 0.6);
  check "uniform peak_valley=1" (approx m.peak_valley 1. 0.01);
  check "uniform peaks=0" (m.peaks = []);
  check "uniform dark32=0" (m.dark32 = 0.);
  (* 4 bright bars on dark field: separated shafts *)
  let bars x = List.exists (fun c -> abs (x - c) < 10)
                 [40; 100; 160; 220] in
  let m = compute "bars"
            (grey_img 256 128 (fun x _ -> if bars x then 200 else 20))
            (0.10, 0.75) in
  check "bars dark32 ~0.69" (approx m.dark32 0.6875 0.02);
  check "bars peak_valley > 5" (m.peak_valley > 5.);
  check "bars peaks=4" (List.length m.peaks = 4);
  check "bars grad_p95 > uniform" (m.grad_p95 > 1.);
  (* merged blob: one wide bar = 1 peak, same mean class *)
  let m1 = compute "blob"
             (grey_img 256 128
                (fun x _ -> if abs (x - 128) < 40 then 200 else 20))
             (0.10, 0.75) in
  check "blob peaks=1" (List.length m1.peaks = 1);
  (* washed valleys: same bars, valley lifted 20 -> 120 *)
  let mw = compute "washed"
             (grey_img 256 128 (fun x _ -> if bars x then 200 else 120))
             (0.10, 0.75) in
  check "washed peak_valley < bars/2"
    (mw.peak_valley < m.peak_valley /. 2.);
  check "washed dark32=0" (mw.dark32 = 0.);
  (* broad shaft peaking at frame edge still counts as a peak *)
  let me = compute "edge"
             (grey_img 256 128
                (fun x _ -> if x > 200 then 200 else 20))
             (0.10, 0.75) in
  check "edge peaks=1" (List.length me.peaks = 1);
  if List.length me.peaks <> 1 then print_human me;
  (* PPM roundtrip through a temp file *)
  let tmp = Filename.temp_file "ffm" ".ppm" in
  let oc = open_out_bin tmp in
  output_string oc "P6\n# comment\n4 2\n255\n";
  for _ = 1 to 8 do output_string oc "\255\000\000" done;
  close_out oc;
  let img = read_image tmp in
  Sys.remove tmp;
  check "ppm roundtrip 4x2 red"
    (img.w = 4 && img.h = 2
     && Char.code (Bytes.get img.rgb 0) = 255
     && Char.code (Bytes.get img.rgb 1) = 0);
  if !failures > 0 then begin
    Printf.printf "selftest: %d FAILURES\n" !failures; exit 1
  end else Printf.printf "selftest: all ok\n%!"

(* ---------- main ---------- *)
let () =
  let band = ref (0.10, 0.75) in
  let tsv = ref false in
  let files = ref [] in
  let args = Array.to_list Sys.argv |> List.tl in
  let rec parse = function
    | [] -> ()
    | "--selftest" :: rest -> selftest (); parse rest
    | "--tsv" :: rest -> tsv := true; parse rest
    | "--band" :: spec :: rest ->
      (match String.split_on_char ':' spec with
       | [a; b] ->
         (match float_of_string_opt a, float_of_string_opt b with
          | Some a, Some b when 0. <= a && a < b && b <= 1. ->
            band := (a, b)
          | _ -> fail "--band wants a:b with 0<=a<b<=1, got %s" spec)
       | _ -> fail "--band wants a:b, got %s" spec);
      parse rest
    | ("--help" | "-h") :: _ ->
      Printf.printf
        "usage: ocaml tools/fast_fog_metrics.ml [--band a:b] \
         [--tsv] [--selftest] FILE.png|FILE.ppm ...\n\
         two files => B/A compare table\n%!"; exit 0
    | f :: rest when String.length f > 0 && f.[0] = '-' ->
      fail "unknown flag %s (try --help)" f
    | f :: rest -> files := f :: !files; parse rest
  in
  parse args;
  let files = List.rev !files in
  if files = [] then begin
    if not (List.mem "--selftest" args) then
      fail "no files (try --help; --selftest runs synthetic checks)"
  end else begin
    let ms = List.map (fun f -> compute f (read_image f) !band) files in
    if !tsv then begin
      print_endline tsv_header;
      List.iter print_tsv ms
    end else begin
      List.iter print_human ms;
      match ms with
      | [a; b] -> print_compare a b
      | _ -> ()
    end
  end
