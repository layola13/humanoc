(* Volumetric fog numeric probe driver (OCaml 4.14.1).
   Compiles the Rattle CPU reference standalone with
   --unproved, runs selftest + probe scenarios, and asserts
   the printed numbers against analytic expectations computed
   here independently, plus GLSL/WGSL/Rattle shared-constant
   parity. Usage from repo root:
     ocaml crates/hb_volumetric_fog/probe.ml
   Env: RATTLE, RATTLE_SRC as in tools/build.ml. *)
let getenv_or k d = try Sys.getenv k with Not_found -> d
let home = getenv_or "HOME" ""
let rattle = getenv_or "RATTLE" (home ^ "/workspace/rattle/rattle")
let src = getenv_or "RATTLE_SRC" (home ^ "/workspace/rattle-src/rattle")
let lib = src ^ "/library"
let crate = "crates/hb_volumetric_fog"

let failures = ref 0
let check name ok detail =
  Printf.printf "%s %s %s\n%!" (if ok then "ok  " else "FAIL") name detail;
  if not ok then incr failures

let near a b tol = abs_float (a -. b) <= tol

let read_file path =
  let ic = open_in path in
  let n = in_channel_length ic in
  let s = really_input_string ic n in
  close_in ic; s

let contains hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i =
    i + ln <= lh && (String.sub hay i ln = needle || go (i + 1))
  in
  ln = 0 || go 0

let count_lines path =
  let s = read_file path in
  let n = ref 0 in
  String.iter (fun c -> if c = '\n' then incr n) s;
  !n

let () =
  let out_bin = Filename.temp_file "hb_volumetric_fog_probe" "" in
  let out_txt = Filename.temp_file "hb_volumetric_fog_probe" ".txt" in
  let stdlib_specs =
    [ "core=" ^ lib ^ "/core/src/lib.rt";
      "os=" ^ lib ^ "/os/src/lib.rt,core";
      "global=" ^ lib ^ "/global/src/lib.rt,core";
      "access=" ^ lib ^ "/access/src/lib.rt,core,os";
      "alloc=" ^ lib ^ "/alloc/src/lib.rt,core,global";
      "heap=" ^ lib ^ "/heap/src/lib.rt,core,access,os";
      "std=" ^ lib ^ "/std/src/lib.rt,core,access,alloc,global,heap,os" ]
  in
  let args =
    [ rattle; "build"; "--crate-name"; "hb_volumetric_fog_probe";
      "--output"; out_bin; "--unproved";
      "--library-crates"; "core,os,global,access,alloc,heap,std" ]
    @ stdlib_specs
    @ [ "hb_volumetric_fog_probe=" ^ crate ^ "/src/main.rt,core,std" ]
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
      (Filename.quote out_bin ^ " > " ^ Filename.quote out_txt)
  in
  if code <> 0 then begin
    prerr_endline "probe: selftest/probe binary failed";
    print_string (read_file out_txt);
    exit code
  end;
  let output = read_file out_txt in
  print_string output;
  (* key=value extraction: first float after key= *)
  let value key =
    let needle = key ^ "=" in
    let lh = String.length output and ln = String.length needle in
    let rec find i =
      if i + ln > lh then failwith ("missing probe key " ^ key)
      else if String.sub output i ln = needle then i + ln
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
  let pi = 4.0 *. atan 1.0 in
  (* Beer-Lambert, sigma verbatim *)
  check "T(0.06,10)=exp(-0.6)"
    (near (value "t_sigma006_d10") (exp (-0.6)) 1e-5)
    (Printf.sprintf "got %.6f want %.6f" (value "t_sigma006_d10") (exp (-0.6)));
  check "T(0.04,30)=exp(-1.2) car maxDistance"
    (near (value "t_sigma004_d30") (exp (-1.2)) 1e-5) "";
  check "T(0.0017,340)=exp(-0.578) catapult maxDistance"
    (near (value "t_sigma00017_d340") (exp (-0.578)) 1e-5) "";
  (* Uniform march telescopes: albedo .5, S 1, sigma .06, d 20 *)
  let uniform_want = 0.5 *. (1.0 -. exp (-1.2)) in
  List.iter
    (fun steps ->
      let got = value (Printf.sprintf "uniform_steps%d_inscatter" steps) in
      check
        (Printf.sprintf "uniform march steps=%d = analytic" steps)
        (near got uniform_want 1e-5)
        (Printf.sprintf "got %.6f want %.6f" got uniform_want))
    [ 4; 12; 16; 24; 64 ];
  (* Height fog vertical ray *)
  let tau = 0.06 *. 5.0 *. (1.0 -. exp (-4.0)) in
  let height_want = 0.5 *. (1.0 -. exp (-.tau)) in
  check "height march 64 = analytic"
    (near (value "height_steps64_inscatter") height_want 5e-4)
    (Printf.sprintf "got %.6f want %.6f"
       (value "height_steps64_inscatter") height_want);
  check "height march 12 close"
    (near (value "height_steps12_inscatter") height_want 2e-3)
    (Printf.sprintf "got %.6f" (value "height_steps12_inscatter"));
  (* HG phase *)
  let hg g c =
    (1.0 /. (4.0 *. pi)) *. (1.0 -. g *. g)
    /. ((1.0 +. g *. g -. 2.0 *. g *. c) ** 1.5)
  in
  check "HG g.5 forward" (near (value "hg_g05_forward") (hg 0.5 1.0) 1e-5) "";
  check "HG g.5 side" (near (value "hg_g05_side") (hg 0.5 0.0) 1e-5) "";
  check "HG g.5 back" (near (value "hg_g05_back") (hg 0.5 (-1.0)) 1e-5) "";
  check "HG g.5 side/back ~2.4 (GPU_EVAL registered)"
    (near (value "hg_g05_side_back_ratio") (hg 0.5 0.0 /. hg 0.5 (-1.0)) 1e-4)
    (Printf.sprintf "ratio %.4f" (value "hg_g05_side_back_ratio"));
  check "HG integral g.5 = 1" (near (value "hg_g05_integral") 1.0 1e-3) "";
  check "HG integral g.6 = 1" (near (value "hg_g06_integral") 1.0 1e-3) "";
  check "HG g0 = 1/4pi" (near (value "hg_g0") (1.0 /. (4.0 *. pi)) 1e-6) "";
  (* Jitter banding + slat columns + upsample *)
  check "jitter+temporal8 RMSE < half centre RMSE at 12 steps"
    (value "rmse_temporal8" < value "banding12_rmse_centre" *. 0.5)
    (Printf.sprintf "centre %.6f jitter1 %.6f temporal8 %.6f"
       (value "banding12_rmse_centre") (value "rmse_jitter1")
       (value "rmse_temporal8"));
  check "temporal max jump < half centre max jump (staircase gone)"
    (value "maxjump_temporal8" < value "maxjump_centre" *. 0.5)
    (Printf.sprintf "centre %.6f temporal8 %.6f"
       (value "maxjump_centre") (value "maxjump_temporal8"));
  check "slat columns >= 3 peaks" (value "slat_peaks" >= 3.0)
    (Printf.sprintf "peaks %.0f gap_min %.6f slat_max %.6f"
       (value "slat_peaks") (value "gap_min") (value "slat_max"));
  check "bilateral RMSE < bilinear RMSE"
    (value "rmse_bilateral" < value "upsample_rmse_bilinear")
    (Printf.sprintf "bilinear %.6f bilateral %.6f"
       (value "upsample_rmse_bilinear") (value "rmse_bilateral"));
  check "spot outside cone = 0" (value "spot_outside" = 0.0) "";
  check "spot centre > 0" (value "spot_centre" > 0.0) "";
  check "point near > point far (1/d^2)"
    (value "point_near" > value "point_far" *. 2.0) "";
  check "IGN mean ~0.5" (near (value "ign_mean_64x64") 0.5 0.02)
    (Printf.sprintf "mean %.6f" (value "ign_mean_64x64"));
  (* Cost model *)
  check "taps half24 = 427*240*24"
    (value "taps_854x480_half24" = float_of_int (427 * 240 * 24))
    (Printf.sprintf "%.0f" (value "taps_854x480_half24"));
  check "taps full64 = 854*480*64"
    (value "taps_854x480_full64" = float_of_int (854 * 480 * 64)) "";
  check "half24 >10x cheaper than full64"
    (value "taps_854x480_half24" *. 10.0 < value "taps_854x480_full64")
    (Printf.sprintf "ratio %.2fx"
       (value "taps_854x480_full64" /. value "taps_854x480_half24"));
  (* Shader parity: shared constants in GLSL, WGSL, Rattle *)
  let glsl = read_file (crate ^ "/shaders/volumetric_fog_march.frag.glsl") in
  let wgsl = read_file (crate ^ "/shaders/volumetric_fog_march.wgsl") in
  let glsl_c =
    read_file (crate ^ "/shaders/volumetric_fog_composite.frag.glsl")
  in
  let wgsl_c = read_file (crate ^ "/shaders/volumetric_fog_composite.wgsl") in
  let rattle_src =
    read_file (crate ^ "/src/raymarch.rt")
    ^ read_file (crate ^ "/src/params.rt")
  in
  List.iter
    (fun const ->
      check ("parity constant " ^ const)
        (contains glsl const && contains wgsl const
         && contains rattle_src const)
        "")
    [ "0.01"; "0.07957747"; "52.9829189"; "0.06711056"; "0.00583715";
      "0.61803399" ];
  check "composite pair both bilateral+temporal"
    (contains glsl_c "exp(-abs(depth_tap - depth_full)"
     && contains wgsl_c "exp(-abs(depth_tap - depth_full)")
    "";
  (* House rules inside the new crate *)
  let files =
    [ "src/params.rt"; "src/raymarch.rt"; "src/upsample.rt";
      "src/probe.rt"; "src/selftest.rt"; "src/lib.rt"; "src/main.rt";
      "shaders/volumetric_fog_march.frag.glsl";
      "shaders/volumetric_fog_composite.frag.glsl";
      "shaders/volumetric_fog_march.wgsl";
      "shaders/volumetric_fog_composite.wgsl"; "probe.ml" ]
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
  print_endline "probe ok: all numeric + parity checks passed"
