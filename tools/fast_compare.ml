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
   --spp overrides every row. out=<first>_fast_compare.png *)
#load "unix.cma";;

let usage =
  "usage: ocaml tools/fast_compare.ml [example ...] [--spp N] \
   [--out PATH] [--root DIR] [--keep]\n\
   \  same mount.pipe per example, 854x480 frame 0: bob traced \
   (--spp N) vs bob --fast, one row per example\n\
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
  and root = ref "." and keep = ref false in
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
    | ("-h" | "--help") :: _ -> print_endline usage; exit 0
    | [ "--spp" ] | [ "--out" ] | [ "--root" ] ->
      fail 2 "flag needs a value\n%s" usage
    | arg :: rest ->
      if String.length arg > 0 && arg.[0] = '-' then
        fail 2 "unknown flag: %s\n%s" arg usage;
      examples := !examples @ [ arg ]; parse rest
  in
  parse (List.tl (Array.to_list Sys.argv));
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
      "drawtext=fontfile=%s:textfile=%s:fontsize=%d:fontcolor=%s:\
       x=%d:y=%d%s" font file size color x y box in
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
