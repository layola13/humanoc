(* hb_eevee_volume probe driver (OCaml 4.14.1).
   Compiles the Rattle crate standalone with --unproved
   against the precompiled std (.rti roots via
   tools/rattle_std.ml, user rule 2026-12-31), runs
   selftest + probe lines, asserts numbers against analytic
   oracles computed here independently. Usage from repo root:
     ocaml -I tools crates/hb_eevee_volume/probe.ml
   Env: RATTLE, RATTLE_SRC as in tools/build.ml. *)
#use "rattle_std.ml";;

let getenv_or k d = try Sys.getenv k with Not_found -> d
let home = getenv_or "HOME" ""
let rattle = getenv_or "RATTLE" (home ^ "/workspace/rattle/rattle")
let src = getenv_or "RATTLE_SRC" (home ^ "/workspace/rattle-src/rattle")
let lib = src ^ "/library"
let crate = "crates/hb_eevee_volume"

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

let count_lines path =
  let s = read_file path in
  let n = ref 0 in
  String.iter (fun c -> if c = '\n' then incr n) s;
  !n

let () =
  let out_bin = Filename.temp_file "hb_eevee_volume_probe" "" in
  let out_txt = Filename.temp_file "hb_eevee_volume_probe" ".txt" in
  let stdlib_specs = Rattle_std.specs ~rattle ~lib in
  let args =
    [ rattle; "build"; "--crate-name"; "hb_eevee_volume_probe";
      "--output"; out_bin; "--unproved";
      "--library-crates"; Rattle_std.library_crates ]
    @ stdlib_specs
    @ [ "hb_eevee_volume_probe=" ^ crate ^ "/src/main.rt,core,std" ]
  in
  Printf.printf "+ %s\n%!" (String.concat " " args);
  let code =
    Sys.command (String.concat " " (List.map Filename.quote args))
  in
  if code <> 0 then begin
    prerr_endline "probe: rattle compile failed";
    exit code
  end;
  (* CPU froxel execution: render fog scene to build/ PPM *)
  ignore (Sys.command "mkdir -p build");
  let ppm_path = "build/eevee-volume-fog.ppm" in
  let code =
    Sys.command
      (Filename.quote out_bin ^ " --out " ^ Filename.quote ppm_path
       ^ " > " ^ Filename.quote out_txt)
  in
  let output = read_file out_txt in
  print_string output;
  if code <> 0 then begin
    prerr_endline "probe: selftest/probe binary failed";
    exit code
  end;
  let value key =
    let needle = key ^ "=" in
    let lh = String.length output and ln = String.length needle in
    let rec find i =
      if i + ln > lh then failwith ("missing probe key " ^ key)
      else if String.sub output i ln = needle
              && (i = 0 || output.[i - 1] = '\n')
      then i + ln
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
  (* Grid: ceil(854/8)=107, ceil(480/8)=60, z=64 *)
  check "tex 107x60x64"
    (value "tex_x" = 107. && value "tex_y" = 60. && value "tex_z" = 64.)
    "";
  check "froxel_count = 107*60*64"
    (value "froxel_count" = float_of_int (107 * 60 * 64)) "";
  check "plan_bytes > 0" (value "plan_bytes" > 0.)
    (Printf.sprintf "%.0f bytes" (value "plan_bytes"));
  (* Depth mapping endpoints exact *)
  check "view_z t0 = -0.1" (near (value "view_z_t0") (-0.1) 1e-3)
    (Printf.sprintf "got %.6f" (value "view_z_t0"));
  check "view_z t1 = -100" (near (value "view_z_t1") (-100.) 0.05)
    (Printf.sprintf "got %.6f" (value "view_z_t1"));
  check "view_z mid between, nearer than linear mid -50.05"
    (value "view_z_mid" < -0.1 && value "view_z_mid" > -50.05)
    (Printf.sprintf "got %.4f" (value "view_z_mid"));
  check "slice thickness grows (exponential distribution)"
    (value "thickness_last" > value "thickness_first" *. 2.)
    (Printf.sprintf "first %.6f last %.4f"
       (value "thickness_first") (value "thickness_last"));
  (* Uniform integration vs closed form, D = 99.9, sigma .06 *)
  let t_want = exp (-0.06 *. 99.9) in
  let l_want = 0.5 *. (1. -. t_want) in
  check "uniform T = exp(-sigma*D)"
    (near (value "uniform_t") t_want 1e-3)
    (Printf.sprintf "got %.6f want %.6f" (value "uniform_t") t_want);
  check "uniform L = 0.5*(1-T)"
    (near (value "uniform_l") l_want 1e-3)
    (Printf.sprintf "got %.6f want %.6f" (value "uniform_l") l_want);
  check "occupancy span 64" (value "occupancy_span64" = 64.) "";
  (* SSS kernel vs analytic oracles computed here *)
  let pi = 4. *. atan 1. in
  let d_want = 1. /. (4. *. pi *. 1.04) in
  check "sss d = 1/(4 pi 1.04)" (near (value "sss_d") d_want 1e-6)
    (Printf.sprintf "got %.8f want %.8f" (value "sss_d") d_want);
  check "sss profile(0) = 1/(4 pi d)"
    (near (value "sss_profile0") (1. /. (4. *. pi *. d_want)) 1e-4)
    (Printf.sprintf "got %.6f" (value "sss_profile0"));
  let prof_d_want =
    (exp (-1.) +. exp (-1. /. 3.)) /. (8. *. pi *. d_want)
  in
  check "sss profile(d) closed form"
    (near (value "sss_profile_d") prof_d_want 1e-4)
    (Printf.sprintf "got %.6f want %.6f" (value "sss_profile_d") prof_d_want);
  let cdf16_want = 1. -. exp (-16.) /. 4. -. 3. *. exp (-16. /. 3.) /. 4. in
  check "sss CDF(16d) truncated mass"
    (near (value "sss_cdf16") cdf16_want 1e-6)
    (Printf.sprintf "got %.8f want %.8f" (value "sss_cdf16") cdf16_want);
  (* Sample at x=0.5: CDF(r) must equal 0.5 * CDF(16d) *)
  let r50 = value "sss_sample50" in
  let cdf_r50 =
    1. -. exp (-.r50 /. d_want) /. 4.
    -. 3. *. exp (-.r50 /. (3. *. d_want)) /. 4.
  in
  check "sss sample(0.5) inverts CDF"
    (near cdf_r50 (0.5 *. cdf16_want) 2e-4)
    (Printf.sprintf "r=%.6f cdf=%.6f" r50 cdf_r50);
  check "sss pdf integral = CDF(16d)"
    (near (value "sss_pdf_integral") cdf16_want 2e-4)
    (Printf.sprintf "got %.8f" (value "sss_pdf_integral"));
  check "sss step centre = 0.5" (near (value "sss_step_center") 0.5 1e-5)
    (Printf.sprintf "got %.6f" (value "sss_step_center"));
  check "sss step shoulders symmetric, near asymptotes"
    (value "sss_step_left" > 0.85 && value "sss_step_right" < 0.15
     && near (value "sss_step_left" +. value "sss_step_right") 1. 1e-4)
    (Printf.sprintf "left %.4f right %.4f"
       (value "sss_step_left") (value "sss_step_right"));
  (* Formula-generated transmit LUT vs analytic survival
     T(u) = exp(-u)/4 + 3 exp(-u/3)/4 computed here. *)
  let transmit_u1_want =
    exp (-1.) /. 4. +. 3. *. exp (-1. /. 3.) /. 4.
  in
  check "sss transmit analytic T(1) + generated LUT lookup"
    (value "sss_lut_size" = 64.
     && near (value "sss_transmit_u1") transmit_u1_want 1e-6
     && near (value "sss_lut_lookup_u1") transmit_u1_want 0.002
     && value "sss_lut_max_error" > 0.
     && value "sss_lut_max_error" < 0.002)
    (Printf.sprintf "T(1) %.8f lut %.8f max_err %.8f"
       (value "sss_transmit_u1") (value "sss_lut_lookup_u1")
       (value "sss_lut_max_error"));
  (* Object-id/depth rejection: sharp at x=+0.1d where the
     plain gather bleeds; constant preserved with exactly
     half the disk weight rejected (renormalisation). *)
  check "sss rejection sharp edge + constant preserved"
    (near (value "sss_reject_edge") 0. 1e-6
     && value "sss_plain_edge" > 0.2
     && value "sss_reject_accepted" > 0.
     && value "sss_reject_accepted" < 1.
     && near (value "sss_reject_const") 0.7 1e-5
     && near (value "sss_reject_const_accepted") 0.5 1e-5)
    (Printf.sprintf "reject %.6f plain %.6f accepted %.6f const %.6f/%.6f"
       (value "sss_reject_edge") (value "sss_plain_edge")
       (value "sss_reject_accepted") (value "sss_reject_const")
       (value "sss_reject_const_accepted"));
  (* G-buffer rejection on the materialised welcome/car
     id/depth field: body/panel census real, plain gather
     bleeds across silhouettes, rejected value never
     escapes the same-object range, constant conserved. *)
  check "gbuffer welcome/car rejection no bleed + const"
    (value "welcome_gbuffer_body_px" > 0.
     && value "welcome_gbuffer_panel_px" > 0.
     && value "welcome_gbuffer_silhouette_px" > 0.
     && value "welcome_gbuffer_plain_bleed_max" > 0.05
     && value "welcome_gbuffer_bound_violations" = 0.
     && value "welcome_gbuffer_const_max_err" <= 1e-5
     && value "welcome_gbuffer_id_rejected_taps" > 0.
     && value "welcome_gbuffer_depth_rejected_taps" > 0.
     && value "car_gbuffer_body_px" > 0.
     && value "car_gbuffer_panel_px" > 0.
     && value "car_gbuffer_plain_bleed_max" > 0.01
     && value "car_gbuffer_bound_violations" = 0.
     && value "car_gbuffer_const_max_err" <= 1e-5
     && value "car_gbuffer_id_rejected_taps" > 0.)
    (Printf.sprintf
       "welcome bleed %.6f/%.6f const %.2e car bleed %.6f const %.2e"
       (value "welcome_gbuffer_plain_bleed_max")
       (value "welcome_gbuffer_plain_bleed_mean")
       (value "welcome_gbuffer_const_max_err")
       (value "car_gbuffer_plain_bleed_max")
       (value "car_gbuffer_const_max_err"));
  (* RGB SSS convolve (preview, whole-body, separated
     SSS component): car plain SSS bleed real, welcome
     SSS field exactly zero (bleed 0, identity), bound
     zero, constant conserved, diffuse drift rounding. *)
  check "sss rgb convolve welcome/cone body-only + car cone-zero"
    (value "car_sss_rgb_plain_bleed_max_r" = 0.
     && value "car_sss_rgb_body_changed_px" = 0.
     && value "car_sss_split_sss_mean_before_r" = 0.
     && value "car_sss_frame_delta_max_r" = 0.
     && value "car_sss_frame_body_changed_px" = 0.) "";
  check "sss rgb convolve welcome/car body-only + const"
    (value "welcome_sss_rgb_body_px" > 0.
     && value "welcome_sss_rgb_plain_bleed_max_r" = 0.
     && value "welcome_sss_split_sss_mean_before_r" = 0.
     && value "welcome_sss_split_diffuse_max_drift_r" = 0.
     && value "welcome_sss_rgb_bound_violations" = 0.
     && value "welcome_sss_rgb_const_max_err_r" <= 1e-5
     && value "welcome_sss_rgb_const_max_err_b" <= 1e-5
     && value "welcome_sss_rgb_body_changed_px" = 0.
     && value "welcome_sss_rgb_nonbody_changed_px" = 0.
     && value "car_sss_cone_sss_rgb_body_px" > 0.
     && value "car_sss_cone_sss_rgb_plain_bleed_max_r" > 0.
     && value "car_sss_cone_sss_rgb_plain_bleed_max_g" > 0.
     && value "car_sss_cone_sss_rgb_plain_bleed_max_b" > 0.
     && value "car_sss_cone_sss_rgb_bound_violations" = 0.
     && value "car_sss_cone_sss_rgb_const_max_err_g" <= 1e-5
     && value "car_sss_cone_sss_rgb_body_changed_px" > 0.
     && value "car_sss_cone_sss_rgb_nonbody_changed_px" = 0.
     && value "car_sss_cone_sss_rgb_max_delta_r" > 0.
     && value "car_sss_cone_sss_split_sss_mean_before_r" > 0.
     && abs_float (value "car_sss_cone_sss_split_sss_mean_after_r"
                     -. value "car_sss_cone_sss_split_sss_mean_before_r")
        <= 0.001
     && value "car_sss_cone_sss_split_diffuse_max_drift_r" <= 1e-6
     && value "car_sss_cone_sss_split_diffuse_max_drift_g" <= 1e-6
     && value "car_sss_cone_sss_split_diffuse_max_drift_b" <= 1e-6)
    (Printf.sprintf
       "welcome bleed r %.6f car bleed rgb %.6f/%.6f/%.6f changed %.0f mean r %.8f->%.8f"
       (value "welcome_sss_rgb_plain_bleed_max_r")
       (value "car_sss_cone_sss_rgb_plain_bleed_max_r")
       (value "car_sss_cone_sss_rgb_plain_bleed_max_g")
       (value "car_sss_cone_sss_rgb_plain_bleed_max_b")
       (value "car_sss_cone_sss_rgb_body_changed_px")
       (value "car_sss_cone_sss_rgb_body_mean_before_r")
       (value "car_sss_cone_sss_rgb_body_mean_after_r"));
  (* SSS convolve frame-loop delta census (preview):
     welcome weight 0 delta exactly 0, car body-only
     red-widest delta. *)
  check "sss frame delta welcome zero car body-only"
    (value "welcome_sss_frame_weight" = 0.
     && value "welcome_sss_frame_body_changed_px" = 0.
     && value "welcome_sss_frame_nonbody_changed_px" = 0.
     && value "welcome_sss_frame_delta_max_r" = 0.
     && value "car_sss_cone_sss_frame_weight" > 0.
     && value "car_sss_cone_sss_frame_body_changed_px" > 0.
     && value "car_sss_cone_sss_frame_nonbody_changed_px" = 0.
     && value "car_sss_cone_sss_frame_delta_max_r"
        > value "car_sss_cone_sss_frame_delta_max_g"
     && value "car_sss_cone_sss_frame_delta_max_g"
        > value "car_sss_cone_sss_frame_delta_max_b"
     && value "car_sss_cone_sss_frame_delta_max_b" > 0.)
    (Printf.sprintf "car delta max rgb %.6f/%.6f/%.6f mean r %.8f changed %.0f"
       (value "car_sss_cone_sss_frame_delta_max_r")
       (value "car_sss_cone_sss_frame_delta_max_g")
       (value "car_sss_cone_sss_frame_delta_max_b")
       (value "car_sss_cone_sss_frame_delta_mean_r")
       (value "car_sss_cone_sss_frame_body_changed_px"));
  (* Exec frame: stat lines + independent PPM byte audit *)
  check "exec grid 80x45x64"
    (value "exec_tex_x" = 80. && value "exec_tex_y" = 45.
     && value "exec_tex_z" = 64. && value "exec_froxel_total" = 230400.)
    "";
  let occ_frac = value "exec_occupied" /. value "exec_froxel_total" in
  check "exec occupancy partial" (occ_frac > 0.05 && occ_frac < 0.85)
    (Printf.sprintf "%.0f/%.0f = %.3f" (value "exec_occupied")
       (value "exec_froxel_total") occ_frac);
  check "exec shaft > 1.5x off-shaft"
    (value "exec_shaft_mean" > value "exec_off_shaft_mean" *. 1.5)
    (Printf.sprintf "shaft %.4f off %.4f ratio %.2f"
       (value "exec_shaft_mean") (value "exec_off_shaft_mean")
       (value "exec_shaft_mean" /. value "exec_off_shaft_mean"));
  check "exec attenuation band"
    (value "exec_min_transmittance" < 0.35
     && value "exec_mean_transmittance" > 0.05
     && value "exec_mean_transmittance" < 0.95)
    (Printf.sprintf "meanT %.4f minT %.4f"
       (value "exec_mean_transmittance") (value "exec_min_transmittance"));
  let ppm = read_file ppm_path in
  let header = "P6\n320 180\n255\n" in
  let hlen = String.length header in
  check "ppm header + size"
    (String.length ppm = hlen + 320 * 180 * 3
     && String.sub ppm 0 hlen = header)
    (Printf.sprintf "%d bytes -> %s" (String.length ppm) ppm_path);
  (* Independent pixel stats from PPM bytes: mean bytes must
     match Rattle stats; shaft band (same axis mask) must be
     brighter than off-shaft in byte space too. *)
  let sums = Array.make 3 0. in
  let shaft = ref (0., 0) and off = ref (0., 0) in
  let buckets = Hashtbl.create 1024 in
  for py = 0 to 179 do
    for px = 0 to 319 do
      let at = hlen + (py * 320 + px) * 3 in
      let r = Char.code ppm.[at] in
      let g = Char.code ppm.[at + 1] in
      let b = Char.code ppm.[at + 2] in
      sums.(0) <- sums.(0) +. float_of_int r;
      sums.(1) <- sums.(1) +. float_of_int g;
      sums.(2) <- sums.(2) +. float_of_int b;
      Hashtbl.replace buckets (r lsr 3, g lsr 3, b lsr 3) ();
      let lum =
        0.2126 *. float_of_int r +. 0.7152 *. float_of_int g
        +. 0.0722 *. float_of_int b
      in
      let ax, ay, bx, by = (88., 0., 150., 125.) in
      let abx, aby = (bx -. ax, by -. ay) in
      let t =
        max 0. (min 1.
          (((float_of_int px -. ax) *. abx
            +. (float_of_int py -. ay) *. aby)
           /. (abx *. abx +. aby *. aby)))
      in
      let dx = float_of_int px -. (ax +. abx *. t) in
      let dy = float_of_int py -. (ay +. aby *. t) in
      let dist = sqrt (dx *. dx +. dy *. dy) in
      if dist < 26. then shaft := (fst !shaft +. lum, snd !shaft + 1)
      else if dist > 72. then off := (fst !off +. lum, snd !off + 1)
    done
  done;
  let npix = 320. *. 180. in
  check "ppm mean bytes match exec stats"
    (near (sums.(0) /. npix) (value "exec_mean_byte_r") 0.01
     && near (sums.(1) /. npix) (value "exec_mean_byte_g") 0.01
     && near (sums.(2) /. npix) (value "exec_mean_byte_b") 0.01)
    (Printf.sprintf "ppm mean %.2f %.2f %.2f"
       (sums.(0) /. npix) (sums.(1) /. npix) (sums.(2) /. npix));
  let shaft_byte = fst !shaft /. float_of_int (snd !shaft) in
  let off_byte = fst !off /. float_of_int (snd !off) in
  check "ppm shaft brighter than off-shaft (bytes)"
    (shaft_byte > off_byte *. 1.25)
    (Printf.sprintf "shaft %.2f off %.2f ratio %.2f distinct %d"
       shaft_byte off_byte (shaft_byte /. off_byte)
       (Hashtbl.length buckets));
  check "ppm distinct buckets match exec stats"
    (float_of_int (Hashtbl.length buckets) = value "exec_distinct") "";
  (* Welcome composite full frame (854x480) CPU stats:
     exp2 fog sigma + twin softbox glow, SSS channel
     registered zero, clear twin exactly T=1. *)
  check "welcome full frame extent + froxel tex"
    (value "welcome_full_width" = 854.
     && value "welcome_full_height" = 480.
     && value "welcome_full_tex_x" = 214.
     && value "welcome_full_tex_y" = 120.
     && value "welcome_full_tex_z" = 64.
     && value "welcome_full_froxels" = 1643520.)
    (Printf.sprintf "tex %.0fx%.0fx%.0f froxels %.0f"
       (value "welcome_full_tex_x") (value "welcome_full_tex_y")
       (value "welcome_full_tex_z") (value "welcome_full_froxels"));
  check "welcome full thin-fog meanT + glow + sss zero"
    (value "welcome_full_mean_transmittance" > 0.80
     && value "welcome_full_mean_transmittance" < 0.995
     && near (value "welcome_full_mean_transmittance")
          (value "welcome_mean_transmittance") 0.01
     && value "welcome_full_glow_ratio" > 1.5
     && near (value "welcome_full_clear_mean_transmittance") 1.0 1e-6
     && abs_float (value "welcome_full_volume_delta_g") > 1e-5
     && value "welcome_sss_channel" = 0.)
    (Printf.sprintf "meanT %.6f glow %.4f delta_g %.6f occ %.0f"
       (value "welcome_full_mean_transmittance")
       (value "welcome_full_glow_ratio")
       (value "welcome_full_volume_delta_g")
       (value "welcome_full_occupied"));
  (* Car volumetric full frame CPU: true density/
     anisotropy, beam band, SSS test channel nonzero
     with red-deep twin delta, clear twin T=1. *)
  check "car full true vol params + beam + sss channel"
    (near (value "car_vol_density") 0.04 1e-9
     && near (value "car_vol_anisotropy") 0.5 1e-9
     && value "car_sss_channel" > 0.
     && value "car_full_beam_ratio" > 1.5
     && value "car_full_mean_transmittance" > 0.10
     && value "car_full_mean_transmittance" < 0.90
     && near (value "car_full_clear_mean_transmittance") 1.0 1e-6
     && abs_float (value "car_full_volume_delta_b") > 1e-5)
    (Printf.sprintf
       "density %.4f aniso %.2f beam %.4f meanT %.6f occ %.0f"
       (value "car_vol_density") (value "car_vol_anisotropy")
       (value "car_full_beam_ratio")
       (value "car_full_mean_transmittance")
       (value "car_full_occupied"));
  check "car full sss cone twin delta exact zero"
    (value "car_full_sss_delta_r" = 0.
     && value "car_full_sss_delta_g" = 0.
     && value "car_full_sss_delta_b" = 0.)
    (Printf.sprintf "delta rgb %.6f %.6f %.6f"
       (value "car_full_sss_delta_r") (value "car_full_sss_delta_g")
       (value "car_full_sss_delta_b"));
  (* Froxel-glow bloom CPU: scatter-fed halo visible
     on welcome (broad softbox glow) and car (local
     beam-core halo), threshold at scatter scale. *)
  check "welcome full bloom halo visible"
    (near (value "welcome_full_bloom_threshold") 0.014 1e-9
     && value "welcome_full_scatter_max_lum"
        > value "welcome_full_bloom_threshold"
     && value "welcome_full_bloom_bright_px" > 10000.
     && value "welcome_full_bloom_halo_coverage_px" > 10000.
     && value "welcome_full_bloom_halo_max_lum" > 0.03
     && value "welcome_full_bloom_mean_halo_g" > 0.001)
    (Printf.sprintf
       "scatter mean %.6f max %.6f bright %.0f halo mean_g %.6f \
        max %.6f cover %.0f"
       (value "welcome_full_scatter_mean_lum")
       (value "welcome_full_scatter_max_lum")
       (value "welcome_full_bloom_bright_px")
       (value "welcome_full_bloom_mean_halo_g")
       (value "welcome_full_bloom_halo_max_lum")
       (value "welcome_full_bloom_halo_coverage_px"));
  check "car full bloom beam halo visible"
    (value "car_full_scatter_max_lum"
     > value "car_full_bloom_threshold"
     && value "car_full_bloom_bright_px" > 100.
     && value "car_full_bloom_halo_coverage_px" > 100.
     && value "car_full_bloom_halo_max_lum" > 0.03
     && value "car_full_bloom_mean_halo_b"
        > value "car_full_bloom_mean_halo_r")
    (Printf.sprintf
       "scatter mean %.6f max %.6f bright %.0f halo mean_b %.6f \
        max %.6f cover %.0f"
       (value "car_full_scatter_mean_lum")
       (value "car_full_scatter_max_lum")
       (value "car_full_bloom_bright_px")
       (value "car_full_bloom_mean_halo_b")
       (value "car_full_bloom_halo_max_lum")
       (value "car_full_bloom_halo_coverage_px"));
  (* Core overshoot convergence factorial vs pre-core
     ring-only baseline max (intensity 2.4: welcome
     0.066007, car 0.063918) and legacy linear
     overshoot cell: chosen peak converged (below
     0.85x legacy, still 1.25..1.6x pre-core so the
     shaft core is not flattened), glow retained
     (mean >= 0.9x legacy, coverage/byte delta above
     legacy), linear-cut presses mean/coverage below
     chosen, core-off peak falls back, glow-off exact.
     Coverage is gated against the same-feed core-off
     twin, not the historical pre-core cover pin
     (39415, constant-ambient scatter era): the SH
     probe feed legitimately widens scatter coverage
     ~0.9% (39981 scalar -> 40341 SH, core-off twin
     also 40341), so the old pin measured feed drift,
     not core blow-up. *)
  let convergence prefix pre_max =
    let v k = value (prefix ^ "_bloom_" ^ k) in
    check (prefix ^ " core convergence factorial")
      (near (v "core_threshold") 0.032 1e-9
       && near (v "core_soft_cap") 0.012 1e-9
       && v "legacy_max_lum" > pre_max *. 1.6
       && v "halo_max_lum" < v "legacy_max_lum" *. 0.85
       && v "halo_max_lum" > pre_max *. 1.25
       && v "halo_max_lum" < pre_max *. 1.6
       && v "mean_halo_g" >= v "legacy_mean_g" *. 0.9
       && v "halo_coverage_px" > v "legacy_cover_px"
       && v "halo_coverage_px" < v "coreoff_cover_px" *. 1.02
       && v "byte_delta_mean" >= v "legacy_byte_delta" *. 0.95
       && v "lincut_mean_g" < v "mean_halo_g"
       && v "lincut_cover_px" < v "halo_coverage_px"
       && v "rollonly_max_lum" < v "halo_max_lum"
       && v "rollonly_cover_px" < v "halo_coverage_px"
       && v "coreoff_max_lum" < v "halo_max_lum" *. 0.8
       && v "coreoff_cover_px" >= v "halo_coverage_px" *. 0.99
       && v "core_px" > 0.
       && v "core_px" *. 4. < v "bright_px"
       && v "off_byte_delta_mean" = 0.
       && v "off_changed_px" = 0.)
      (Printf.sprintf
         "max legacy %.6f -> chosen %.6f (pre %.6f, lincut %.6f, \
          rollonly %.6f, coreoff %.6f) mean_g %.6f cover %.0f \
          byte_delta %.4f changed %.0f"
         (v "legacy_max_lum") (v "halo_max_lum") pre_max
         (v "lincut_max_lum") (v "rollonly_max_lum")
         (v "coreoff_max_lum") (v "mean_halo_g")
         (v "halo_coverage_px") (v "byte_delta_mean")
         (v "changed_px"))
  in
  convergence "welcome_full" 0.066007;
  convergence "car_full" 0.063918;
  (* Light-probe SH L2 grid replaces constant ambient
     (welcome mode 3): mean factor 1 = energy preserved,
     no double count; L1 moment real but bounded <= 0.95
     and L2 quadrupole ratio within the derived 0.6124
     bound (nonnegative radiance); L1 fwd/back
     antisymmetrise around DC while L2 fwd/back mean is
     offset from DC by the even g^2 term; L2-vs-L1 and
     SH-vs-scalar twin deltas measurable but mean shift
     tiny vs frame mean. *)
  check "welcome light probe sh2 energy + twin"
    (value "welcome_probe_mode" = 3.
     && near (value "welcome_probe_mean_factor") 1. 1e-5
     && value "welcome_probe_min_factor" < 0.95
     && value "welcome_probe_max_factor" > 1.05
     && value "welcome_probe_sh_mean_moment" > 0.05
     && value "welcome_probe_sh_max_moment" <= 0.95
     && value "welcome_probe_sh_fwd_g"
        > value "welcome_probe_sh_dc_g"
     && value "welcome_probe_sh_back_g"
        < value "welcome_probe_sh_dc_g"
     && near
          (value "welcome_probe_sh_fwd_g"
           +. value "welcome_probe_sh_back_g")
          (2. *. value "welcome_probe_sh_dc_g") 2e-6
     && value "welcome_probe_sh2_mean_quad" > 0.01
     && value "welcome_probe_sh2_max_quad"
        > value "welcome_probe_sh2_mean_quad"
     && value "welcome_probe_sh2_max_quad" <= 0.6124
     && abs_float
          (value "welcome_probe_sh2_fwd_g"
           +. value "welcome_probe_sh2_back_g"
           -. 2. *. value "welcome_probe_sh_dc_g")
        > 1e-4
     && value "welcome_probe_sh2_twin_max_delta" > 1e-6
     && abs_float (value "welcome_probe_sh2_twin_mean_delta_g")
        < 0.01 *. value "welcome_mean_g"
     && value "welcome_probe_twin_max_delta" > 1e-4
     && abs_float (value "welcome_probe_twin_mean_delta_g")
        < 0.01 *. value "welcome_mean_g"
     && value "welcome_probe_sh_twin_max_delta" > 1e-5
     && abs_float (value "welcome_probe_sh_twin_mean_delta_g")
        < 0.01 *. value "welcome_mean_g")
    (Printf.sprintf
       "factor min %.6f max %.6f mean %.6f moment %.6f/%.6f \
        quad %.6f/%.6f dc/fwd/back g %.6f/%.6f/%.6f \
        sh2 fwd/back %.6f/%.6f twin max %.6f \
        sh2 twin max %.6f sh twin max %.6f mean_delta_g %.6f"
       (value "welcome_probe_min_factor")
       (value "welcome_probe_max_factor")
       (value "welcome_probe_mean_factor")
       (value "welcome_probe_sh_mean_moment")
       (value "welcome_probe_sh_max_moment")
       (value "welcome_probe_sh2_mean_quad")
       (value "welcome_probe_sh2_max_quad")
       (value "welcome_probe_sh_dc_g")
       (value "welcome_probe_sh_fwd_g")
       (value "welcome_probe_sh_back_g")
       (value "welcome_probe_sh2_fwd_g")
       (value "welcome_probe_sh2_back_g")
       (value "welcome_probe_twin_max_delta")
       (value "welcome_probe_sh2_twin_max_delta")
       (value "welcome_probe_sh_twin_max_delta")
       (value "welcome_probe_sh_twin_mean_delta_g"));
  (* PCSS penumbra + SH magnitude hierarchy + SSS
     surface entry: representative penumbra radii are
     few-texel (not old fixed 1, not cap 4); DC span
     >> L1 relative band >> L2 band at g = 0.3; car SSS
     front-face incident blue-deep positive, back-face
     exactly zero. *)
  check "pcss radius + sh magnitude + sss surface"
    (value "welcome_pcss_radius_texels" > 1.5
     && value "welcome_pcss_radius_texels" < 4.
     && value "car_pcss_radius_texels" > 1.5
     && value "car_pcss_radius_texels" < 4.
     && value "welcome_probe_dc_span" > 0.3
     && value "welcome_probe_l1_rel_mean" > 0.01
     && value "welcome_probe_l1_rel_max" < 0.15
     && value "welcome_probe_l2_rel_mean" > 0.001
     && value "welcome_probe_l2_rel_max" < 0.02
     && value "welcome_probe_dc_span"
        > value "welcome_probe_l1_rel_max"
     && value "welcome_probe_l1_rel_mean"
        > value "welcome_probe_l2_rel_max"
     && value "car_sss_front_incident_r" = 0.
     && value "car_sss_front_incident_b" = 0.
     && value "car_sss_cone_front_incident_b"
        > value "car_sss_cone_front_incident_r"
     && value "car_sss_cone_front_incident_r" > 0.
     && value "car_sss_back_incident_b" = 0.)
    (Printf.sprintf
       "pcss welcome %.3f car %.3f texels dc_span %.3f \
        l1 %.4f/%.4f l2 %.4f/%.4f sss front b %.4f back %.4f"
       (value "welcome_pcss_radius_texels")
       (value "car_pcss_radius_texels")
       (value "welcome_probe_dc_span")
       (value "welcome_probe_l1_rel_mean")
       (value "welcome_probe_l1_rel_max")
       (value "welcome_probe_l2_rel_mean")
       (value "welcome_probe_l2_rel_max")
       (value "car_sss_front_incident_b")
       (value "car_sss_back_incident_b"));
  (* PCSS half-plane disc-visibility oracle: dense 9x9 +
     sparse outer-ring blocker search (cap 8) + disc-
     marginal PCF tracks exact segment visibility
     (pre-fix 3x3+box: welcome max 0.236 jump 0.40, car
     0.177/0.40; former cap geometry r7.0 at cap 4 was
     0.0673/0.1763/0.1804, now inside cap); cap2
     geometry r14 > cap 8 honestly worse, bounded. *)
  check "pcss half-plane oracle audit"
    (value "pcss_audit_welcome_mae" < 0.006
     && value "pcss_audit_welcome_max" < 0.025
     && value "pcss_audit_welcome_jump" < 0.25
     && value "pcss_audit_car_mae" < 0.006
     && value "pcss_audit_car_max" < 0.025
     && value "pcss_audit_car_jump" < 0.29
     && value "pcss_audit_cap_mae" < 0.012
     && value "pcss_audit_cap_max" < 0.025
     && value "pcss_audit_cap_jump" < 0.15
     && value "pcss_audit_cap2_max" < 0.35
     && value "pcss_audit_cap2_jump" < 0.25)
    (Printf.sprintf
       "welcome mae %.4f max %.4f jump %.4f car %.4f/%.4f/%.4f \
        cap %.4f/%.4f/%.4f cap2 %.4f/%.4f/%.4f"
       (value "pcss_audit_welcome_mae")
       (value "pcss_audit_welcome_max")
       (value "pcss_audit_welcome_jump")
       (value "pcss_audit_car_mae") (value "pcss_audit_car_max")
       (value "pcss_audit_car_jump") (value "pcss_audit_cap_mae")
       (value "pcss_audit_cap_max") (value "pcss_audit_cap_jump")
       (value "pcss_audit_cap2_mae") (value "pcss_audit_cap2_max")
       (value "pcss_audit_cap2_jump"));
  (* Geometric-XY resolve vs linear XY mix oracle:
     tau-bilinear field exact under geometric mixing,
     linear mix over-reads T between unlike columns. *)
  check "resolve geometric-xy oracle"
    (value "exp_xy_mae_linear" > 0.002
     && value "exp_xy_max_linear" > 0.01
     && value "exp_xy_mae_geo" < 1e-6
     && value "exp_xy_mae_geo_l" < 1e-6)
    (Printf.sprintf "mae lin %.6f geo %.6f max lin %.4f L %.6f"
       (value "exp_xy_mae_linear") (value "exp_xy_mae_geo")
       (value "exp_xy_max_linear") (value "exp_xy_mae_geo_l"));
  (* Partial-slice Z resolve: exact sub-slice form vs
     linear texture mix on a thick-slice uniform column
     (analytic T/L oracle in integration::exp_z_audit). *)
  check "resolve partial-slice z oracle"
    (value "exp_z_mae_linear" > 0.002
     && value "exp_z_max_linear" > 0.02
     && value "exp_z_mae_partial" < 1e-6
     && value "exp_z_mae_partial_l" < 1e-6)
    (Printf.sprintf "mae lin %.6f partial %.6f max lin %.4f L %.6f"
       (value "exp_z_mae_linear") (value "exp_z_mae_partial")
       (value "exp_z_max_linear") (value "exp_z_mae_partial_l"));
  (* SSS entry shadow coupling: car body sits outside
     both headlight shadow frustums (visibility exactly
     1, frame unchanged), welcome light-facing entry is
     lit in the atlas, and an analytic occluder between
     headlight and body strictly dims SSS exitance. *)
  check "sss shadow coupling"
    (value "car_sss_shadow_vis0" = 1.
     && value "car_sss_shadow_vis1" = 1.
     && value "car_sss_shadow_vis_min" = 1.
     && value "car_sss_shadow_vis_mean" = 1.
     && value "welcome_sss_shadow_vis0" > 0.5
     && value "welcome_sss_shadow_vis0" <= 1.
     && value "welcome_sss_shadow_vis1" > 0.5
     && value "welcome_sss_shadow_vis1" <= 1.
     && value "car_sss_shadow_field_ratio" > 0.
     && value "car_sss_shadow_field_ratio" < 0.98)
    (Printf.sprintf
       "car vis %.3f/%.3f min %.3f welcome vis %.3f/%.3f \
        field ratio %.4f"
       (value "car_sss_shadow_vis0")
       (value "car_sss_shadow_vis1")
       (value "car_sss_shadow_vis_min")
       (value "welcome_sss_shadow_vis0")
       (value "welcome_sss_shadow_vis1")
       (value "car_sss_shadow_field_ratio"));
  (* SSS indirect entry: welcome probe irradiance
     positive all channels, car ambient-0 exactly 0,
     welcome_sss variant body SSS live (registered
     welcome channel stays 0). *)
  check "sss indirect entry"
    (value "welcome_sss_indirect_r" > 0.
     && value "welcome_sss_indirect_g" > 0.
     && value "welcome_sss_indirect_b" > 0.
     && value "car_sss_indirect_r" = 0.
     && value "welcome_sss_sss_rgb_body_changed_px" > 0.
     && value "welcome_sss_sss_rgb_plain_bleed_max_r" > 0.
     && value "welcome_sss_sss_rgb_bound_violations" = 0.)
    (Printf.sprintf "indirect %.6f %.6f %.6f bleed_r %.8f"
       (value "welcome_sss_indirect_r")
       (value "welcome_sss_indirect_g")
       (value "welcome_sss_indirect_b")
       (value "welcome_sss_sss_rgb_plain_bleed_max_r"));
  (* Temporal history reprojection: linear sampler
     oracle exact, basis rotation oracle (det/ortho/
     roundtrip), disocclusion rejects, two-frame
     welcome blend live at opacity 1/2 with valid
     history, disoccluded strip, measurable delta. *)
  check "temporal history reprojection"
    (value "temporal_linear_mae" < 1e-6
     && value "temporal_linear_max" < 1e-5
     && value "temporal_centre_max" < 1e-6
     && value "temporal_rejected" = 5.
     && near (value "temporal_basis_det") 1. 1e-6
     && value "temporal_basis_ortho" < 1e-6
     && value "temporal_basis_roundtrip" < 1e-5
     && value "temporal_basis_yaw" = 0.01
     && value "temporal_opacity" = 0.5
     && value "temporal_valid_froxels" > 0.
     && value "temporal_valid_froxels"
        < value "temporal_total_froxels"
     && value "temporal_max_source_delta" > 0.
     && value "temporal_delta_mean_g" <> 0.
     && abs_float
          (value "temporal_mean_transmittance"
           -. value "temporal_twin_mean_transmittance")
        < 0.01
     && near (value "temporal_resident_opacity2")
          (2. /. 3.) 1e-6
     && value "temporal_resident_valid_froxels" > 0.
     && value "temporal_resident_valid_froxels"
        < value "temporal_total_froxels"
     && value "temporal_resident_max_source_delta" > 0.
     && value "temporal_resident_delta_mean_g" <> 0.
     && value "temporal_resident_chain_ok" = 1.
     && value "temporal_resident_opacity3" = 0.
     && value "temporal_reset_exact" = 1.
     && value "temporal_reset_valid_froxels" = 0.
     && value "temporal_reset_max_source_delta" = 0.
     && near (value "temporal_resident_opacity5")
          (2. /. 3.) 1e-6
     && value "temporal_resident_f5_valid_froxels" > 0.
     && value "temporal_resident_f5_delta_mean_g" <> 0.)
    (Printf.sprintf
       "linear mae %.8f valid %.0f/%.0f maxdelta %.8f \
        dmean_g %.8f"
       (value "temporal_linear_mae")
       (value "temporal_valid_froxels")
       (value "temporal_total_froxels")
       (value "temporal_max_source_delta")
       (value "temporal_delta_mean_g"));
  check "slice quadrature gauss source vs centre twin"
    (value "slice_quad_cubic_gauss_err" < 1e-5
     && value "slice_quad_cubic_centre_err" > 0.01
     && near (value "slice_quad_invsq_exact") (1. /. 3.) 1e-6
     && value "slice_quad_invsq_centre_err" > 0.08
     && value "slice_quad_invsq_gauss_err"
        < value "slice_quad_invsq_centre_err" /. 5.
     && near (value "slice_quad_offset") 0.28867513 1e-6
     && value "slice_quad_delta_mean_b" <> 0.
     && value "slice_quad_delta_shaft" <> 0.
     && near (value "slice_quad_mean_transmittance")
          (value "slice_quad_twin_mean_transmittance") 1e-9
     && value "slice_quad_occupied"
        = value "slice_quad_twin_occupied"
     && value "car_slicequad_bloom_bright_px" > 0.
     && value "car_slicequad_bloom_halo_max_lum" > 0.)
    (Printf.sprintf
       "cubic gauss %.8f centre %.6f invsq gauss %.6f \
        centre %.6f dmean_b %.8f dshaft %.8f bloom %.0f"
       (value "slice_quad_cubic_gauss_err")
       (value "slice_quad_cubic_centre_err")
       (value "slice_quad_invsq_gauss_err")
       (value "slice_quad_invsq_centre_err")
       (value "slice_quad_delta_mean_b")
       (value "slice_quad_delta_shaft")
       (value "car_slicequad_bloom_bright_px"));
  check "slice covariance node-density weighted vs factored twin"
    (near (value "slice_cov_step_exact") 0.75 1e-6
     && value "slice_cov_step_factored_err" > 0.24
     && value "slice_cov_step_weighted_err"
        < value "slice_cov_step_factored_err" /. 4.
     && near (value "slice_cov_ramp_exact") (7. /. 3.) 1e-6
     && value "slice_cov_ramp_factored_err" > 0.33
     && value "slice_cov_ramp_weighted_err" < 1e-5
     && value "slice_cov_delta_mean_r" <> 0.
     && value "slice_cov_delta_mean_g" <> 0.
     && value "slice_cov_delta_mean_b" <> 0.
     && near (value "slice_cov_mean_transmittance")
          (value "slice_cov_twin_mean_transmittance") 1e-9
     && value "slice_cov_occupied" = value "slice_cov_twin_occupied"
     && value "welcome_slicecov_bloom_bright_px" > 0.
     && value "welcome_slicecov_bloom_halo_max_lum" > 0.)
    (Printf.sprintf
       "step factored %.6f weighted %.6f ramp factored %.6f \
        weighted %.8f dmean_r %.8f dmean_b %.8f bloom %.0f"
       (value "slice_cov_step_factored_err")
       (value "slice_cov_step_weighted_err")
       (value "slice_cov_ramp_factored_err")
       (value "slice_cov_ramp_weighted_err")
       (value "slice_cov_delta_mean_r")
       (value "slice_cov_delta_mean_b")
       (value "welcome_slicecov_bloom_bright_px"));
  check "slice exp integration vs mode-2 average twin"
    (near (value "slice_exp_ramp_exact")
       ((1. -. exp (-2.) *. 3.) /. 4.) 1e-6
     && value "slice_exp_ramp_err" < 1e-6
     && value "slice_exp_ramp_avg_err" > 0.06
     && value "slice_exp_grow_err"
        < value "slice_exp_grow_avg_err" /. 4.
     && value "slice_exp_const_err" < 1e-7
     && value "slice_exp_delta_mean_r" <> 0.
     && value "slice_exp_delta_mean_g" <> 0.
     && value "slice_exp_delta_mean_b" <> 0.
     && near (value "slice_exp_mean_transmittance")
          (value "slice_exp_twin_mean_transmittance") 1e-9
     && value "slice_exp_occupied" = value "slice_exp_twin_occupied"
     && value "car_sliceexp_bloom_bright_px" > 0.
     && value "car_sliceexp_bloom_halo_max_lum" > 0.)
    (Printf.sprintf
       "ramp err %.8f avg %.6f grow err %.6f avg %.6f \
        dmean_b %.8f dshaft %.8f bloom %.0f"
       (value "slice_exp_ramp_err")
       (value "slice_exp_ramp_avg_err")
       (value "slice_exp_grow_err")
       (value "slice_exp_grow_avg_err")
       (value "slice_exp_delta_mean_b")
       (value "slice_exp_delta_shaft")
       (value "car_sliceexp_bloom_bright_px"));
  check "volumetric emission vs registered car twin"
    (value "emission_delta_mean_r" > value "emission_delta_mean_g"
     && value "emission_delta_mean_g" > value "emission_delta_mean_b"
     && value "emission_delta_mean_b" > 0.
     && near (value "emission_mean_transmittance")
          (value "emission_twin_mean_transmittance") 1e-9
     && value "emission_occupied" = value "emission_twin_occupied"
     && value "car_emission_bloom_bright_px" > 0.
     && value "car_emission_bloom_halo_max_lum" > 0.)
    (Printf.sprintf
       "dmean r %.8f g %.8f b %.8f dshaft %.8f bloom %.0f"
       (value "emission_delta_mean_r")
       (value "emission_delta_mean_g")
       (value "emission_delta_mean_b")
       (value "emission_delta_shaft")
       (value "car_emission_bloom_bright_px"));
  check "volumetric_fog example on eevee shaft/red/bloom"
    (value "fog_shaft_mean" > value "fog_off_shaft_mean"
     && value "fog_mean_r" > value "fog_mean_b"
     && value "fog_mean_transmittance" > 0.05
     && value "fog_mean_transmittance" < 0.95
     && value "fog_occupied" > 0.
     && value "fog_dark_mean_g" < value "fog_mean_g"
     && value "volumetric_fog_bloom_bright_px" > 0.
     && value "volumetric_fog_bloom_halo_max_lum" > 0.)
    (Printf.sprintf
       "mean r/g/b %.6f/%.6f/%.6f shaft %.6f off %.6f \
        meanT %.6f bloom %.0f"
       (value "fog_mean_r") (value "fog_mean_g")
       (value "fog_mean_b") (value "fog_shaft_mean")
       (value "fog_off_shaft_mean")
       (value "fog_mean_transmittance")
       (value "volumetric_fog_bloom_bright_px"));
  (* House rules inside the new crate *)
  let files =
    [ "src/lib.rt"; "src/main.rt"; "src/grid.rt"; "src/depth.rt";
      "src/properties.rt"; "src/occupancy.rt"; "src/integration.rt";
      "src/module.rt"; "src/probe.rt"; "src/selftest.rt";
      "src/composite.rt"; "src/selftest_composite.rt";
      "src/selftest_car_sss.rt"; "src/shadow_map.rt";
      "src/selftest_shadow.rt"; "src/selftest_resolve.rt";
      "src/exec.rt"; "src/sss_kernel.rt"; "src/scene.rt";
      "src/gpu_plan.rt"; "src/gpu_spirv.rt";
      "src/gpu_kernels.rt"; "src/gpu_sys.rt";
      "src/gpu_device.rt"; "src/gpu_run.rt";
      "src/bloom.rt"; "src/gpu_bloom.rt";
      "src/selftest_bloom.rt"; "src/light_probe.rt";
      "src/gpu_light_probe.rt"; "src/gpu_shadow.rt";
      "src/selftest_light_probe.rt";
      "src/gpu_sss.rt"; "src/selftest_sss_reject.rt";
      "src/gbuffer.rt"; "src/selftest_gbuffer.rt";
      "src/sss_rgb.rt"; "src/selftest_sss_rgb.rt"; "src/sss_frame.rt"; "src/selftest_sss_frame.rt"; "src/selftest_sss_split.rt"; "src/selftest_sss_shadow.rt"; "src/scene_desc.rt";
      "src/temporal.rt"; "src/gpu_temporal.rt";
      "src/gpu_resident.rt";
      "src/selftest_temporal.rt"; "src/slice_quad.rt";
      "src/selftest_slice_quad.rt"; "src/selftest_emission.rt"; "src/selftest_fog_scene.rt";
      "src/gpu_main.rt"; "probe.ml"; "gpu_probe.ml" ]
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
  print_endline "probe ok: all numeric checks passed"
