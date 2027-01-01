(* pc_fast_census: batch census of the generic pc-fast entry
   (tools/humanoc.ml example <name> --fastpl, the extra GPU fast
   pipeline; NOT bob --fast, NOT acceptance evidence) over every
   examples/<name>/main.rt (PlayCanvas demos + Bevy examples).

   User directive 2027-01-01: batch rendering goes to GitHub
   Action (.github/workflows/pc-fast-census.yml); locally only a
   few characteristic samples are rendered to validate features
   (--only), then the full census runs sharded on Actions.

   Per example: run the fastpl chain with a timeout, capture the
   log, and register one TSV row: pass only when exit 0 AND the
   PPM exists, parses as P6 at the requested size, and is not
   flat (luminance std >= 1.0); exit 3 is blocked (no ICD/device,
   loud, no bob fallback); anything else is fail with the last
   meaningful log line as the named reason. Pixel stats (mean /
   std / distinct colour buckets) quantify the frame; they are
   not a similarity score. Frames land under <out>/frames/<name>/
   and never in preview/ (humanoc.ml rejects that itself).
   Census completion exits 0 even with blocked/fail rows: the
   TSV is the deliverable, counts are printed, nothing is
   inflated. Usage errors exit 2. OCaml glue only, no Python/JS. *)
#load "unix.cma";;

let usage =
  "usage: ocaml tools/pc_fast_census.ml --out DIR \
   [--shard I --shards N] [--only a,b,c] [--size WxH] \
   [--timeout SEC] [--hb-cli PATH]"

let fail2 msg = prerr_endline ("pc_fast_census: " ^ msg); exit 2

let starts_with s p =
  String.length s >= String.length p
  && String.sub s 0 (String.length p) = p

let rec mkdir_p p =
  if p <> "" && p <> "." && not (Sys.file_exists p) then begin
    mkdir_p (Filename.dirname p);
    try Unix.mkdir p 0o755
    with Unix.Unix_error (Unix.EEXIST, _, _) -> ()
  end

let read_file p =
  let ic = open_in_bin p in
  let buf = Buffer.create 4096 in
  (try while true do Buffer.add_channel buf ic 65536 done
   with End_of_file -> ());
  close_in ic; Buffer.contents buf

let write_file p text =
  let oc = open_out_bin p in
  output_string oc text; close_out oc

(* Run argv with stdout+stderr to [log]; kill after [timeout]s.
   Returns (exit_code, seconds, timed_out). *)
let run_timed argv log timeout =
  let fd = Unix.openfile log
      [Unix.O_WRONLY; Unix.O_CREAT; Unix.O_TRUNC] 0o644 in
  let t0 = Unix.gettimeofday () in
  let pid = Unix.create_process (List.hd argv)
      (Array.of_list argv) Unix.stdin fd fd in
  Unix.close fd;
  let deadline = t0 +. float_of_int timeout in
  let rec wait () =
    match Unix.waitpid [Unix.WNOHANG] pid with
    | (0, _) ->
        if Unix.gettimeofday () > deadline then begin
          (try Unix.kill pid Sys.sigkill with _ -> ());
          let (_, st) = Unix.waitpid [] pid in
          (st, true)
        end else begin Unix.sleepf 0.2; wait () end
    | (_, st) -> (st, false)
  in
  let (st, timed_out) = wait () in
  let secs = Unix.gettimeofday () -. t0 in
  let code = match st with
    | Unix.WEXITED c -> c
    | Unix.WSIGNALED s -> 128 + s
    | Unix.WSTOPPED s -> 128 + s in
  (code, secs, timed_out)

(* Last non-empty log line that looks like a reason, sanitised
   for TSV (no tabs/newlines, capped). *)
let reason_of_log log =
  if not (Sys.file_exists log) then "no log"
  else
    let lines = String.split_on_char '\n' (read_file log) in
    let lines = List.filter (fun l -> String.trim l <> "") lines in
    let pick =
      let rec go = function
        | [] -> "empty log"
        | l :: rest ->
            let low = String.lowercase_ascii l in
            let hit = List.exists (fun k ->
              let rec find i =
                i + String.length k <= String.length low
                && (String.sub low i (String.length k) = k
                    || find (i + 1)) in
              find 0)
              ["blocked"; "error"; "failed"; "fail"; "panic";
               "not found"; "no such"; "refus"] in
            if hit then l else go rest
      in go (List.rev lines) in
    let s = String.map (fun c ->
      if c = '\t' || c = '\r' then ' ' else c) (String.trim pick) in
    if String.length s > 240 then String.sub s 0 240 else s

(* Parse P6 PPM, return (w,h,mean_r,mean_g,mean_b,lum_std,
   distinct_buckets) or raise Failure with a named reason. *)
let ppm_stats path =
  let data = read_file path in
  let n = String.length data in
  let pos = ref 0 in
  let token () =
    while !pos < n && (data.[!pos] = ' ' || data.[!pos] = '\n'
                       || data.[!pos] = '\r' || data.[!pos] = '\t'
                       || data.[!pos] = '#') do
      if data.[!pos] = '#' then
        while !pos < n && data.[!pos] <> '\n' do incr pos done
      else incr pos
    done;
    let start = !pos in
    while !pos < n && not (List.mem data.[!pos]
                             [' '; '\n'; '\r'; '\t']) do incr pos done;
    String.sub data start (!pos - start) in
  if token () <> "P6" then failwith "ppm: not P6";
  let w = int_of_string (token ()) in
  let h = int_of_string (token ()) in
  let maxv = int_of_string (token ()) in
  if maxv <> 255 then failwith "ppm: maxval != 255";
  incr pos; (* single whitespace after maxval *)
  let need = w * h * 3 in
  if n - !pos < need then
    failwith (Printf.sprintf "ppm: truncated %d < %d bytes"
                (n - !pos) need);
  let sr = ref 0.0 and sg = ref 0.0 and sb = ref 0.0 in
  let sl = ref 0.0 and sl2 = ref 0.0 in
  let buckets = Hashtbl.create 1024 in
  for i = 0 to w * h - 1 do
    let o = !pos + i * 3 in
    let r = Char.code data.[o] and g = Char.code data.[o + 1]
    and b = Char.code data.[o + 2] in
    sr := !sr +. float_of_int r;
    sg := !sg +. float_of_int g;
    sb := !sb +. float_of_int b;
    let lum = 0.2126 *. float_of_int r +. 0.7152 *. float_of_int g
              +. 0.0722 *. float_of_int b in
    sl := !sl +. lum; sl2 := !sl2 +. lum *. lum;
    Hashtbl.replace buckets
      ((r lsr 4) lsl 8 lor (g lsr 4) lsl 4 lor (b lsr 4)) ()
  done;
  let px = float_of_int (w * h) in
  let mean_l = !sl /. px in
  let var = max 0.0 (!sl2 /. px -. mean_l *. mean_l) in
  (w, h, !sr /. px, !sg /. px, !sb /. px, sqrt var,
   Hashtbl.length buckets)

let () =
  let out = ref "" and shard = ref 0 and shards = ref 1 in
  let only = ref [] and size = ref (854, 480) in
  let timeout = ref 900 and hb_cli = ref "" in
  let args = Array.to_list Sys.argv |> List.tl in
  let rec parse = function
    | [] -> ()
    | "--out" :: v :: r -> out := v; parse r
    | "--shard" :: v :: r -> shard := int_of_string v; parse r
    | "--shards" :: v :: r -> shards := int_of_string v; parse r
    | "--only" :: v :: r ->
        only := String.split_on_char ',' v
                |> List.map String.trim
                |> List.filter (fun s -> s <> ""); parse r
    | "--size" :: v :: r ->
        (match String.split_on_char 'x' v with
         | [w; h] -> size := (int_of_string w, int_of_string h)
         | _ -> fail2 ("--size must be WxH: " ^ v)); parse r
    | "--timeout" :: v :: r -> timeout := int_of_string v; parse r
    | "--hb-cli" :: v :: r -> hb_cli := v; parse r
    | a :: _ -> fail2 ("unknown argument " ^ a ^ "\n" ^ usage)
  in
  (try parse args with Failure _ -> fail2 usage);
  if !out = "" then fail2 ("--out required\n" ^ usage);
  if !shards < 1 || !shard < 0 || !shard >= !shards then
    fail2 "need 0 <= shard < shards";
  let root = Sys.getcwd () in
  if not (Sys.file_exists (Filename.concat root "tools/humanoc.ml"))
  then fail2 "run from repo root (tools/humanoc.ml not found)";
  let examples_dir = Filename.concat root "examples" in
  let all =
    Sys.readdir examples_dir |> Array.to_list
    |> List.filter (fun name ->
         Sys.file_exists (Filename.concat examples_dir
                            (name ^ "/main.rt")))
    |> List.sort String.compare in
  let selected =
    if !only <> [] then begin
      List.iter (fun name ->
        if not (List.mem name all) then
          fail2 ("--only example has no main.rt: " ^ name)) !only;
      !only
    end else
      List.filteri (fun i _ -> i mod !shards = !shard) all in
  mkdir_p !out;
  mkdir_p (Filename.concat !out "logs");
  let (w, h) = !size in
  Printf.printf
    "pc_fast_census: %d/%d examples (shard %d/%d), %dx%d, \
     timeout %ds; fastpl frames are NOT acceptance evidence\n%!"
    (List.length selected) (List.length all) !shard !shards
    w h !timeout;
  let rows = ref [] in
  let counts = Hashtbl.create 8 in
  let bump k =
    Hashtbl.replace counts k
      (1 + (try Hashtbl.find counts k with Not_found -> 0)) in
  List.iter (fun name ->
    let kind =
      if starts_with name "playcanvas_" then "pc" else "bevy" in
    let frame_dir = Filename.concat !out ("frames/" ^ name) in
    mkdir_p frame_dir;
    let log = Filename.concat !out ("logs/" ^ name ^ ".log") in
    let argv = ["ocaml"; "tools/humanoc.ml"; "example"; name;
                "--fastpl"; "--out"; frame_dir;
                "--size"; Printf.sprintf "%dx%d" w h]
               @ (if !hb_cli <> "" then ["--hb-cli"; !hb_cli]
                  else []) in
    Printf.printf "=== %s (%s) ===\n%!" name kind;
    let (code, secs, timed_out) = run_timed argv log !timeout in
    let ppm = Filename.concat frame_dir (name ^ "_fastpl.ppm") in
    let (status, bytes, stats, reason) =
      if timed_out then
        ("fail", 0, "", Printf.sprintf "timeout %ds" !timeout)
      else if code = 3 then
        ("blocked", 0, "", reason_of_log log)
      else if code <> 0 then
        ("fail", 0, "", reason_of_log log)
      else if not (Sys.file_exists ppm) then
        ("fail", 0, "", "exit 0 but no PPM written")
      else
        let bytes = (Unix.stat ppm).Unix.st_size in
        (try
           let (pw, ph, mr, mg, mb, std, buckets) =
             ppm_stats ppm in
           let stats = Printf.sprintf
               "mean_rgb=%.1f,%.1f,%.1f lum_std=%.1f buckets=%d"
               mr mg mb std buckets in
           if pw <> w || ph <> h then
             ("fail", bytes, stats,
              Printf.sprintf "ppm size %dx%d != %dx%d" pw ph w h)
           else if std < 1.0 then
             ("fail", bytes, stats, "flat frame (lum_std < 1)")
           else ("pass", bytes, stats, "")
         with Failure msg -> ("fail", bytes, "", msg))
    in
    bump status;
    Printf.printf "%s: %s exit=%d %.1fs %s %s\n%!"
      name status code secs stats reason;
    rows := Printf.sprintf "%s\t%s\t%s\t%d\t%.1f\t%d\t%s\t%s"
        name kind status code secs bytes stats reason :: !rows)
    selected;
  let tsv = Filename.concat !out
      (Printf.sprintf "census-shard-%d.tsv" !shard) in
  write_file tsv
    ("name\tkind\tstatus\texit\tseconds\tppm_bytes\tstats\treason\n"
     ^ String.concat "\n" (List.rev !rows) ^ "\n");
  let get k = try Hashtbl.find counts k with Not_found -> 0 in
  let summary = Printf.sprintf
      "pc_fast_census shard %d/%d: total=%d pass=%d blocked=%d \
       fail=%d (of %d examples with main.rt)\n"
      !shard !shards (List.length selected) (get "pass")
      (get "blocked") (get "fail") (List.length all) in
  write_file (Filename.concat !out
                (Printf.sprintf "summary-shard-%d.txt" !shard))
    summary;
  print_string summary;
  Printf.printf "tsv: %s\n%!" tsv
