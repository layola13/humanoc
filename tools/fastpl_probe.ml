(* fastpl_probe.ml -- line5/8 negative probe for --fastpl.
   Specification probe: written before/without assuming the
   driver slice has landed. It spawns tools/humanoc.ml only
   with argument combinations that must be rejected (exit 2)
   before any rendering, plus missing-project guards that can
   never render. No bob eval, no preview/ledger/verify input:
   --fastpl frames (when the driver lands) are preview-only,
   bob traced stays the sole acceptance truth (AGENTS.md).
   A conflict case passes only if exit=2, the message names
   --fastpl and the conflicting flag, and it is NOT the
   "unknown flag" rejection -- otherwise a driver that has not
   landed --fastpl at all would vacuously pass every conflict.
   Likewise --fastpl alone (missing project) must not be an
   unknown-flag/usage rejection, and --fast alone must stay
   accepted by the parser (not polluted by --fastpl): usage
   names both as separate tokens.
   Run: ocaml tools/fastpl_probe.ml [path/to/humanoc.ml]
   Exit 0 = all ok, 1 = failures (e.g. driver not landed yet). *)
#load "unix.cma";;

let failures = ref 0
let total = ref 0

let contains hay needle =
  let n = String.length needle and m = String.length hay in
  let rec scan i =
    i + n <= m && (String.sub hay i n = needle || scan (i + 1))
  in
  n = 0 || scan 0

(* Token match: [--fast] must not be satisfied by --fastpl. *)
let contains_token hay tok =
  let n = String.length tok and m = String.length hay in
  let word c =
    (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
    || (c >= '0' && c <= '9') || c = '-' || c = '_'
  in
  let rec scan i =
    i + n <= m
    && ((String.sub hay i n = tok
         && (i + n = m || not (word hay.[i + n])))
        || scan (i + 1))
  in
  scan 0

let read_file p =
  let ic = open_in_bin p in
  let buf = Buffer.create 4096 in
  (try while true do Buffer.add_channel buf ic 4096 done
   with End_of_file -> ());
  close_in ic;
  Buffer.contents buf

let remove_if_exists p =
  try if Sys.file_exists p then Sys.remove p with _ -> ()

let rec rm_rf p =
  try
    if Sys.is_directory p then begin
      Array.iter (fun n -> rm_rf (Filename.concat p n)) (Sys.readdir p);
      Unix.rmdir p
    end else remove_if_exists p
  with _ -> ()

(* Spawn argv (no shell), stdin=/dev/null, capture out+err.
   Hard timeout with process-group kill: a driver bug that
   ignores --fastpl on e.g. mcp/gpu must fail, not hang. *)
let run_timeout secs argv =
  let tmp_out = Filename.temp_file "fastpl_probe" ".out" in
  let tmp_err = Filename.temp_file "fastpl_probe" ".err" in
  let fd_in = Unix.openfile "/dev/null" [ Unix.O_RDONLY ] 0 in
  let fd_out = Unix.openfile tmp_out [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600 in
  let fd_err = Unix.openfile tmp_err [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600 in
  flush stdout; flush stderr;
  let pid = Unix.fork () in
  if pid = 0 then begin
    (try
       ignore (Unix.setsid ());
       Unix.dup2 fd_in Unix.stdin;
       Unix.dup2 fd_out Unix.stdout;
       Unix.dup2 fd_err Unix.stderr;
       let args = Array.of_list argv in
       Unix.execvp (List.hd argv) args
     with _ -> ());
    Unix._exit 127
  end;
  Unix.close fd_in; Unix.close fd_out; Unix.close fd_err;
  let deadline = Unix.gettimeofday () +. secs in
  let rec wait () =
    match Unix.waitpid [ Unix.WNOHANG ] pid with
    | 0, _ ->
        if Unix.gettimeofday () >= deadline then begin
          (try Unix.kill (-pid) Sys.sigkill with _ -> ());
          (try ignore (Unix.waitpid [] pid) with _ -> ());
          None
        end else begin
          ignore (Unix.select [] [] [] 0.05);
          wait ()
        end
    | _, Unix.WEXITED n -> Some n
    | _, Unix.WSIGNALED s -> Some (128 + s)
    | _, Unix.WSTOPPED s -> Some (128 + s)
  in
  let code = wait () in
  let out = try read_file tmp_out with _ -> "" in
  let err = try read_file tmp_err with _ -> "" in
  remove_if_exists tmp_out;
  remove_if_exists tmp_err;
  (code, out, err)

let driver_path () =
  if Array.length Sys.argv > 1 then Sys.argv.(1)
  else begin
    let dir = Filename.dirname Sys.argv.(0) in
    let dir =
      if Filename.is_relative dir then Filename.concat (Sys.getcwd ()) dir
      else dir
    in
    Filename.concat dir "humanoc.ml"
  end

let snippet s =
  let s = String.trim s in
  let s =
    match String.index_opt s '\n' with
    | Some i -> String.sub s 0 i
    | None -> s
  in
  if String.length s > 200 then String.sub s 0 200 ^ "..." else s

let () =
  let driver = driver_path () in
  if not (Sys.file_exists driver) then begin
    Printf.eprintf "fastpl_probe: driver not found: %s\n" driver;
    exit 1
  end;
  (* Missing project + scratch out under /tmp: even a driver
     that wrongly accepts a combination cannot render here. *)
  let scratch =
    Printf.sprintf "/tmp/fastpl_probe_%d" (Unix.getpid ())
  in
  rm_rf scratch;
  let missing = Filename.concat scratch "missing.humanoc" in
  let out_dir = Filename.concat scratch "out" in
  let scene_json = Filename.concat scratch "scene.json" in
  let gpu_ppm = Filename.concat scratch "gpu.ppm" in
  let check name argv pred =
    incr total;
    let code, out, err = run_timeout 20. ("ocaml" :: driver :: argv) in
    let text = out ^ err in
    if pred code text then
      Printf.printf "ok   %-46s exit=%s\n" name
        (match code with Some n -> string_of_int n | None -> "timeout")
    else begin
      incr failures;
      Printf.printf "FAIL %-46s exit=%s argv=[%s] %s\n" name
        (match code with Some n -> string_of_int n | None -> "timeout")
        (String.concat " " argv) (snippet text)
    end;
    flush stdout
  in
  (* Conflict: exit 2, names --fastpl + the other flag (when
     given), and is a real conflict rejection, not the
     unknown-flag rejection of a driver without --fastpl. *)
  let conflict other code text =
    code = Some 2
    && contains_token text "--fastpl"
    && not (contains text "unknown flag")
    && (match other with
        | None -> true
        | Some f -> contains_token text f)
  in
  let render extra =
    [ "render"; "--project"; missing; "--out"; out_dir ] @ extra
  in
  (* --- --fastpl conflict combinations (render surface) --- *)
  check "render --fastpl --fast" (render [ "--fastpl"; "--fast" ])
    (conflict (Some "--fast"));
  check "render --fast --fastpl (reversed)"
    (render [ "--fast"; "--fastpl" ]) (conflict (Some "--fast"));
  check "render --fastpl --preview" (render [ "--fastpl"; "--preview" ])
    (conflict (Some "--preview"));
  check "render --fastpl --spp 2" (render [ "--fastpl"; "--spp"; "2" ])
    (conflict (Some "--spp"));
  check "render --spp 2 --fastpl (reversed)"
    (render [ "--spp"; "2"; "--fastpl" ]) (conflict (Some "--spp"));
  check "render --fastpl --webgpu" (render [ "--fastpl"; "--webgpu" ])
    (fun code text ->
       conflict None code text
       && (contains_token text "--webgpu" || contains_token text "--gpu"));
  check "render --fastpl --gpu (alias)" (render [ "--fastpl"; "--gpu" ])
    (fun code text ->
       conflict None code text
       && (contains_token text "--webgpu" || contains_token text "--gpu"));
  check "render --fastpl --gpu-scene-out"
    (render [ "--fastpl"; "--gpu-scene-out"; scene_json ])
    (conflict (Some "--gpu-scene-out"));
  check "render --fastpl --fastpl (duplicate)"
    (render [ "--fastpl"; "--fastpl" ])
    (fun code text ->
       conflict None code text && contains text "duplicate");
  check "render --fastpl=1 (no value form)"
    (render [ "--fastpl=1" ])
    (fun code _ -> code = Some 2);
  (* Example surface: conflict there too, or --fastpl is
     render-only and rejected as not applying; either way
     exit 2 naming --fastpl, never unknown-flag, and the
     missing example name guarantees no compile/render. *)
  check "example --fastpl --fast"
    [ "example"; "fastpl_probe_missing"; "--fastpl"; "--fast" ]
    (conflict None);
  check "example --fastpl --spp 2"
    [ "example"; "fastpl_probe_missing"; "--fastpl"; "--spp"; "2" ]
    (conflict None);
  check "example --fastpl --gpu-scene-out"
    [ "example"; "fastpl_probe_missing"; "--fastpl";
      "--gpu-scene-out"; scene_json ]
    (conflict None);
  check "example --fastpl --no-fast"
    [ "example"; "fastpl_probe_missing"; "--fastpl"; "--no-fast" ]
    (conflict (Some "--no-fast"));
  check "render --fastpl --frames 2 (single frame only)"
    (render [ "--fastpl"; "--frames"; "2" ]) (conflict None);
  check "render --fastpl --fps 30 (single frame only)"
    (render [ "--fastpl"; "--fps"; "30" ]) (conflict None);
  (* --- unknown / non-applicable command surface --- *)
  check "unknown command --fastpl" [ "fastpl_probe_bogus"; "--fastpl" ]
    (fun code text -> code = Some 2 && contains text "unknown command");
  check "--fastpl as command" [ "--fastpl" ]
    (fun code text -> code = Some 2 && contains text "unknown command");
  check "render --fastpl --bogus-flag"
    (render [ "--fastpl"; "--bogus-flag" ])
    (fun code text ->
       code = Some 2 && contains text "--bogus-flag");
  List.iter
    (fun (name, argv) ->
       check ("--fastpl does not apply: " ^ name) argv (conflict None))
    [ ("doctor", [ "doctor"; "--fastpl" ]);
      ("spec", [ "spec"; "--fastpl" ]);
      ("build", [ "build"; "--project"; missing; "--out"; out_dir;
                  "--fastpl" ]);
      ("selftest", [ "selftest"; "--fastpl" ]);
      ("mcp", [ "mcp"; "--fastpl" ]);
      ("playcanvas", [ "playcanvas"; "--project"; missing;
                       "--out"; out_dir; "--fastpl" ]);
      ("gpu", [ "gpu"; "--fastpl"; "--out"; gpu_ppm ]) ];
  (* --- --fastpl recognised, --fast not polluted --- *)
  check "usage names --fast and --fastpl" []
    (fun code text ->
       code = Some 2
       && contains_token text "--fast"
       && contains_token text "--fastpl");
  check "render --fastpl alone (missing project, no render)"
    (render [ "--fastpl" ])
    (fun code text ->
       code <> Some 2 && code <> None
       && not (contains text "unknown flag"));
  check "render --fast alone (missing project, no render)"
    (render [ "--fast" ])
    (fun code text ->
       code <> Some 2 && code <> None
       && not (contains text "unknown flag")
       && not (contains text "--fastpl"));
  check "render --fast --fast (duplicate, no fastpl)"
    (render [ "--fast"; "--fast" ])
    (fun code text ->
       code = Some 2 && contains text "duplicate"
       && contains_token text "--fast"
       && not (contains text "--fastpl"));
  check "render --fast --preview still exclusive"
    (render [ "--fast"; "--preview" ])
    (fun code text ->
       code = Some 2 && contains_token text "--fast"
       && contains_token text "--preview"
       && not (contains text "--fastpl"));
  (* Nothing above may have produced a render/package file. *)
  incr total;
  let produced =
    let rec walk p =
      if not (Sys.file_exists p) then []
      else if Sys.is_directory p then
        List.concat_map
          (fun n -> walk (Filename.concat p n))
          (Array.to_list (Sys.readdir p))
      else [ p ]
    in
    List.filter
      (fun p ->
         List.exists (Filename.check_suffix p)
           [ ".png"; ".gif"; ".y4m"; ".json"; ".ppm"; ".glb" ])
      (walk scratch)
  in
  if produced = [] then
    Printf.printf "ok   %-46s\n" "no render/package file produced"
  else begin
    incr failures;
    Printf.printf "FAIL %-46s %s\n" "no render/package file produced"
      (String.concat " " produced)
  end;
  rm_rf scratch;
  Printf.printf "fastpl_probe: %d/%d ok, %d failures\n"
    (!total - !failures) !total !failures;
  if !failures > 0 then exit 1
