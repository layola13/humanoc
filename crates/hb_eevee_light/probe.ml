(* hb_eevee_light execution probe driver (OCaml 4.14.1).
   Compiles the Rattle crate standalone with --unproved
   against the precompiled std (.rti roots via
   tools/rattle_std.ml, user rule 2026-12-31), runs
   selftest + execution stats, asserts numbers against
   independently computed expectations, and verifies the
   CPU shadow-map PPM in build/ byte by byte (header, size,
   colour-class pixel counts). Usage from repo root:
     ocaml -I tools crates/hb_eevee_light/probe.ml
   Env: RATTLE, RATTLE_SRC as in tools/build.ml.
   bob traced stays sole acceptance; the PPM is an
   execution artifact, never preview/ledger material. *)
#use "rattle_std.ml";;

let getenv_or k d = try Sys.getenv k with Not_found -> d
let home = getenv_or "HOME" ""
let rattle = getenv_or "RATTLE" (home ^ "/workspace/rattle/rattle")
let src = getenv_or "RATTLE_SRC" (home ^ "/workspace/rattle-src/rattle")
let lib = src ^ "/library"
let crate = "crates/hb_eevee_light"
let ppm_path = "build/eevee_light_shadow.ppm"

let failures = ref 0
let check name ok detail =
  Printf.printf "%s %s %s\n%!" (if ok then "ok  " else "FAIL") name detail;
  if not ok then incr failures

let read_file path =
  let ic = open_in_bin path in
  let n = in_channel_length ic in
  let s = really_input_string ic n in
  close_in ic; s

let count_lines path =
  let s = read_file path in
  let n = ref 0 in
  String.iter (fun c -> if c = '\n' then incr n) s;
  !n

let () =
  ignore (Sys.command "mkdir -p build");
  let out_bin = Filename.temp_file "hb_eevee_light_probe" "" in
  let out_txt = Filename.temp_file "hb_eevee_light_probe" ".txt" in
  let stdlib_specs = Rattle_std.specs ~rattle ~lib in
  let args =
    [ rattle; "build"; "--crate-name"; "hb_eevee_light_probe";
      "--output"; out_bin; "--unproved";
      "--library-crates"; Rattle_std.library_crates ]
    @ stdlib_specs
    @ [ "hb_eevee_light_probe=" ^ crate ^ "/src/main.rt,core,std" ]
  in
  Printf.printf "+ %s\n%!" (String.concat " " args);
  let code =
    Sys.command (String.concat " " (List.map Filename.quote args))
  in
  if code <> 0 then begin
    prerr_endline "probe: rattle compile failed";
    exit code
  end;
  let code =
    Sys.command
      (Filename.quote out_bin ^ " " ^ Filename.quote ppm_path
       ^ " > " ^ Filename.quote out_txt)
  in
  let output = read_file out_txt in
  print_string output;
  if code <> 0 then begin
    prerr_endline "probe: selftest/exec binary failed";
    exit code
  end;
  let value key =
    let needle = key ^ "=" in
    let lh = String.length output and ln = String.length needle in
    let rec find i =
      if i + ln > lh then failwith ("missing probe key " ^ key)
      else if String.sub output i ln = needle
              && (i = 0 || output.[i - 1] = '\n') then i + ln
      else find (i + 1)
    in
    let start = find 0 in
    let stop = ref start in
    while
      !stop < lh
      && (let c = output.[!stop] in
          (c >= '0' && c <= '9') || c = '.' || c = '-' || c = 'e')
    do
      incr stop
    done;
    float_of_string (String.sub output start (!stop - start))
  in
  (* Culling: planted culls 32 far + 16 zero + 8 pyramid. *)
  check "visible = 512-56" (value "cull_visible" = 456.)
    (Printf.sprintf "got %.0f" (value "cull_visible"));
  check "tiles = 27x15" (value "cull_tiles" = 405.) "";
  check "no leaked lights" (value "cull_leaks" = 0.)
    (Printf.sprintf "samples %.0f" (value "cull_samples"));
  check "candidates >= true (conservative)"
    (value "cull_avg_candidates" >= value "cull_avg_true")
    (Printf.sprintf "cand %.3f true %.3f"
       (value "cull_avg_candidates") (value "cull_avg_true"));
  check "culling rate > 0.5" (value "cull_culling_rate" > 0.5)
    (Printf.sprintf "%.4f" (value "cull_culling_rate"));
  (* Atlas: exact scenario arithmetic (see selftest.rt). *)
  check "atlas new=160 hits=16"
    (value "atlas_total_new" = 160. && value "atlas_total_hits" = 16.) "";
  check "atlas evictions=96 demoted=112 failed=16"
    (value "atlas_total_evictions" = 96.
     && value "atlas_total_demoted" = 112.
     && value "atlas_total_failed" = 16.) "";
  check "atlas full+valid at end"
    (value "atlas_last_allocated" = 64.
     && value "atlas_last_cached" = 0.
     && value "atlas_last_free" = 0.
     && value "atlas_valid" = 1.) "";
  (* Shadow PPM: independent byte-level verification. *)
  let ppm = read_file ppm_path in
  let header = "P6\n320 240\n255\n" in
  let hlen = String.length header in
  check "ppm header+size"
    (String.length ppm = hlen + 320 * 240 * 3
     && String.sub ppm 0 hlen = header)
    (Printf.sprintf "%d bytes" (String.length ppm));
  let lit = ref 0 and shadow = ref 0 and foot = ref 0 and other = ref 0 in
  for i = 0 to 320 * 240 - 1 do
    let r = Char.code ppm.[hlen + i * 3] in
    let g = Char.code ppm.[hlen + i * 3 + 1] in
    let b = Char.code ppm.[hlen + i * 3 + 2] in
    if (r, g, b) = (232, 214, 170) || (r, g, b) = (204, 184, 138)
    then incr lit
    else if (r, g, b) = (52, 58, 84) || (r, g, b) = (40, 46, 68)
    then incr shadow
    else if (r, g, b) = (176, 84, 52) then incr foot
    else incr other
  done;
  check "ppm pixel classes match reported stats"
    (!other = 0
     && float_of_int !lit = value "shadow_lit_px"
     && float_of_int !shadow = value "shadow_shadow_px"
     && float_of_int !foot = value "shadow_footprint_px")
    (Printf.sprintf "lit %d shadow %d footprint %d other %d"
       !lit !shadow !foot !other);
  check "shadow substantial + thrown correctly"
    (!shadow > 320 * 240 / 20 && !shadow < 320 * 240 / 2
     && value "shadow_throw_alignment" > 0.)
    (Printf.sprintf "shadow %d px (%.1f%%) align %.3f"
       !shadow
       (100. *. float_of_int !shadow /. float_of_int (320 * 240))
       (value "shadow_throw_alignment"));
  check "depth map partially filled"
    (value "shadow_depth_filled" > 0.
     && value "shadow_depth_filled" < 256. *. 256.)
    (Printf.sprintf "%.0f/65536 texels" (value "shadow_depth_filled"));
  (* House rules inside the crate *)
  let files =
    [ "src/lib.rt"; "src/main.rt"; "src/light.rt"; "src/culling.rt";
      "src/shadow.rt"; "src/cascade.rt"; "src/exec_culling.rt";
      "src/exec_atlas.rt"; "src/exec_shadowmap.rt"; "src/selftest.rt";
      "probe.ml" ]
  in
  List.iter
    (fun f ->
      let n = count_lines (crate ^ "/" ^ f) in
      check ("<=1000 lines " ^ f) (n <= 1000) (Printf.sprintf "%d" n))
    files;
  if !failures > 0 then begin
    Printf.printf "probe FAILED: %d failures\n" !failures;
    exit 1
  end;
  print_endline "probe ok: all execution checks passed"
