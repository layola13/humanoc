(* fast_compare.ml -- fast vs bob traced comparison-image pipeline.
   Renders each named extracted example twice with bob from the
   SAME mount.pipe (same camera/scene/size/frame; only the mode
   flag differs): path-traced (--spp N, the sole acceptance
   truth) vs drawn (--fast), then composes one PNG grid with
   ffmpeg (one row per example, traced | fast), labelled FAST
   non-acceptance, with wall times and PSNR per row. The fast
   frame is diagnostic only: it never enters preview/, the
   gallery, the similarity ledger or verify (docs/
   FAST_PIPELINE.md). Nothing is faked: missing extract/bob/
   ffmpeg/font, bad flags and non-zero children fail loudly.
   No shell: fork+exec argv arrays (tools/humanoc.ml convention).
   Run: ocaml tools/fast_compare.ml [example ...] [--spp N]
          [--out PATH] [--root DIR] [--keep]
   e.g. ocaml tools/fast_compare.ml playcanvas_welcome \
          playcanvas_car --out playcanvas_fast_compare.png
   Defaults: example=pbr; spp = registered spp from
   tools/preview/traced_examples.txt when present, else 16;
   --spp overrides every row. out=<first>_fast_compare.png

   Env+planar triple mode (welcome/car before/after): compose
   existing frames, no rendering -- bob traced | fast without
   reflection | fast env+planar, one row per --triple, with
   whole-frame mean luma, bottom reflection-band luma, the
   changed-pixel (>=2B) reflection zone between the two fast
   frames, and PSNR of each fast frame vs traced. FAST panels
   stay labelled non-acceptance; --placeholder stamps the
   sheet as placeholder frames (e.g. planar-only before the
   env pass lands) so a placeholder can never pass as final.
     ocaml tools/fast_compare.ml --placeholder \
       --triple playcanvas_welcome preview/png/playcanvas_welcome.png \
         build/debug-main2.ppm build/gpu-welcome-planar.ppm \
       --triple playcanvas_car preview/png/playcanvas_car.png \
         build/gpu-scene/playcanvas_car/fast.ppm \
         build/gpu-scene/playcanvas_car/fast_planar.ppm \
       --out playcanvas_env_compare.png
   --env-planar with no --triple auto-discovers welcome+car
   frames at the conventional build/fast/<ex>/,
   build/gpu-scene/<ex>/ (fast_planar_main before the older
   composite fast_planar), build/gpu-<short>-planar-fast and
   preview/png/ paths and fails loudly listing every path
   tried when a panel is missing. A fast panel whose mean
   luma is <15% of traced is stamped 过黑 NEAR-BLACK on the
   panel and footer (<35%: 偏暗 DARK): a near-black derived
   frame must never pass as a calibrated no-reflection
   counterpart. --note TEXT (repeatable) adds a provenance
   caveat line to the footer (e.g. which pass a panel frame
   does or does not yet include).
   --refl-band F sets the reflection band as the bottom F
   fraction of the frame (default 0.34). *)
#load "unix.cma";;

let usage =
  "usage: ocaml tools/fast_compare.ml [example ...] [--spp N] \
   [--out PATH] [--root DIR] [--keep]\n\
   \  same mount.pipe per example, 854x480 frame 0: bob traced \
   (--spp N) vs bob --fast, one row per example\n\
   \  or: --triple EXAMPLE TRACED FAST_NOREF FAST_ENV_PLANAR \
   (repeatable) [--placeholder] [--refl-band F] [--note TEXT]\n\
   \  or: --env-planar (auto-discover welcome+car triple frames)\n\
   \  FAST panels are diagnostic only, NOT acceptance truth"

let fail code fmt =
  Printf.ksprintf (fun s -> prerr_endline ("fast_compare: " ^ s); exit code) fmt

let file_exists p = try ignore (Unix.stat p); true with _ -> false
let is_exec p =
  try Unix.access p [ Unix.X_OK ]; true with _ -> false

let read_lines path =
  let ic = open_in path in
  let rec loop acc =
    match input_line ic with
    | line -> loop (line :: acc)
    | exception End_of_file -> close_in ic; List.rev acc
  in loop []

let write_text path text =
  let oc = open_out path in
  output_string oc text; close_out oc

let rec mkdir_p dir =
  if dir = "" || dir = "." || file_exists dir then ()
  else begin mkdir_p (Filename.dirname dir); Unix.mkdir dir 0o755 end

(* Run argv (no shell) in [cwd], stdout+stderr to [log];
   returns (exit_code, wall_seconds). *)
let run ~cwd ~log argv =
  let t0 = Unix.gettimeofday () in
  match Unix.fork () with
  | 0 ->
    (try
       Unix.chdir cwd;
       let fd = Unix.openfile log
           [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_TRUNC ] 0o644 in
       Unix.dup2 fd Unix.stdout; Unix.dup2 fd Unix.stderr;
       Unix.close fd;
       Unix.execvp argv.(0) argv
     with _ -> exit 127)
  | pid ->
    let (_, status) = Unix.waitpid [] pid in
    let dt = Unix.gettimeofday () -. t0 in
    let code = match status with
      | Unix.WEXITED c -> c
      | Unix.WSIGNALED s -> 128 + s
      | Unix.WSTOPPED s -> 128 + s in
    (code, dt)

let run_or_fail ~cwd ~log argv what =
  let (code, dt) = run ~cwd ~log argv in
  if code <> 0 then begin
    Printf.eprintf "fast_compare: %s failed (exit %d), log tail:\n" what code;
    (try
       let lines = read_lines log in
       let n = List.length lines in
       List.iteri (fun i l -> if i >= n - 15 then prerr_endline l) lines
     with _ -> ());
    exit 1
  end;
  dt

(* bob prints one "render ..." summary line; surface it as
   provenance that the frame really came from bob. *)
let bob_render_line log =
  try
    read_lines log
    |> List.filter (fun l ->
         let n = String.length l in
         n >= 7 && String.sub l 0 7 = "render ")
    |> (function [] -> "(no render line in bob log)" | l :: _ -> l)
  with _ -> "(bob log unreadable)"

let find_font () =
  let candidates = [
    "/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc";
    "/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc";
    "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf";
  ] in
  match List.filter file_exists candidates with
  | f :: _ -> f
  | [] -> fail 1 "no label font found (tried %s); refusing \
                  unlabelled comparison" (String.concat ", " candidates)

(* Registered traced spp for [example] in traced_examples.txt:
   Some spp, or None when unregistered / registered "default"
   (bob default spp, no number to mirror). Second component
   says whether the example is registered traced at all. *)
let registered_spp root example =
  let path = root ^ "/tools/preview/traced_examples.txt" in
  if not (file_exists path) then (None, false)
  else
    let hit = ref (None, false) in
    read_lines path |> List.iter (fun line ->
      match String.split_on_char ' ' (String.trim line) with
      | name :: spp_s :: _ when name = example ->
        hit := (int_of_string_opt spp_s, true)
      | [ name ] when name = example -> hit := (None, true)
      | _ -> ());
    !hit

(* PSNR between two same-size frames via ffmpeg; "inf" when
   identical. Diagnostic number only, not a similarity score. *)
let psnr ~tmp traced fast =
  let log = tmp ^ "/psnr.log" in
  let (code, _) = run ~cwd:tmp ~log
      [| "ffmpeg"; "-v"; "info"; "-i"; traced; "-i"; fast;
         "-filter_complex"; "psnr"; "-f"; "null"; "-" |] in
  if code <> 0 then "n/a"
  else
    let found = ref "n/a" in
    (try
       read_lines log |> List.iter (fun line ->
         (* ... PSNR ... average:23.456 min:... *)
         let key = "average:" in
         let kl = String.length key and ll = String.length line in
         let rec scan i =
           if i + kl <= ll then
             if String.sub line i kl = key then
               let rest = String.sub line (i + kl) (ll - i - kl) in
               found := (match String.split_on_char ' ' rest with
                         | v :: _ -> v | [] -> "n/a")
             else scan (i + 1)
         in scan 0)
     with _ -> ());
    !found

(* ---- env+planar triple mode: existing frames, quantified ---- *)

type triple = {
  t_example : string;
  t_traced : string;
  t_fast : string;      (* fast, no reflection *)
  t_env : string;       (* fast, env+planar *)
}

(* Decode any ffmpeg-readable frame to a P6 PPM and read it.
   Returns (w, h, rgb bytes). Loud on anything unexpected:
   a silently misread frame would poison the quantification. *)
let read_frame ~tmp tag path =
  if not (file_exists path) then fail 1 "frame missing: %s" path;
  let ppm = tmp ^ "/" ^ tag ^ ".ppm" in
  let _ = run_or_fail ~cwd:tmp ~log:(tmp ^ "/" ^ tag ^ ".log")
      [| "ffmpeg"; "-y"; "-v"; "error"; "-i"; path;
         "-frames:v"; "1"; ppm |]
      ("ffmpeg decode " ^ path) in
  let ic = open_in_bin ppm in
  let data = really_input_string ic (in_channel_length ic) in
  close_in ic;
  let n = String.length data and pos = ref 0 in
  let token () =
    while !pos < n && (data.[!pos] = ' ' || data.[!pos] = '\n'
                       || data.[!pos] = '\r' || data.[!pos] = '\t'
                       || data.[!pos] = '#') do
      if data.[!pos] = '#' then
        while !pos < n && data.[!pos] <> '\n' do incr pos done
      else incr pos
    done;
    let start = !pos in
    while !pos < n && data.[!pos] > ' ' do incr pos done;
    String.sub data start (!pos - start) in
  if token () <> "P6" then fail 1 "not a P6 PPM after decode: %s" path;
  let w = int_of_string (token ()) and h = int_of_string (token ()) in
  if token () <> "255" then fail 1 "PPM maxval <> 255: %s" path;
  incr pos; (* single whitespace after maxval *)
  if w <= 0 || h <= 0 || !pos + w * h * 3 > n then
    fail 1 "truncated frame %dx%d: %s" w h path;
  (w, h, String.sub data !pos (w * h * 3))

let luma_at rgb i =
  0.2126 *. float_of_int (Char.code rgb.[i])
  +. 0.7152 *. float_of_int (Char.code rgb.[i + 1])
  +. 0.0722 *. float_of_int (Char.code rgb.[i + 2])

(* Whole-frame mean luma and bottom-band mean luma. *)
let frame_means ~band (w, h, rgb) =
  let y0 = int_of_float (float_of_int h *. (1. -. band)) in
  let sum = ref 0. and band_sum = ref 0. and band_n = ref 0 in
  for y = 0 to h - 1 do
    for x = 0 to w - 1 do
      let l = luma_at rgb ((y * w + x) * 3) in
      sum := !sum +. l;
      if y >= y0 then begin band_sum := !band_sum +. l; incr band_n end
    done
  done;
  (!sum /. float_of_int (w * h),
   if !band_n = 0 then 0. else !band_sum /. float_of_int !band_n)

(* Reflection zone = pixels the env+planar pass actually moved
   vs fast-no-reflection (max channel |delta| >= 2B). Returns
   (zone % of frame, zone mean luma fast, zone mean luma env,
   zone mean per-channel |delta|, changed % outside the band).
   Env light legitimately moves pixels outside the floor band;
   that share is reported, not hidden. *)
let refl_zone ~band (w, h, fast) (_, _, env) =
  let y0 = int_of_float (float_of_int h *. (1. -. band)) in
  let zone = ref 0 and outside = ref 0 in
  let lf = ref 0. and le = ref 0. and dd = ref 0. in
  for y = 0 to h - 1 do
    for x = 0 to w - 1 do
      let i = (y * w + x) * 3 in
      let d c = abs (Char.code env.[i + c] - Char.code fast.[i + c]) in
      let dmax = max (d 0) (max (d 1) (d 2)) in
      if dmax >= 2 then begin
        incr zone;
        if y < y0 then incr outside;
        lf := !lf +. luma_at fast i;
        le := !le +. luma_at env i;
        dd := !dd +. float_of_int (d 0 + d 1 + d 2) /. 3.
      end
    done
  done;
  let total = float_of_int (w * h) in
  let z = float_of_int !zone in
  (100. *. z /. total,
   (if !zone = 0 then 0. else !lf /. z),
   (if !zone = 0 then 0. else !le /. z),
   (if !zone = 0 then 0. else !dd /. z),
   100. *. float_of_int !outside /. total)

let short_name example =
  let p = "playcanvas_" in
  if String.length example > String.length p
     && String.sub example 0 (String.length p) = p
  then String.sub example (String.length p)
         (String.length example - String.length p)
  else example

(* Conventional frame locations for --env-planar auto-discovery.
   First existing candidate wins; none existing fails loudly
   with the full tried list (never a silent substitute). *)
let discover root example =
  let s = short_name example in
  let pick what candidates =
    match List.filter file_exists candidates with
    | p :: _ -> p
    | [] -> fail 1 "%s %s frame not found, tried:\n  %s" example what
              (String.concat "\n  " candidates) in
  let traced = pick "traced"
      [ root ^ "/preview/png/" ^ example ^ ".png" ] in
  let fast = pick "fast-no-reflection" (List.concat_map (fun base ->
      [ base ^ ".ppm"; base ^ ".png" ])
      ([ root ^ "/build/fast/" ^ example ^ "/fast_norefl";
         root ^ "/build/fast/" ^ example ^ "/fast";
         root ^ "/build/gpu-scene/" ^ example ^ "/fast";
         root ^ "/build/" ^ example ^ "_fast_norefl";
         root ^ "/build/" ^ example ^ "_fast";
         root ^ "/build/gpu-" ^ s ^ "-fast-norefl" ]
       (* welcome has no calibrated no-reflection frame yet;
          the derived-package main debug frame is the only
          counterpart on disk and the sheet stamps it 过黑.
          Example-scoped so another example can never pick
          up the welcome frame as its own panel. *)
       @ (if example = "playcanvas_welcome"
          then [ root ^ "/build/debug-main2" ] else []))) in
  let env = pick "fast-env+planar" (List.concat_map (fun base ->
      [ base ^ ".ppm"; base ^ ".png" ])
      [ root ^ "/build/fast/" ^ example ^ "/fast_env_planar";
        root ^ "/build/fast/" ^ example ^ "/env_planar";
        root ^ "/build/gpu-scene/" ^ example ^ "/fast_env_planar";
        (* planar joined into the main frame (line4/line5)
           supersedes the older readback-composite frames *)
        root ^ "/build/gpu-scene/" ^ example ^ "/fast_planar_main";
        root ^ "/build/gpu-" ^ s ^ "-planar-fast";
        root ^ "/build/gpu-scene/" ^ example ^ "/fast_planar";
        root ^ "/build/" ^ example ^ "_env_planar";
        root ^ "/build/gpu-" ^ s ^ "-planar" ]) in
  { t_example = example; t_traced = traced; t_fast = fast; t_env = env }

(* Honesty stamp for a fast panel vs its traced panel:
   mean luma ratio <0.15 near-black, <0.35 dark. *)
let dark_stamp traced_mean fast_mean =
  if traced_mean <= 0. then ""
  else
    let r = fast_mean /. traced_mean in
    if r < 0.15 then " 过黑NEAR-BLACK非校准"
    else if r < 0.35 then " 偏暗DARK"
    else ""

let run_triples ~triples ~placeholder ~band ~notes ~out ~keep =
  let font = find_font () in
  mkdir_p (Filename.dirname out);
  let base = try Sys.getenv "TMPDIR" with Not_found -> "/tmp" in
  let rec attempt n =
    let p = Printf.sprintf "%s/fast_compare_%d_%d"
        base (Unix.getpid ()) n in
    try Unix.mkdir p 0o700; p
    with Unix.Unix_error (Unix.EEXIST, _, _) ->
      if n >= 100 then fail 1 "cannot create temp dir under %s" base
      else attempt (n + 1) in
  let tmp = attempt 0 in
  let abs p = if Filename.is_relative p
    then Filename.concat (Sys.getcwd ()) p else p in
  let rows = List.mapi (fun i t ->
    let traced = abs t.t_traced and fast = abs t.t_fast
    and env = abs t.t_env in
    let ft = read_frame ~tmp (Printf.sprintf "r%d_traced" i) traced in
    let ff = read_frame ~tmp (Printf.sprintf "r%d_fast" i) fast in
    let fe = read_frame ~tmp (Printf.sprintf "r%d_env" i) env in
    let (w, h, _) = ft in
    List.iter (fun (what, (w2, h2, _)) ->
      if w2 <> w || h2 <> h then
        fail 1 "%s %s frame is %dx%d, traced is %dx%d; \
                refusing mismatched triple"
          t.t_example what w2 h2 w h)
      [ ("fast-no-reflection", ff); ("fast-env+planar", fe) ];
    let (mt, bt) = frame_means ~band ft in
    let (mf, bf) = frame_means ~band ff in
    let (me, be) = frame_means ~band fe in
    let (zone_pct, zone_f, zone_e, zone_d, outside_pct) =
      refl_zone ~band ff fe in
    let psnr_f = psnr ~tmp traced fast in
    let psnr_e = psnr ~tmp traced env in
    Printf.printf
      "fast_compare: %s %dx%d mean luma traced %.2f fast-norefl %.2f%s \
       env+planar %.2f%s | band %.2f/%.2f/%.2f | refl zone %.2f%% \
       luma %.2f->%.2f mean|d| %.2fB outside-band changed %.2f%% | \
       PSNR vs traced norefl %s dB env+planar %s dB%s\n%!"
      t.t_example w h mt mf (dark_stamp mt mf) me (dark_stamp mt me)
      bt bf be zone_pct zone_f zone_e zone_d
      outside_pct psnr_f psnr_e
      (if placeholder then " [PLACEHOLDER]" else "");
    (t, traced, fast, env, mt, mf, me, bt, bf, be,
     zone_pct, zone_f, zone_e, zone_d, outside_pct, psnr_f, psnr_e))
    triples in
  write_text (tmp ^ "/title.txt")
    (Printf.sprintf "%s  env+planar 前后对比%s"
       (String.concat " + " (List.map (fun t -> t.t_example) triples))
       (if placeholder then "  占位帧 PLACEHOLDER 非最终" else ""));
  List.iteri (fun i (t, _, _, _, mt, mf, me, _, _, _, _, _, _, _, _,
                     _, _) ->
    (* short name: full example + dark stamp overflows the
       560px panel and collides with the next label *)
    write_text (Printf.sprintf "%s/label_%d_0.txt" tmp i)
      (Printf.sprintf "%s  BOB TRACED 验收真相" (short_name t.t_example));
    write_text (Printf.sprintf "%s/label_%d_1.txt" tmp i)
      (Printf.sprintf "%s  FAST 无反射 非验收%s" (short_name t.t_example)
         (dark_stamp mt mf));
    write_text (Printf.sprintf "%s/label_%d_2.txt" tmp i)
      (Printf.sprintf "%s  FAST env+planar 非验收%s%s"
         (short_name t.t_example)
         (if placeholder then " 占位" else "") (dark_stamp mt me))) rows;
  let psnr2 s = match float_of_string_opt s with
    | Some f -> Printf.sprintf "%.2f" f | None -> s in
  let footer_lines = List.concat_map (fun
      (t, traced, fast, env, mt, mf, me, bt, bf, be,
       zone_pct, zone_f, zone_e, zone_d, outside_pct, psnr_f, psnr_e) ->
    [ Printf.sprintf
        "%s mean luma traced %.1f | fast-norefl %.1f%s | env+planar %.1f%s\
         \  PSNR vs traced: norefl %s dB, env+planar %s dB"
        (short_name t.t_example) mt mf (dark_stamp mt mf) me
        (dark_stamp mt me) (psnr2 psnr_f) (psnr2 psnr_e);
      Printf.sprintf
        "%s band bottom%.0f%% luma %.1f/%.1f/%.1f | zone>=2B %.1f%% \
         luma %.1f->%.1f |d| %.1fB outside %.1f%%"
        (short_name t.t_example) (band *. 100.) bt bf be zone_pct
        zone_f zone_e zone_d outside_pct;
      Printf.sprintf "%s src %s | %s | %s"
        (short_name t.t_example) (Filename.basename traced)
        (Filename.basename fast) (Filename.basename env) ]) rows in
  write_text (tmp ^ "/footer.txt")
    (String.concat "\n" (footer_lines @ notes @
       [ (if placeholder
          then "占位帧 PLACEHOLDER: env pass 未落/帧待更新, 重拼后才算最终; "
          else "")
         ^ "FAST 非验收 diagnostic only; bob traced 唯一验收真相" ]));
  (* 1680 wide: 48 header + n rows of three 560x315 panels. *)
  let n = List.length rows in
  let footer_h = 26 * (3 * n + List.length notes + 1) + 16 in
  let height = 48 + 315 * n + footer_h in
  let draw file size x y color box =
    Printf.sprintf
      "drawtext=fontfile=%s:textfile=%s:expansion=none:fontsize=%d:\
       fontcolor=%s:x=%d:y=%d%s" font file size color x y box in
  let scales = List.concat (List.mapi (fun i _ ->
    List.init 3 (fun c ->
      Printf.sprintf "[%d:v]scale=560:315[p%d_%d]" (3 * i + c) i c))
    rows) in
  let hstacks = List.mapi (fun i _ ->
    Printf.sprintf "[p%d_0][p%d_1][p%d_2]hstack=inputs=3[r%d]" i i i i)
    rows in
  let grid =
    if n = 1 then "[r0]null"
    else String.concat "" (List.init n (fun i -> Printf.sprintf "[r%d]" i))
         ^ Printf.sprintf "vstack=inputs=%d" n in
  let labels =
    draw (tmp ^ "/title.txt") 26 16 10
      (if placeholder then "orange" else "white") "" ::
    List.concat (List.mapi (fun i _ ->
      List.init 3 (fun c ->
        draw (Printf.sprintf "%s/label_%d_%d.txt" tmp i c)
          20 (560 * c + 10) (48 + 315 * i + 8)
          (if c = 0 then "white" else "yellow")
          ":box=1:boxcolor=black@0.55:boxborderw=6")) rows) @
    [ draw (tmp ^ "/footer.txt") 19 16 (48 + 315 * n + 8) "white" "" ] in
  let filter =
    String.concat ";" (scales @ hstacks) ^ ";" ^ grid ^
    Printf.sprintf ",pad=1680:%d:0:48:color=0x111111," height ^
    String.concat "," labels in
  let inputs = List.concat_map (fun (_, traced, fast, env, _, _, _, _,
      _, _, _, _, _, _, _, _, _) ->
    [ "-i"; traced; "-i"; fast; "-i"; env ]) rows in
  let argv = Array.of_list
      ([ "ffmpeg"; "-y"; "-v"; "error" ] @ inputs @
       [ "-filter_complex"; filter; "-frames:v"; "1"; out ]) in
  let _ = run_or_fail ~cwd:tmp ~log:(tmp ^ "/ffmpeg.log") argv
      "ffmpeg compose" in
  if not (file_exists out) then fail 1 "ffmpeg wrote no output: %s" out;
  Printf.printf "fast_compare: wrote %s (1680x%d)%s\n" out height
    (if placeholder then " [PLACEHOLDER frames]" else "");
  Printf.printf "  FAST panels diagnostic only, not acceptance; \
                 bob traced stays sole truth\n";
  if keep then Printf.printf "  kept intermediates: %s\n" tmp
  else begin
    Array.iter (fun f ->
      try Sys.remove (tmp ^ "/" ^ f) with _ -> ()) (Sys.readdir tmp);
    try Unix.rmdir tmp with _ -> ()
  end

type row = {
  example : string;
  spp : int;
  traced_png : string;
  fast_png : string;
  t_traced : float;
  t_fast : float;
  psnr_v : string;
  traced_reg : bool;
}

let () =
  let examples = ref [] and spp_override = ref None and out = ref ""
  and root = ref "." and keep = ref false
  and triples = ref [] and env_planar = ref false
  and placeholder = ref false and band = ref 0.34
  and notes = ref [] in
  let rec parse = function
    | [] -> ()
    | "--spp" :: v :: rest ->
      (match int_of_string_opt v with
       | Some n when n >= 1 && n <= 65536 -> spp_override := Some n
       | _ -> fail 2 "--spp must be 1..65536: %s" v);
      parse rest
    | "--out" :: v :: rest -> out := v; parse rest
    | "--root" :: v :: rest -> root := v; parse rest
    | "--keep" :: rest -> keep := true; parse rest
    | "--triple" :: ex :: tr :: fa :: en :: rest ->
      triples := !triples @
        [ { t_example = ex; t_traced = tr; t_fast = fa; t_env = en } ];
      parse rest
    | "--env-planar" :: rest -> env_planar := true; parse rest
    | "--note" :: v :: rest -> notes := !notes @ [ v ]; parse rest
    | "--placeholder" :: rest -> placeholder := true; parse rest
    | "--refl-band" :: v :: rest ->
      (match float_of_string_opt v with
       | Some f when f > 0. && f < 1. -> band := f
       | _ -> fail 2 "--refl-band must be a fraction in (0,1): %s" v);
      parse rest
    | ("-h" | "--help") :: _ -> print_endline usage; exit 0
    | [ "--spp" ] | [ "--out" ] | [ "--root" ] | [ "--refl-band" ]
    | [ "--note" ]
    | "--triple" :: _ ->
      fail 2 "flag needs a value\n%s" usage
    | arg :: rest ->
      if String.length arg > 0 && arg.[0] = '-' then
        fail 2 "unknown flag: %s\n%s" arg usage;
      examples := !examples @ [ arg ]; parse rest
  in
  parse (List.tl (Array.to_list Sys.argv));
  if !triples <> [] || !env_planar then begin
    if !examples <> [] || !spp_override <> None then
      fail 2 "--triple/--env-planar compose existing frames; \
              positional examples and --spp belong to render mode\n%s"
        usage;
    let root_abs =
      if Filename.is_relative !root
      then Filename.concat (Sys.getcwd ()) !root else !root in
    let triples =
      if !triples <> [] then !triples
      else List.map (discover root_abs)
             [ "playcanvas_welcome"; "playcanvas_car" ] in
    List.iter (fun t ->
      let valid_name =
        String.length t.t_example > 0 &&
        String.for_all (fun c ->
          (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || c = '_')
          t.t_example in
      if not valid_name then fail 2 "bad example name: %s" t.t_example)
      triples;
    let out =
      let o = if !out = "" then "playcanvas_env_compare.png" else !out in
      if Filename.is_relative o
      then Filename.concat (Sys.getcwd ()) o else o in
    run_triples ~triples ~placeholder:!placeholder ~band:!band
      ~notes:!notes ~out ~keep:!keep;
    exit 0
  end;
  if !placeholder || !notes <> [] then
    fail 2 "--placeholder/--note only stamp --triple/--env-planar \
            sheets\n%s" usage;
  let examples = match !examples with [] -> [ "pbr" ] | xs -> xs in
  List.iter (fun example ->
    let valid_name =
      String.length example > 0 &&
      String.for_all (fun c ->
        (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || c = '_')
        example in
    if not valid_name then fail 2 "bad example name: %s" example) examples;
  (* Resolve root to absolute so child cwd changes stay safe. *)
  let root =
    if Filename.is_relative !root
    then Filename.concat (Sys.getcwd ()) !root else !root in
  let bob = root ^ "/build/bob" in
  if not (is_exec bob) then
    fail 1 "bob not executable: %s (build first, see tools/humanoc.ml)" bob;
  List.iter (fun example ->
    let dir = root ^ "/build/examples_rattle/" ^ example in
    if not (file_exists (dir ^ "/mount.pipe")) then
      fail 1 "no extract %s/mount.pipe (extract first: \
              ocaml examples_rattle/build_example.ml %s)" dir example)
    examples;
  let out =
    let o = if !out = "" then List.hd examples ^ "_fast_compare.png"
            else !out in
    if Filename.is_relative o then Filename.concat (Sys.getcwd ()) o else o in
  mkdir_p (Filename.dirname out);
  let font = find_font () in
  let tmp =
    (* Filename.temp_dir is post-4.14; pid+retry mkdir instead. *)
    let base = try Sys.getenv "TMPDIR" with Not_found -> "/tmp" in
    let rec attempt n =
      let p = Printf.sprintf "%s/fast_compare_%d_%d"
          base (Unix.getpid ()) n in
      try Unix.mkdir p 0o700; p
      with Unix.Unix_error (Unix.EEXIST, _, _) ->
        if n >= 100 then fail 1 "cannot create temp dir under %s" base
        else attempt (n + 1)
    in attempt 0 in
  (* Render rows serially (low concurrency): traced then fast
     per example, same mount.pipe, only the mode flag differs. *)
  let rows = List.map (fun example ->
    let (reg_spp, traced_reg) = registered_spp root example in
    let spp = match !spp_override, reg_spp with
      | Some n, _ -> n
      | None, Some n -> n
      | None, None -> 16 in
    let dir = root ^ "/build/examples_rattle/" ^ example in
    let traced_png = tmp ^ "/" ^ example ^ "_traced.png"
    and fast_png = tmp ^ "/" ^ example ^ "_fast.png" in
    Printf.printf "fast_compare: %s same mount.pipe 854x480 frame0\n%!"
      example;
    let t_traced = run_or_fail ~cwd:dir
        ~log:(tmp ^ "/" ^ example ^ "_traced.log")
        [| bob; "eval"; "--spp"; string_of_int spp; "--size"; "854x480";
           "--frames"; "1"; "--render"; traced_png; "mount.pipe" |]
        (example ^ " bob traced") in
    Printf.printf "  traced spp=%d %.1fs  %s\n%!" spp t_traced
      (bob_render_line (tmp ^ "/" ^ example ^ "_traced.log"));
    let t_fast = run_or_fail ~cwd:dir
        ~log:(tmp ^ "/" ^ example ^ "_fast.log")
        [| bob; "eval"; "--fast"; "--size"; "854x480";
           "--frames"; "1"; "--render"; fast_png; "mount.pipe" |]
        (example ^ " bob --fast") in
    Printf.printf "  fast drawn    %.1fs  %s\n%!" t_fast
      (bob_render_line (tmp ^ "/" ^ example ^ "_fast.log"));
    List.iter (fun p ->
      if not (file_exists p) then fail 1 "bob wrote no frame: %s" p)
      [ traced_png; fast_png ];
    let psnr_v = psnr ~tmp traced_png fast_png in
    { example; spp; traced_png; fast_png; t_traced; t_fast;
      psnr_v; traced_reg }) examples in
  (* Labels via textfile: no drawtext escaping of CJK/punct. *)
  write_text (tmp ^ "/title.txt")
    (Printf.sprintf "%s  同机位对比 same mount.pipe 854x480 frame0"
       (String.concat " + " examples));
  List.iteri (fun i r ->
    write_text (Printf.sprintf "%s/label_traced_%d.txt" tmp i)
      (Printf.sprintf "%s  BOB TRACED spp%d 验收真相" r.example r.spp);
    write_text (Printf.sprintf "%s/label_fast_%d.txt" tmp i)
      (Printf.sprintf "%s  FAST 非验收 NOT ACCEPTANCE" r.example))
    rows;
  let footer_lines = List.map (fun r ->
    let speedup = if r.t_fast > 0. then r.t_traced /. r.t_fast else 0. in
    Printf.sprintf
      "%s traced %.1fs vs fast %.1fs (x%.1f)  PSNR(fast,traced)=%s dB%s"
      r.example r.t_traced r.t_fast speedup r.psnr_v
      (if r.traced_reg then "  注册traced例 fast缺反射" else "")) rows in
  write_text (tmp ^ "/footer.txt")
    (String.concat "\n" (footer_lines @
       [ "FAST 非验收 diagnostic only; bob traced 唯一验收真相" ]));
  (* 1280 wide: 48 header + n rows of two 640x360 panels +
     footer (28/line + 16). Single row stays 1280x480-ish. *)
  let n = List.length rows in
  let footer_h = 28 * (n + 1) + 16 in
  let height = 48 + 360 * n + footer_h in
  let draw file size x y color box =
    Printf.sprintf
      "drawtext=fontfile=%s:textfile=%s:expansion=none:fontsize=%d:\
       fontcolor=%s:x=%d:y=%d%s" font file size color x y box in
  let scales = List.concat (List.mapi (fun i _ ->
    [ Printf.sprintf "[%d:v]scale=640:360[t%d]" (2 * i) i;
      Printf.sprintf "[%d:v]scale=640:360[f%d]" (2 * i + 1) i ]) rows) in
  let hstacks = List.mapi (fun i _ ->
    Printf.sprintf "[t%d][f%d]hstack=inputs=2[r%d]" i i i) rows in
  let grid =
    if n = 1 then "[r0]null"
    else
      String.concat "" (List.init n (fun i -> Printf.sprintf "[r%d]" i))
      ^ Printf.sprintf "vstack=inputs=%d" n in
  let labels =
    draw (tmp ^ "/title.txt") 26 16 10 "white" "" ::
    List.concat (List.mapi (fun i _ ->
      [ draw (Printf.sprintf "%s/label_traced_%d.txt" tmp i)
          22 12 (48 + 360 * i + 8) "white"
          ":box=1:boxcolor=black@0.55:boxborderw=6";
        draw (Printf.sprintf "%s/label_fast_%d.txt" tmp i)
          22 652 (48 + 360 * i + 8) "yellow"
          ":box=1:boxcolor=black@0.55:boxborderw=6" ]) rows) @
    [ draw (tmp ^ "/footer.txt") 20 16 (48 + 360 * n + 8) "white" "" ] in
  let filter =
    String.concat ";" (scales @ hstacks) ^ ";" ^ grid ^
    Printf.sprintf ",pad=1280:%d:0:48:color=0x111111," height ^
    String.concat "," labels in
  let inputs = List.concat (List.map (fun r ->
    [ "-i"; r.traced_png; "-i"; r.fast_png ]) rows) in
  let argv = Array.of_list
      ([ "ffmpeg"; "-y"; "-v"; "error" ] @ inputs @
       [ "-filter_complex"; filter; "-frames:v"; "1"; out ]) in
  let _ = run_or_fail ~cwd:tmp ~log:(tmp ^ "/ffmpeg.log") argv
      "ffmpeg compose" in
  if not (file_exists out) then fail 1 "ffmpeg wrote no output: %s" out;
  Printf.printf "fast_compare: wrote %s (1280x%d, %s)\n" out height
    (String.concat "; " (List.map (fun r ->
       Printf.sprintf "%s PSNR=%s dB" r.example r.psnr_v) rows));
  Printf.printf "  FAST panels diagnostic only, not acceptance; \
                 bob traced stays sole truth\n";
  if !keep then Printf.printf "  kept intermediates: %s\n" tmp
  else begin
    Array.iter (fun f ->
      try Sys.remove (tmp ^ "/" ^ f) with _ -> ()) (Sys.readdir tmp);
    try Unix.rmdir tmp with _ -> ()
  end
