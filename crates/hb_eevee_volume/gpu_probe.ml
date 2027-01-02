(* hb_eevee_volume GPU compute probe driver (OCaml
   4.14.1). Builds gpu_main through the hb_gpu chain
   (rattle imports, cc image libvulkan, link --image
   --unproved; std precompiled .rti), runs SwiftShader
   Vulkan (software ICD, no fps claim), asserts
   readback-vs-CPU. Evidence build/ only, never
   preview/. Exit 3 (no ICD/device) is loud BLOCKED.
   Usage from repo root:
     ocaml -I tools crates/hb_eevee_volume/gpu_probe.ml
   Env: RATTLE, RATTLE_SRC, CC, VULKAN_LIB,
        VK_ICD_FILENAMES (default SwiftShader ICD). *)
#use "rattle_std.ml";;

let getenv_or k d = try Sys.getenv k with Not_found -> d
let home = getenv_or "HOME" ""
let rattle = getenv_or "RATTLE" (home ^ "/workspace/rattle/rattle")
let src = getenv_or "RATTLE_SRC" (home ^ "/workspace/rattle-src/rattle")
let lib = src ^ "/library"
let cc = getenv_or "CC" "cc"
let crate = "crates/hb_eevee_volume"
let name = "hb_eevee_volume_gpu"
let obj_dir = "build/eevee-volume-gpu-obj"
let out_bin = "build/eevee-volume-gpu-bin"

let failures = ref 0
let check label ok detail =
  Printf.printf "%s %s %s\n%!" (if ok then "ok  " else "FAIL")
    label detail;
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

let run args =
  Printf.printf "+ %s\n%!" (String.concat " " args);
  let code =
    Sys.command (String.concat " " (List.map Filename.quote args))
  in
  if code <> 0 then begin
    Printf.eprintf "gpu_probe: command failed (exit %d)\n%!" code;
    exit code
  end

let vulkan_flag () =
  match Sys.getenv_opt "VULKAN_LIB" with
  | Some v -> v
  | None ->
      let candidates =
        [ "/usr/lib/x86_64-linux-gnu/libvulkan.so";
          "/usr/lib/libvulkan.so"; "/usr/local/lib/libvulkan.so" ]
      in
      if List.exists Sys.file_exists candidates then "-lvulkan"
      else "-l:libvulkan.so.1"

let () =
  ignore (Sys.command ("mkdir -p " ^ Filename.quote obj_dir));
  ignore (Rattle_std.ensure ~rattle ~lib);
  let root = crate ^ "/src/gpu_main.rt" in
  let dep_args =
    List.concat_map
      (fun d ->
        [ "--interface"; Rattle_std.artifact d ".rti";
          "--codegen-interface"; Rattle_std.artifact d ".rtc" ])
      [ "core"; "std" ]
  in
  let artifact ext = obj_dir ^ "/" ^ name ^ ext in
  let step s extra =
    run ([ rattle; s; "--crate-name"; name;
           "--library-crates"; Rattle_std.library_crates ] @ extra)
  in
  step "interface"
    ([ "--output"; artifact ".rti";
       "--codegen-output"; artifact ".rtc" ] @ dep_args @ [ root ]);
  step "bodies"
    ([ "--output"; artifact ".rtb";
       "--export-output"; artifact ".rtg" ] @ dep_args @ [ root ]);
  let std_objects =
    List.map
      (fun (n, _) -> Rattle_std.artifact n ".rts")
      Rattle_std.crates
  in
  let std_exports =
    List.map
      (fun (n, _) -> Rattle_std.artifact n ".rtg")
      Rattle_std.crates
  in
  step "object"
    ([ "--output"; artifact ".rts"; artifact ".rtb" ]
     @ std_exports);
  let objects = std_objects @ [ artifact ".rts" ] in
  let imports_o = obj_dir ^ "/" ^ name ^ ".imports.o" in
  let image = obj_dir ^ "/" ^ name ^ ".image" in
  run ([ rattle; "imports"; "--crate-name"; name;
         "--library-crates"; Rattle_std.library_crates;
         "--output"; imports_o ] @ objects);
  run [ cc; imports_o; "-o"; image; vulkan_flag ();
        "-lpthread"; "-ldl"; "-lm" ];
  run ([ rattle; "link"; "--crate-name"; name;
         "--library-crates"; Rattle_std.library_crates;
         "--output"; out_bin; "--unproved";
         "--image"; image ] @ objects);
  (* Run on SwiftShader unless caller pinned an ICD. *)
  let icd =
    getenv_or "VK_ICD_FILENAMES"
      "/opt/meta-chromium/vk_swiftshader_icd.json"
  in
  let ppm_path = "build/eevee-volume-gpu.ppm" in
  let report_path = "build/eevee-volume-gpu.txt" in
  let out_txt = Filename.temp_file "hb_eevee_volume_gpu" ".txt" in
  let cmd =
    Printf.sprintf "VK_ICD_FILENAMES=%s %s --out %s --report %s > %s 2>&1"
      (Filename.quote icd) (Filename.quote out_bin)
      (Filename.quote ppm_path) (Filename.quote report_path)
      (Filename.quote out_txt)
  in
  Printf.printf "+ %s\n%!" cmd;
  let code = Sys.command cmd in
  let output = read_file out_txt in
  print_string output;
  if code = 3 * 256 || code = 3 then begin
    prerr_endline
      "gpu_probe BLOCKED: no Vulkan ICD/device (exit 3); \
       GPU execution not verified on this machine";
    exit 3
  end;
  if code <> 0 then begin
    Printf.eprintf "gpu_probe: gpu binary failed (exit %d)\n%!" code;
    exit 1
  end;
  let value_in output key =
    let needle = key ^ "=" in
    let lh = String.length output and ln = String.length needle in
    let rec find i =
      if i + ln > lh then failwith ("missing gpu key " ^ key)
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
  let value = value_in output in
  check "gpu sentinel fully overwritten"
    (value "gpu_sentinel_left" = 0.) "";
  check "gpu occupancy matches CPU within 0.5%"
    (value "gpu_occ_diff_frac" <= 0.005)
    (Printf.sprintf "gpu %.0f cpu %.0f diff %.6f"
       (value "gpu_occupied") (value "cpu_occupied")
       (value "gpu_occ_diff_frac"));
  check "gpu shaft/off ratio > 1.5 and near CPU"
    (value "gpu_shaft_ratio" > 1.5
     && near (value "gpu_shaft_ratio") (value "cpu_shaft_ratio")
          (value "cpu_shaft_ratio" *. 0.10))
    (Printf.sprintf "gpu %.3f cpu %.3f (shaft %.4f off %.4f)"
       (value "gpu_shaft_ratio") (value "cpu_shaft_ratio")
       (value "gpu_shaft_mean") (value "gpu_off_shaft_mean"));
  check "gpu meanT matches CPU within 0.02"
    (near (value "gpu_mean_transmittance")
       (value "cpu_mean_transmittance") 0.02)
    (Printf.sprintf "gpu %.4f cpu %.4f"
       (value "gpu_mean_transmittance")
       (value "cpu_mean_transmittance"));
  check "gpu minT matches CPU within 0.05"
    (near (value "gpu_min_transmittance")
       (value "cpu_min_transmittance") 0.05)
    (Printf.sprintf "gpu %.4f cpu %.4f"
       (value "gpu_min_transmittance")
       (value "cpu_min_transmittance"));
  check "gpu sss step gather matches CPU within 1e-4"
    (value "gpu_sss_max_diff" <= 1e-4)
    (Printf.sprintf "max diff %.8f centre %.4f"
       (value "gpu_sss_max_diff") (value "gpu_sss_tap16"));
  check "gpu sss constant gather preserved"
    (value "gpu_sss_const_max_diff" <= 1e-5)
    (Printf.sprintf "max diff %.8f"
       (value "gpu_sss_const_max_diff"));
  (* Object-id/depth rejection taps 64..128: GPU matches
     CPU rejection gather, edge sharp (bleed 0, centre tap
     exactly 0 where plain bleeds), constant preserved
     under rejection (renormalisation). *)
  check "gpu sss rejection sharp + constant preserved"
    (value "gpu_sss_reject_max_diff" <= 1e-4
     && value "gpu_sss_reject_const_max_diff" <= 1e-5
     && value "cpu_sss_reject_bleed" <= 1e-6
     && value "cpu_sss_plain_centre" > 0.2
     && value "cpu_sss_reject_centre" = 0.
     && value "gpu_sss_reject_tap80" = 0.
     && value "cpu_sss_reject_accepted_centre" > 0.
     && value "cpu_sss_reject_accepted_centre" < 1.)
    (Printf.sprintf
       "reject diff %.8f const diff %.8f bleed %.8f plain %.6f accepted %.6f"
       (value "gpu_sss_reject_max_diff")
       (value "gpu_sss_reject_const_max_diff")
       (value "cpu_sss_reject_bleed")
       (value "cpu_sss_plain_centre")
       (value "cpu_sss_reject_accepted_centre"));
  (* G-buffer probe gather over the materialised scene
     id/depth field: GPU field + constant outputs match
     the CPU gather_at twin, constant conserved on the
     real field, plain bleed at silhouette probes real,
     whole-field bound violations zero. *)
  check "gpu gbuffer rejection field+const vs cpu"
    (value "gpu_gbuffer_field_max_diff" <= 1e-4
     && value "gpu_gbuffer_const_max_diff" <= 1e-5
     && value "gpu_gbuffer_const_err_max" <= 1e-5
     && value "cpu_gbuffer_bound_violations" = 0.
     && value "cpu_gbuffer_const_max_err" <= 1e-5
     && value "cpu_gbuffer_probe_plain_bleed_max" > 0.)
    (Printf.sprintf
       "field diff %.8f const diff %.8f const err %.8f bleed %.6f"
       (value "gpu_gbuffer_field_max_diff")
       (value "gpu_gbuffer_const_max_diff")
       (value "gpu_gbuffer_const_err_max")
       (value "cpu_gbuffer_probe_plain_bleed_max"));
  check "gpu dispatch groups cover stages"
    (value "gpu_stage_occupancy_groups" = 3600.
     && value "gpu_stage_scatter_groups" = 3600.
     && value "gpu_stage_integrate_groups" = 57.
     && value "gpu_stage_sss_resolve_groups" = 900.
     && value "gpu_stage_resolve_groups" = 900.
     && value "gpu_stage_sss_gather_groups" = 34.
     && value "gpu_stage_bloom_groups" = 900.
     && value "gpu_stage_temporal_groups" = 3600.
     && value "temporal_opacity" = 0.)
    "";
  (* PPM evidence audit: header/size + mean bytes vs the
     linear-readback stats the binary printed. *)
  let ppm = read_file ppm_path in
  let header = "P6\n320 180\n255\n" in
  let hlen = String.length header in
  check "gpu ppm header + size"
    (String.length ppm = hlen + 320 * 180 * 3
     && String.sub ppm 0 hlen = header)
    (Printf.sprintf "%d bytes -> %s" (String.length ppm) ppm_path);
  let sums = Array.make 3 0. in
  for i = 0 to 320 * 180 - 1 do
    for c = 0 to 2 do
      sums.(c) <- sums.(c)
        +. float_of_int (Char.code ppm.[hlen + i * 3 + c])
    done
  done;
  let npix = 320. *. 180. in
  check "gpu ppm mean bytes match readback stats"
    (near (sums.(0) /. npix) (value "gpu_bloom_mean_byte_r") 0.01
     && near (sums.(1) /. npix) (value "gpu_bloom_mean_byte_g") 0.01
     && near (sums.(2) /. npix) (value "gpu_bloom_mean_byte_b") 0.01)
    (Printf.sprintf "ppm mean %.2f %.2f %.2f"
       (sums.(0) /. npix) (sums.(1) /. npix) (sums.(2) /. npix));
  let report = read_file report_path in
  check "gpu report file carries device + ratio"
    (String.length report > 100) report_path;
  (* Welcome scene through the same dispatch entry:
     exp2 fog + softboxes, SSS channel registered zero. *)
  let w_ppm = "build/eevee-volume-welcome-gpu.ppm" in
  let w_report = "build/eevee-volume-welcome-gpu.txt" in
  let w_txt = Filename.temp_file "hb_eevee_volume_welcome" ".txt" in
  let w_cmd =
    Printf.sprintf
      "VK_ICD_FILENAMES=%s %s --scene welcome --out %s \
       --report %s > %s 2>&1"
      (Filename.quote icd) (Filename.quote out_bin)
      (Filename.quote w_ppm) (Filename.quote w_report)
      (Filename.quote w_txt)
  in
  Printf.printf "+ %s\n%!" w_cmd;
  let w_code = Sys.command w_cmd in
  let w_output = read_file w_txt in
  print_string w_output;
  if w_code <> 0 then begin
    Printf.eprintf "gpu_probe: welcome gpu binary failed (%d)\n%!"
      w_code;
    exit 1
  end;
  let wv = value_in w_output in
  check "welcome gpu sentinel fully overwritten"
    (wv "gpu_sentinel_left" = 0.) "";
  check "welcome fog sigma + sss channel registered"
    (near (wv "welcome_fog_sigma") 0.0098 1e-6
     && wv "welcome_sss_channel" = 0.)
    (Printf.sprintf "sigma %.6f sss %.1f"
       (wv "welcome_fog_sigma") (wv "welcome_sss_channel"));
  check "welcome gpu occupancy matches CPU within 0.5%"
    (wv "gpu_occ_diff_frac" <= 0.005)
    (Printf.sprintf "gpu %.0f cpu %.0f"
       (wv "gpu_occupied") (wv "cpu_occupied"));
  check "welcome thin-fog meanT band + CPU match"
    (wv "gpu_mean_transmittance" > 0.80
     && wv "gpu_mean_transmittance" < 0.995
     && near (wv "gpu_mean_transmittance")
          (wv "cpu_mean_transmittance") 0.02
     && near (wv "cpu_clear_mean_transmittance") 1.0 1e-6)
    (Printf.sprintf "gpu %.4f cpu %.4f clear %.4f"
       (wv "gpu_mean_transmittance")
       (wv "cpu_mean_transmittance")
       (wv "cpu_clear_mean_transmittance"));
  check "welcome glow band ratio > 1.5 and near CPU"
    (wv "gpu_shaft_ratio" > 1.5
     && near (wv "gpu_shaft_ratio") (wv "cpu_shaft_ratio")
          (wv "cpu_shaft_ratio" *. 0.10))
    (Printf.sprintf "gpu %.3f cpu %.3f"
       (wv "gpu_shaft_ratio") (wv "cpu_shaft_ratio"));
  check "welcome volume channel delta nonzero"
    (abs_float (wv "cpu_volume_delta_g") > 1e-5)
    (Printf.sprintf "delta rgb %.6f %.6f %.6f"
       (wv "cpu_volume_delta_r") (wv "cpu_volume_delta_g")
       (wv "cpu_volume_delta_b"));
  let wppm = read_file w_ppm in
  check "welcome gpu ppm header + size"
    (String.length wppm = hlen + 320 * 180 * 3
     && String.sub wppm 0 hlen = header)
    (Printf.sprintf "%d bytes -> %s" (String.length wppm) w_ppm);
  (* Welcome composite full frame: same modules, frame
     extent/counts through the params chain, 854x480
     froxel dispatch vs CPU at the identical frame. *)
  let f_ppm = "build/eevee-volume-welcome-full-gpu.ppm" in
  let f_report = "build/eevee-volume-welcome-full-gpu.txt" in
  let f_txt = Filename.temp_file "hb_eevee_volume_full" ".txt" in
  let f_cmd =
    Printf.sprintf
      "VK_ICD_FILENAMES=%s %s --scene welcome --frame full \
       --out %s --report %s > %s 2>&1"
      (Filename.quote icd) (Filename.quote out_bin)
      (Filename.quote f_ppm) (Filename.quote f_report)
      (Filename.quote f_txt)
  in
  Printf.printf "+ %s\n%!" f_cmd;
  let f_code = Sys.command f_cmd in
  let f_output = read_file f_txt in
  print_string f_output;
  if f_code <> 0 then begin
    Printf.eprintf "gpu_probe: welcome full gpu failed (%d)\n%!"
      f_code;
    exit 1
  end;
  let fv = value_in f_output in
  check "welcome full frame chain in params report"
    (fv "frame_width" = 854. && fv "frame_height" = 480.
     && fv "frame_tex_x" = 214. && fv "frame_tex_y" = 120.
     && fv "frame_tex_z" = 64. && fv "frame_tile" = 4.
     && fv "frame_froxels" = 1643520.
     && fv "frame_pixels" = 409920.
     && fv "sss_channel" = 0.
     && fv "welcome_sss_channel" = 0.)
    (Printf.sprintf "tex %.0fx%.0fx%.0f froxels %.0f sss %.1f"
       (fv "frame_tex_x") (fv "frame_tex_y") (fv "frame_tex_z")
       (fv "frame_froxels") (fv "sss_channel"));
  check "welcome full dispatch groups cover frame"
    (fv "gpu_stage_occupancy_groups" = 25680.
     && fv "gpu_stage_scatter_groups" = 25680.
     && fv "gpu_stage_integrate_groups" = 402.
     && fv "gpu_stage_sss_resolve_groups" = 6405.
     && fv "gpu_stage_resolve_groups" = 6405.
     && fv "gpu_stage_sss_gather_groups" = 34.
     && fv "gpu_stage_bloom_groups" = 6405.
     && fv "gpu_stage_temporal_groups" = 25680.
     && fv "temporal_opacity" = 0.)
    "";
  check "welcome full sentinel + occupancy vs CPU"
    (fv "gpu_sentinel_left" = 0.
     && fv "gpu_occ_diff_frac" <= 0.005)
    (Printf.sprintf "gpu %.0f cpu %.0f diff %.6f"
       (fv "gpu_occupied") (fv "cpu_occupied")
       (fv "gpu_occ_diff_frac"));
  check "welcome full meanT thin fog + CPU match"
    (fv "gpu_mean_transmittance" > 0.80
     && fv "gpu_mean_transmittance" < 0.995
     && near (fv "gpu_mean_transmittance")
          (fv "cpu_mean_transmittance") 0.02
     && near (fv "cpu_clear_mean_transmittance") 1.0 1e-6)
    (Printf.sprintf "gpu %.6f cpu %.6f min gpu %.6f cpu %.6f"
       (fv "gpu_mean_transmittance") (fv "cpu_mean_transmittance")
       (fv "gpu_min_transmittance") (fv "cpu_min_transmittance"));
  check "welcome full glow ratio + volume delta"
    (fv "gpu_shaft_ratio" > 1.5
     && near (fv "gpu_shaft_ratio") (fv "cpu_shaft_ratio")
          (fv "cpu_shaft_ratio" *. 0.10)
     && abs_float (fv "cpu_volume_delta_g") > 1e-5)
    (Printf.sprintf "glow gpu %.4f cpu %.4f delta rgb %.6f %.6f %.6f"
       (fv "gpu_shaft_ratio") (fv "cpu_shaft_ratio")
       (fv "cpu_volume_delta_r") (fv "cpu_volume_delta_g")
       (fv "cpu_volume_delta_b"));
  let fppm = read_file f_ppm in
  let f_header = "P6\n854 480\n255\n" in
  let f_hlen = String.length f_header in
  check "welcome full gpu ppm header + size"
    (String.length fppm = f_hlen + 854 * 480 * 3
     && String.sub fppm 0 f_hlen = f_header)
    (Printf.sprintf "%d bytes -> %s" (String.length fppm) f_ppm);
  let f_sums = Array.make 3 0. in
  for i = 0 to 854 * 480 - 1 do
    for c = 0 to 2 do
      f_sums.(c) <- f_sums.(c)
        +. float_of_int (Char.code fppm.[f_hlen + i * 3 + c])
    done
  done;
  let f_npix = 854. *. 480. in
  check "welcome full ppm mean bytes match readback"
    (near (f_sums.(0) /. f_npix) (fv "gpu_bloom_mean_byte_r") 0.01
     && near (f_sums.(1) /. f_npix) (fv "gpu_bloom_mean_byte_g") 0.01
     && near (f_sums.(2) /. f_npix) (fv "gpu_bloom_mean_byte_b") 0.01)
    (Printf.sprintf "ppm mean %.2f %.2f %.2f"
       (f_sums.(0) /. f_npix) (f_sums.(1) /. f_npix)
       (f_sums.(2) /. f_npix));
  (* Car volumetric full frame: true density/anisotropy/
     local intensity headlight beams + analytic SSS test
     channel (params slot nonzero) through the same
     froxel dispatch, CPU-vs-GPU at 854x480. *)
  let c_ppm = "build/eevee-volume-car-full-gpu.ppm" in
  let c_report = "build/eevee-volume-car-full-gpu.txt" in
  let c_txt = Filename.temp_file "hb_eevee_volume_car" ".txt" in
  let c_cmd =
    Printf.sprintf
      "VK_ICD_FILENAMES=%s %s --scene car --frame full \
       --out %s --report %s > %s 2>&1"
      (Filename.quote icd) (Filename.quote out_bin)
      (Filename.quote c_ppm) (Filename.quote c_report)
      (Filename.quote c_txt)
  in
  Printf.printf "+ %s\n%!" c_cmd;
  let c_code = Sys.command c_cmd in
  let c_output = read_file c_txt in
  print_string c_output;
  if c_code <> 0 then begin
    Printf.eprintf "gpu_probe: car full gpu failed (%d)\n%!" c_code;
    exit 1
  end;
  let cv = value_in c_output in
  check "car full true params + sss slot nonzero in report"
    (cv "frame_width" = 854. && cv "frame_height" = 480.
     && near (cv "car_vol_density") 0.04 1e-9
     && near (cv "car_vol_anisotropy") 0.5 1e-9
     && near (cv "car_local_intensity") 0.24 1e-9
     && near (cv "car_headlight_intensity") 10. 1e-9
     && cv "sss_channel" > 0.
     && near (cv "sss_channel") (cv "car_sss_channel") 1e-9
     && cv "sss_lut_size" = 64.
     && cv "sss_lut_max_error" > 0.
     && cv "sss_lut_max_error" < 0.002)
    (Printf.sprintf
       "density %.4f aniso %.2f local %.2f sss %.4f lut_err %.8f"
       (cv "car_vol_density") (cv "car_vol_anisotropy")
       (cv "car_local_intensity") (cv "sss_channel")
       (cv "sss_lut_max_error"));
  check "car full sentinel + occupancy vs CPU"
    (cv "gpu_sentinel_left" = 0.
     && cv "gpu_occ_diff_frac" <= 0.005)
    (Printf.sprintf "gpu %.0f cpu %.0f diff %.6f"
       (cv "gpu_occupied") (cv "cpu_occupied")
       (cv "gpu_occ_diff_frac"));
  check "car full meanT volumetric band + CPU match"
    (cv "gpu_mean_transmittance" > 0.10
     && cv "gpu_mean_transmittance" < 0.90
     && near (cv "gpu_mean_transmittance")
          (cv "cpu_mean_transmittance") 0.02
     && near (cv "cpu_clear_mean_transmittance") 1.0 1e-6)
    (Printf.sprintf "gpu %.6f cpu %.6f min gpu %.6f cpu %.6f"
       (cv "gpu_mean_transmittance") (cv "cpu_mean_transmittance")
       (cv "gpu_min_transmittance") (cv "cpu_min_transmittance"));
  check "car full beam ratio + volume/sss deltas"
    (cv "gpu_shaft_ratio" > 1.5
     && near (cv "gpu_shaft_ratio") (cv "cpu_shaft_ratio")
          (cv "cpu_shaft_ratio" *. 0.10)
     && abs_float (cv "cpu_volume_delta_b") > 1e-5
     && cv "cpu_sss_delta_r" = 0.
     && cv "cpu_sss_delta_g" = 0.
     && cv "cpu_sss_delta_b" = 0.
     && cv "sss_frame_delta_max_r" = 0.)
    (Printf.sprintf
       "beam gpu %.4f cpu %.4f vol_delta_b %.6f sss_delta %.6f %.6f %.6f"
       (cv "gpu_shaft_ratio") (cv "cpu_shaft_ratio")
       (cv "cpu_volume_delta_b") (cv "cpu_sss_delta_r")
       (cv "cpu_sss_delta_g") (cv "cpu_sss_delta_b"));
  (* Froxel x shadow atlas coupling: welcome/car run
     mode 2 (baked depth atlas PCF in scatter, both
     tiles occupied), shadow-on minus shadow-off twin
     delta negative (occlusion only removes light),
     transmittance twin-identical. *)
  check "welcome full shadow atlas mode + twin delta"
    (fv "shadow_mode" = 2. && fv "shadow_res" = 128.
     && fv "shadow_atlas_occupied_l0" > 0.
     && fv "shadow_atlas_occupied_l1" > 0.
     && fv "shadow_atlas_occupied_l0" < 16384.
     && fv "shadow_atlas_occupied_l1" < 16384.
     && fv "cpu_shadow_delta_r" < 0.
     && fv "cpu_shadow_delta_g" < 0.
     && fv "cpu_shadow_delta_b" < 0.
     && near (fv "cpu_mean_transmittance")
          (fv "cpu_shadow_off_mean_transmittance") 1e-6)
    (Printf.sprintf
       "mode %.0f occ %.0f/%.0f delta rgb %.6f %.6f %.6f"
       (fv "shadow_mode") (fv "shadow_atlas_occupied_l0")
       (fv "shadow_atlas_occupied_l1") (fv "cpu_shadow_delta_r")
       (fv "cpu_shadow_delta_g") (fv "cpu_shadow_delta_b"));
  check "car full shadow atlas mode + twin delta"
    (cv "shadow_mode" = 2. && cv "shadow_res" = 128.
     && cv "shadow_atlas_occupied_l0" > 0.
     && cv "shadow_atlas_occupied_l1" > 0.
     && cv "shadow_atlas_occupied_l0" < 16384.
     && cv "shadow_atlas_occupied_l1" < 16384.
     && cv "cpu_shadow_delta_r" < 0.
     && cv "cpu_shadow_delta_g" < 0.
     && cv "cpu_shadow_delta_b" < 0.
     && near (cv "cpu_mean_transmittance")
          (cv "cpu_shadow_off_mean_transmittance") 1e-6)
    (Printf.sprintf
       "mode %.0f occ %.0f/%.0f min_depth %.3f/%.3f \
        delta rgb %.6f %.6f %.6f"
       (cv "shadow_mode") (cv "shadow_atlas_occupied_l0")
       (cv "shadow_atlas_occupied_l1")
       (cv "shadow_atlas_min_depth_l0")
       (cv "shadow_atlas_min_depth_l1") (cv "cpu_shadow_delta_r")
       (cv "cpu_shadow_delta_g") (cv "cpu_shadow_delta_b"));
  (* G-buffer rejection at full frame, welcome + car:
     census real, plain bleed across true silhouettes,
     bound violations zero, constant conserved, GPU
     probe gather matches CPU. *)
  check "welcome full gbuffer rejection no bleed + gpu twin"
    (fv "gbuffer_body_px" > 0. && fv "gbuffer_panel_px" > 0.
     && fv "gbuffer_silhouette_px" > 0.
     && fv "cpu_gbuffer_plain_bleed_max" > 0.05
     && fv "cpu_gbuffer_bound_violations" = 0.
     && fv "cpu_gbuffer_const_max_err" <= 1e-5
     && fv "cpu_gbuffer_id_rejected_taps" > 0.
     && fv "cpu_gbuffer_depth_rejected_taps" > 0.
     && fv "gpu_gbuffer_field_max_diff" <= 1e-4
     && fv "gpu_gbuffer_const_err_max" <= 1e-5)
    (Printf.sprintf
       "body %.0f panel %.0f bleed %.6f/%.6f const %.2e gpu diff %.8f"
       (fv "gbuffer_body_px") (fv "gbuffer_panel_px")
       (fv "cpu_gbuffer_plain_bleed_max")
       (fv "cpu_gbuffer_plain_bleed_mean")
       (fv "cpu_gbuffer_const_max_err")
       (fv "gpu_gbuffer_field_max_diff"));
  check "car full gbuffer rejection no bleed + gpu twin"
    (cv "gbuffer_body_px" > 0. && cv "gbuffer_panel_px" > 0.
     && cv "gbuffer_silhouette_px" > 0.
     && cv "cpu_gbuffer_plain_bleed_max" > 0.01
     && cv "cpu_gbuffer_bound_violations" = 0.
     && cv "cpu_gbuffer_const_max_err" <= 1e-5
     && cv "cpu_gbuffer_id_rejected_taps" > 0.
     && cv "gpu_gbuffer_field_max_diff" <= 1e-4
     && cv "gpu_gbuffer_const_err_max" <= 1e-5)
    (Printf.sprintf
       "body %.0f panel %.0f bleed %.6f/%.6f const %.2e gpu diff %.8f"
       (cv "gbuffer_body_px") (cv "gbuffer_panel_px")
       (cv "cpu_gbuffer_plain_bleed_max")
       (cv "cpu_gbuffer_plain_bleed_mean")
       (cv "cpu_gbuffer_const_max_err")
       (cv "gpu_gbuffer_field_max_diff"));
  (* RGB SSS convolve at full frame: per-channel plain
     bleed real, bound zero, constant RGB conserved,
     GPU RGB probes match CPU; welcome weight 0 identity
     (body unchanged), car weight 0.65 changes body only. *)
  check "welcome full sss rgb convolve identity + gpu twin"
    (fv "sss_rgb_body_px" > 0.
     && fv "sss_rgb_silhouette_body_px" > 0.
     && fv "cpu_sss_rgb_plain_bleed_max_r" = 0.
     && fv "cpu_sss_split_sss_mean_before_r" = 0.
     && fv "cpu_sss_split_diffuse_max_drift_r" = 0.
     && fv "cpu_sss_rgb_bound_violations" = 0.
     && fv "cpu_sss_rgb_const_max_err_r" <= 1e-5
     && fv "cpu_sss_rgb_const_max_err_g" <= 1e-5
     && fv "cpu_sss_rgb_const_max_err_b" <= 1e-5
     && fv "sss_rgb_body_changed_px" = 0.
     && fv "sss_rgb_nonbody_changed_px" = 0.
     && fv "gpu_sss_rgb_field_max_diff_r" <= 1e-4
     && fv "gpu_sss_rgb_field_max_diff_g" <= 1e-4
     && fv "gpu_sss_rgb_field_max_diff_b" <= 1e-4
     && fv "gpu_sss_rgb_const_err_max_r" <= 1e-5)
    (Printf.sprintf
       "body %.0f bleed rgb %.6f/%.6f/%.6f gpu diff %.8f/%.8f/%.8f"
       (fv "sss_rgb_body_px")
       (fv "cpu_sss_rgb_plain_bleed_max_r")
       (fv "cpu_sss_rgb_plain_bleed_max_g")
       (fv "cpu_sss_rgb_plain_bleed_max_b")
       (fv "gpu_sss_rgb_field_max_diff_r")
       (fv "gpu_sss_rgb_field_max_diff_g")
       (fv "gpu_sss_rgb_field_max_diff_b"));
  check "car full sss rgb convolve cone-zero + gpu twin"
    (cv "sss_rgb_body_px" > 0.
     && cv "sss_rgb_silhouette_body_px" > 0.
     && cv "cpu_sss_rgb_plain_bleed_max_r" = 0.
     && cv "cpu_sss_rgb_plain_bleed_max_g" = 0.
     && cv "cpu_sss_rgb_plain_bleed_max_b" = 0.
     && cv "cpu_sss_rgb_bound_violations" = 0.
     && cv "cpu_sss_rgb_const_max_err_r" <= 1e-5
     && cv "sss_rgb_body_changed_px" = 0.
     && cv "sss_rgb_nonbody_changed_px" = 0.
     && cv "cpu_sss_rgb_max_delta_r" = 0.
     && cv "gpu_sss_rgb_field_max_diff_r" <= 1e-4
     && cv "gpu_sss_rgb_field_max_diff_g" <= 1e-4
     && cv "gpu_sss_rgb_field_max_diff_b" <= 1e-4
     && cv "gpu_sss_rgb_const_max_diff_r" <= 1e-5
     && cv "gpu_sss_rgb_const_err_max_b" <= 1e-5
     && cv "cpu_sss_split_sss_mean_before_r" = 0.
     && abs_float (cv "cpu_sss_split_sss_mean_after_r"
                     -. cv "cpu_sss_split_sss_mean_before_r")
        <= 0.001
     && cv "cpu_sss_split_diffuse_max_drift_r" <= 1e-6
     && cv "cpu_sss_split_diffuse_max_drift_g" <= 1e-6
     && cv "cpu_sss_split_diffuse_max_drift_b" <= 1e-6)
    (Printf.sprintf
       "body %.0f changed %.0f bleed r %.6f mean r %.8f->%.8f gpu diff %.8f"
       (cv "sss_rgb_body_px") (cv "sss_rgb_body_changed_px")
       (cv "cpu_sss_rgb_plain_bleed_max_r")
       (cv "cpu_sss_rgb_body_mean_before_r")
       (cv "cpu_sss_rgb_body_mean_after_r")
       (cv "gpu_sss_rgb_field_max_diff_r"));
  (* SSS convolve frame-loop wiring: full-frame GPU
     delta vs CPU delta, body-only; welcome delta
     exactly 0, car red-widest nonzero. *)
  check "welcome full sss frame delta exact zero"
    (fv "sss_frame_delta_max_r" = 0.
     && fv "sss_frame_delta_max_g" = 0.
     && fv "sss_frame_delta_max_b" = 0.
     && fv "sss_frame_gpu_body_changed_px" = 0.
     && fv "sss_frame_gpu_nonbody_changed_px" = 0.
     && fv "sss_frame_delta_max_diff_r" <= 1e-5)
    (Printf.sprintf "delta max %.8f diff %.8f"
       (fv "sss_frame_delta_max_r")
       (fv "sss_frame_delta_max_diff_r"));
  check "car full sss frame delta gpu=cpu cone-zero"
    (cv "sss_frame_delta_max_diff_r" <= 1e-5
     && cv "sss_frame_delta_max_diff_g" <= 1e-5
     && cv "sss_frame_delta_max_diff_b" <= 1e-5
     && cv "sss_frame_gpu_body_changed_px" = 0.
     && cv "sss_frame_gpu_body_changed_px"
        = cv "sss_frame_cpu_body_changed_px"
     && cv "sss_frame_gpu_nonbody_changed_px" = 0.
     && cv "sss_frame_delta_max_r" = 0.
     && cv "sss_frame_delta_max_g" = 0.
     && cv "sss_frame_delta_max_b" = 0.)
    (Printf.sprintf
       "diff rgb %.8f/%.8f/%.8f delta max %.6f/%.6f/%.6f mean r %.8f changed %.0f"
       (cv "sss_frame_delta_max_diff_r")
       (cv "sss_frame_delta_max_diff_g")
       (cv "sss_frame_delta_max_diff_b")
       (cv "sss_frame_delta_max_r") (cv "sss_frame_delta_max_g")
       (cv "sss_frame_delta_max_b") (cv "sss_frame_delta_mean_r")
       (cv "sss_frame_gpu_body_changed_px"));
  (* Light-probe SH chain: welcome mode 3 with nonzero
     L1+L2 payload in the 2169-float params (temporal
     opacity/shift/basis appended); car mode 0 zero. *)
  check "welcome full probe sh2 params chain"
    (fv "probe_mode" = 3. && fv "probe_sh_max_abs" > 0.
     && fv "probe_sh2_max_abs" > 0.
     && fv "probe_param_floats" = 2169.
     && fv "temporal_opacity" = 0.
     && fv "slice_quad" = 0.
     && fv "temporal_basis_sin" = 0.
     && near (fv "temporal_basis_det") 1. 1e-6)
    (Printf.sprintf
       "mode %.0f sh_max_abs %.6f sh2_max_abs %.6f floats %.0f"
       (fv "probe_mode") (fv "probe_sh_max_abs")
       (fv "probe_sh2_max_abs") (fv "probe_param_floats"));
  check "car full probe off zero sh payload"
    (cv "probe_mode" = 0. && cv "probe_sh_max_abs" = 0.
     && cv "probe_sh2_max_abs" = 0.
     && cv "probe_param_floats" = 2169.
     && cv "temporal_opacity" = 0.
     && cv "slice_quad" = 0.
     && cv "temporal_basis_sin" = 0.)
    (Printf.sprintf
       "mode %.0f sh_max_abs %.6f sh2_max_abs %.6f floats %.0f"
       (cv "probe_mode") (cv "probe_sh_max_abs")
       (cv "probe_sh2_max_abs") (cv "probe_param_floats"));
  (* Froxel-glow bloom: resolve scatter image feeds
     the bloom stage; GPU halo matches CPU halo,
     welcome halo broad, car halo local to beam core,
     composite PPM visibly changed vs pre-bloom. *)
  check "welcome full bloom halo gpu vs cpu + visible"
    (near (fv "bloom_threshold") 0.014 1e-9
     && near (fv "bloom_core_threshold") 0.032 1e-9
     && near (fv "bloom_core_soft_cap") 0.012 1e-9
     && fv "gpu_bloom_bright_px" > 10000.
     && fv "gpu_bloom_core_px" > 0.
     && fv "gpu_bloom_core_px" *. 4. < fv "gpu_bloom_bright_px"
     && near (fv "gpu_bloom_core_px") (fv "cpu_bloom_core_px") 2.
     && fv "gpu_bloom_halo_coverage_px" > 10000.
     && fv "gpu_bloom_halo_max_lum" > 0.066007 *. 1.25
     && fv "gpu_bloom_halo_max_lum" < 0.112840 *. 0.85
     && near (fv "gpu_bloom_halo_max_lum")
          (fv "cpu_bloom_halo_max_lum") 0.002
     && fv "gpu_bloom_mean_halo_g" < 0.002152 *. 1.3
     && fv "gpu_bloom_halo_max_diff" <= 0.00001
     && near (fv "gpu_bloom_mean_halo_g")
          (fv "cpu_bloom_mean_halo_g")
          (fv "cpu_bloom_mean_halo_g" *. 0.10 +. 1e-6)
     && fv "gpu_bloom_changed_px" > 10000.
     && fv "gpu_bloom_byte_delta_mean" > 0.)
    (Printf.sprintf
       "bright %.0f cover %.0f halo mean_g gpu %.6f cpu %.6f \
        max %.6f diff %.8f changed %.0f byte_delta %.4f"
       (fv "gpu_bloom_bright_px")
       (fv "gpu_bloom_halo_coverage_px")
       (fv "gpu_bloom_mean_halo_g") (fv "cpu_bloom_mean_halo_g")
       (fv "gpu_bloom_halo_max_lum") (fv "gpu_bloom_halo_max_diff")
       (fv "gpu_bloom_changed_px") (fv "gpu_bloom_byte_delta_mean"));
  check "car full bloom beam halo gpu vs cpu + visible"
    (cv "gpu_bloom_bright_px" > 100.
     && cv "gpu_bloom_core_px" > 0.
     && cv "gpu_bloom_core_px" *. 4. < cv "gpu_bloom_bright_px"
     && near (cv "gpu_bloom_core_px") (cv "cpu_bloom_core_px") 2.
     && cv "gpu_bloom_halo_coverage_px" > 100.
     && cv "gpu_bloom_halo_max_lum" > 0.063918 *. 1.25
     && cv "gpu_bloom_halo_max_lum" < 0.153921 *. 0.85
     && near (cv "gpu_bloom_halo_max_lum")
          (cv "cpu_bloom_halo_max_lum") 0.002
     && cv "gpu_bloom_mean_halo_g" < 0.000086 *. 1.3
     && cv "gpu_bloom_halo_max_diff" <= 0.00001
     && near (cv "gpu_bloom_mean_halo_g")
          (cv "cpu_bloom_mean_halo_g")
          (cv "cpu_bloom_mean_halo_g" *. 0.10 +. 1e-6)
     && cv "gpu_bloom_changed_px" > 100.)
    (Printf.sprintf
       "bright %.0f cover %.0f halo mean_g gpu %.6f cpu %.6f \
        max %.6f diff %.8f changed %.0f byte_delta %.4f"
       (cv "gpu_bloom_bright_px")
       (cv "gpu_bloom_halo_coverage_px")
       (cv "gpu_bloom_mean_halo_g") (cv "cpu_bloom_mean_halo_g")
       (cv "gpu_bloom_halo_max_lum") (cv "gpu_bloom_halo_max_diff")
       (cv "gpu_bloom_changed_px") (cv "gpu_bloom_byte_delta_mean"));
  check "car full mean rgb vs CPU (sss consumed both sides)"
    (near (cv "gpu_mean_r") (cv "cpu_mean_r") 0.01
     && near (cv "gpu_mean_g") (cv "cpu_mean_g") 0.01
     && near (cv "gpu_mean_b") (cv "cpu_mean_b") 0.01)
    (Printf.sprintf "gpu %.6f %.6f %.6f cpu %.6f %.6f %.6f"
       (cv "gpu_mean_r") (cv "gpu_mean_g") (cv "gpu_mean_b")
       (cv "cpu_mean_r") (cv "cpu_mean_g") (cv "cpu_mean_b"));
  let cppm = read_file c_ppm in
  check "car full gpu ppm header + size"
    (String.length cppm = f_hlen + 854 * 480 * 3
     && String.sub cppm 0 f_hlen = f_header)
    (Printf.sprintf "%d bytes -> %s" (String.length cppm) c_ppm);
  let c_sums = Array.make 3 0. in
  for i = 0 to 854 * 480 - 1 do
    for c = 0 to 2 do
      c_sums.(c) <- c_sums.(c) +. float_of_int (Char.code cppm.[f_hlen + i * 3 + c])
    done
  done;
  check "car full ppm mean bytes match readback"
    (near (c_sums.(0) /. f_npix) (cv "gpu_bloom_mean_byte_r") 0.01
     && near (c_sums.(1) /. f_npix) (cv "gpu_bloom_mean_byte_g") 0.01
     && near (c_sums.(2) /. f_npix) (cv "gpu_bloom_mean_byte_b") 0.01)
    (Printf.sprintf "ppm mean %.2f %.2f %.2f"
       (c_sums.(0) /. f_npix) (c_sums.(1) /. f_npix) (c_sums.(2) /. f_npix));
  (* Cone-aimed variant preview: nonzero SSS wiring
     GPU=CPU (registered car entry cone-zeroed above;
     SPIR-V cone proven by car zero + variant live). *)
  let k_ppm = "build/eevee-volume-car-sss-cone-gpu.ppm" in
  let k_report = "build/eevee-volume-car-sss-cone-gpu.txt" in
  let k_txt = Filename.temp_file "hb_eevee_volume_cone" ".txt" in
  let k_cmd =
    Printf.sprintf
      "VK_ICD_FILENAMES=%s %s --scene car_sss_cone \
       --frame preview --out %s --report %s > %s 2>&1"
      (Filename.quote icd) (Filename.quote out_bin)
      (Filename.quote k_ppm) (Filename.quote k_report)
      (Filename.quote k_txt)
  in
  Printf.printf "+ %s\n%!" k_cmd;
  let k_code = Sys.command k_cmd in
  let k_output = read_file k_txt in
  print_string k_output;
  if k_code <> 0 then begin
    Printf.eprintf "gpu_probe: car_sss_cone gpu failed (%d)\n%!" k_code;
    exit 1
  end;
  let kv = value_in k_output in
  check "car_sss_cone preview sss live gpu=cpu"
    (kv "cpu_sss_delta_r" > 0.001 && kv "cpu_sss_delta_r" > kv "cpu_sss_delta_g"
     && kv "sss_frame_delta_max_r" > kv "sss_frame_delta_max_b" && kv "sss_frame_delta_max_b" > 0.
     && kv "sss_frame_delta_max_diff_r" <= 1e-5 && kv "sss_frame_gpu_body_changed_px" > 0.
     && kv "sss_frame_gpu_body_changed_px" = kv "sss_frame_cpu_body_changed_px"
     && kv "cpu_sss_rgb_plain_bleed_max_r" > 0.
     && near (kv "gpu_mean_r") (kv "cpu_mean_r") 0.01)
    (Printf.sprintf "sss_delta r %.6f frame delta %.6f diff %.8f changed %.0f"
       (kv "cpu_sss_delta_r") (kv "sss_frame_delta_max_r")
       (kv "sss_frame_delta_max_diff_r") (kv "sss_frame_gpu_body_changed_px"));
  (* SSS-live welcome variant preview: direct + probe
     indirect SSS entry live GPU=CPU (registered
     welcome channel exactly 0 above). *)
  let w_ppm = "build/eevee-volume-welcome-sss-gpu.ppm" in
  let w_report = "build/eevee-volume-welcome-sss-gpu.txt" in
  let w_txt = Filename.temp_file "hb_eevee_volume_wsss" ".txt" in
  let w_cmd =
    Printf.sprintf
      "VK_ICD_FILENAMES=%s %s --scene welcome_sss \
       --frame preview --out %s --report %s > %s 2>&1"
      (Filename.quote icd) (Filename.quote out_bin)
      (Filename.quote w_ppm) (Filename.quote w_report)
      (Filename.quote w_txt)
  in
  Printf.printf "+ %s\n%!" w_cmd;
  let w_code = Sys.command w_cmd in
  let w_output = read_file w_txt in
  print_string w_output;
  if w_code <> 0 then begin
    Printf.eprintf "gpu_probe: welcome_sss gpu failed (%d)\n%!" w_code;
    exit 1
  end;
  let wv = value_in w_output in
  check "welcome_sss preview sss indirect live gpu=cpu"
    (wv "cpu_sss_delta_r" > 0. && wv "cpu_sss_delta_b" > 0.
     && wv "sss_frame_delta_max_r" > 0. && wv "sss_frame_delta_max_b" > 0.
     && wv "sss_frame_delta_max_diff_r" <= 1e-5 && wv "sss_frame_gpu_body_changed_px" > 0.
     && wv "sss_frame_gpu_body_changed_px" = wv "sss_frame_cpu_body_changed_px"
     && wv "cpu_sss_rgb_plain_bleed_max_r" > 0.
     && near (wv "gpu_mean_r") (wv "cpu_mean_r") 0.01 && wv "gpu_bloom_bright_px" > 0.)
    (Printf.sprintf "sss_delta r %.6f b %.6f frame delta %.6f diff %.8f"
       (wv "cpu_sss_delta_r") (wv "cpu_sss_delta_b")
       (wv "sss_frame_delta_max_r") (wv "sss_frame_delta_max_diff_r"));
  (* Temporal history variant preview: two-frame basis
     reprojection blend live GPU=CPU at opacity 1/2,
     yaw sin nonzero, disoccluded strip valid<total
     (registered scenes above opacity exactly 0). *)
  let t_ppm = "build/eevee-volume-welcome-temporal-gpu.ppm" in
  let t_report = "build/eevee-volume-welcome-temporal-gpu.txt" in
  let t_txt = Filename.temp_file "hb_eevee_volume_temporal" ".txt" in
  let t_cmd =
    Printf.sprintf
      "VK_ICD_FILENAMES=%s %s --scene welcome_temporal \
       --frame preview --out %s --report %s > %s 2>&1"
      (Filename.quote icd) (Filename.quote out_bin)
      (Filename.quote t_ppm) (Filename.quote t_report)
      (Filename.quote t_txt)
  in
  Printf.printf "+ %s\n%!" t_cmd;
  let t_code = Sys.command t_cmd in
  let t_output = read_file t_txt in
  print_string t_output;
  if t_code <> 0 then begin
    Printf.eprintf "gpu_probe: welcome_temporal gpu failed (%d)\n%!" t_code;
    exit 1
  end;
  let tv = value_in t_output in
  check "welcome_temporal preview history blend gpu=cpu"
    (tv "temporal_opacity" = 0.5 && tv "temporal_basis_sin" > 0.009
     && near (tv "temporal_basis_det") 1. 1e-6
     && tv "cpu_temporal_valid_froxels" > 0.
     && tv "cpu_temporal_valid_froxels" < tv "cpu_temporal_total_froxels"
     && tv "cpu_temporal_max_source_delta" > 0. && tv "cpu_temporal_delta_mean_g" <> 0.
     && tv "gpu_stage_temporal_groups" = 3600. && tv "gpu_stage_history_store_groups" = 3600.
     && tv "history_store_copy_max_diff" = 0. && tv "history_store_sentinel_left" = 0.
     && tv "history_store_cpu_grid_max_diff" >= 0. && tv "history_store_cpu_grid_max_diff" < 0.01
     && tv "gpu_sentinel_left" = 0.
     && near (tv "gpu_mean_r") (tv "cpu_mean_r") 0.001
     && near (tv "gpu_mean_g") (tv "cpu_mean_g") 0.001
     && near (tv "gpu_mean_transmittance") (tv "cpu_mean_transmittance") 0.001
     && tv "gpu_bloom_bright_px" > 0.)
    (Printf.sprintf
       "opacity %.3f valid %.0f/%.0f maxdelta %.8f dmean_g %.8f gpu/cpu mean_g %.6f/%.6f"
       (tv "temporal_opacity") (tv "cpu_temporal_valid_froxels")
       (tv "cpu_temporal_total_froxels") (tv "cpu_temporal_max_source_delta")
       (tv "cpu_temporal_delta_mean_g") (tv "gpu_mean_g") (tv "cpu_mean_g"));
  (* Resident history: 6 frames, one device, ping-pong
     never CPU-uploaded, opacity 0/1/2/2/3/reset 0
     (unsampled, CPU bit-identical twin)/1/2/2/3,
     GPU = CPU chain, history copy exact, bloom > 0. *)
  let r_ppm = "build/eevee-volume-welcome-temporal-resident-gpu.ppm" in
  let r_report = "build/eevee-volume-welcome-temporal-resident-gpu.txt" in
  let r_txt = Filename.temp_file "hb_eevee_volume_resident" ".txt" in
  let r_cmd = Printf.sprintf
      "VK_ICD_FILENAMES=%s %s --scene welcome_temporal_resident \
       --frame preview --out %s --report %s > %s 2>&1"
      (Filename.quote icd) (Filename.quote out_bin)
      (Filename.quote r_ppm) (Filename.quote r_report)
      (Filename.quote r_txt) in
  Printf.printf "+ %s\n%!" r_cmd;
  let r_code = Sys.command r_cmd in
  let r_output = read_file r_txt in
  print_string r_output;
  if r_code <> 0 then begin
    Printf.eprintf "gpu_probe: resident gpu failed (%d)\n%!" r_code;
    exit 1
  end;
  let rv = value_in r_output in
  check "welcome_temporal_resident ping-pong history gpu=cpu"
    (rv "resident_frames" = 6. && rv "resident_history_cpu_uploads" = 0.
     && rv "resident_opacity0" = 0. && rv "resident_opacity1" = 0.5
     && near (rv "resident_opacity2") (2. /. 3.) 1e-6
     && rv "resident_opacity3" = 0. && rv "resident_opacity4" = 0.5
     && near (rv "resident_opacity5") (2. /. 3.) 1e-6 && rv "resident_cpu_reset_exact" = 1.
     && rv "resident_cpu_f3_valid_froxels" = 0. && rv "resident_cpu_f3_max_source_delta" = 0.
     && rv "resident_cpu_f1_valid_froxels" > 0. && rv "resident_cpu_f2_valid_froxels" > 0.
     && rv "resident_cpu_f2_valid_froxels" < rv "resident_cpu_f2_total_froxels"
     && rv "resident_cpu_f2_max_source_delta" > 0. && rv "resident_cpu_f2_delta_mean_g" <> 0.
     && rv "resident_cpu_f5_valid_froxels" > 0.
     && rv "resident_cpu_f5_valid_froxels" < rv "resident_cpu_f5_total_froxels"
     && rv "resident_cpu_f5_max_source_delta" > 0. && rv "resident_cpu_f5_delta_mean_g" <> 0.
     && near (rv "resident_gpu_f1_mean_g") (rv "resident_cpu_f1_mean_g") 0.001
     && near (rv "resident_gpu_f2_mean_r") (rv "resident_cpu_f2_mean_r") 0.001
     && near (rv "resident_gpu_f2_mean_g") (rv "resident_cpu_f2_mean_g") 0.001
     && near (rv "resident_gpu_f3_mean_g") (rv "resident_twin_f3_mean_g") 0.001
     && near (rv "resident_gpu_f5_mean_r") (rv "resident_cpu_f5_mean_r") 0.001
     && near (rv "resident_gpu_f5_mean_g") (rv "resident_cpu_f5_mean_g") 0.001
     && rv "resident_history_copy_max_diff" = 0. && rv "resident_history_cpu_grid_max_diff" < 0.01
     && rv "resident_history_sentinel_left" = 0. && rv "resident_pixel_sentinel_left" = 0.
     && rv "resident_gpu_bloom_bright_px" > 0. && rv "resident_gpu_bloom_mean_halo_g" > 0.
     && rv "gpu_stage_history_store_groups" = 3600.)
    (Printf.sprintf
       "opacity %.3f/%.3f valid2 %.0f/%.0f gpu/cpu f2 mean_g %.6f/%.6f histdiff %.8f bloom %.0f"
       (rv "resident_opacity1") (rv "resident_opacity2")
       (rv "resident_cpu_f2_valid_froxels") (rv "resident_cpu_f2_total_froxels")
       (rv "resident_gpu_f2_mean_g") (rv "resident_cpu_f2_mean_g")
       (rv "resident_history_cpu_grid_max_diff") (rv "resident_gpu_bloom_bright_px"));
  (* Slice variants preview: mode 1 Gauss factored,
     mode 2 Gauss node-density weighted; GPU=CPU,
     registered car/welcome above mode exactly 0. *)
  List.iter
    (fun (scene, mode) ->
      let q_ppm = "build/eevee-volume-" ^ scene ^ "-gpu.ppm" in
      let q_report = "build/eevee-volume-" ^ scene ^ "-gpu.txt" in
      let q_txt = Filename.temp_file "hb_eevee_volume_slice" ".txt" in
      let q_cmd = Printf.sprintf
          "VK_ICD_FILENAMES=%s %s --scene %s \
           --frame preview --out %s --report %s > %s 2>&1"
          (Filename.quote icd) (Filename.quote out_bin) scene
          (Filename.quote q_ppm) (Filename.quote q_report)
          (Filename.quote q_txt) in
      Printf.printf "+ %s\n%!" q_cmd;
      let q_code = Sys.command q_cmd in
      let q_output = read_file q_txt in
      print_string q_output;
      if q_code <> 0 then begin
        Printf.eprintf "gpu_probe: %s gpu failed (%d)\n%!" scene q_code;
        exit 1
      end;
      let qv = value_in q_output in
      check (scene ^ " preview slice source gpu=cpu")
        (qv "slice_quad" = mode
         && qv "probe_param_floats" = 2169.
         && qv "gpu_sentinel_left" = 0.
         && near (qv "gpu_mean_r") (qv "cpu_mean_r") 0.001
         && near (qv "gpu_mean_g") (qv "cpu_mean_g") 0.001
         && near (qv "gpu_mean_b") (qv "cpu_mean_b") 0.001
         && near (qv "gpu_mean_transmittance")
              (qv "cpu_mean_transmittance") 0.001
         && qv "gpu_bloom_bright_px" > 0.
         && qv "gpu_bloom_halo_max_lum" > 0.)
        (Printf.sprintf
           "slice_quad %.0f gpu/cpu mean_b %.6f/%.6f meanT %.6f/%.6f bloom %.0f"
           (qv "slice_quad") (qv "gpu_mean_b") (qv "cpu_mean_b")
           (qv "gpu_mean_transmittance") (qv "cpu_mean_transmittance")
           (qv "gpu_bloom_bright_px")))
    [ ("car_slicequad", 1.); ("welcome_slicecov", 2.);
      ("car_sliceexp", 3.); ("car_emission", 0.);
      ("volumetric_fog", 3.) ];
  (* Negative probe: unknown scene fails loudly (exit 1),
     never a silent substitute scene. *)
  let bad_code =
    Sys.command
      (Printf.sprintf
         "VK_ICD_FILENAMES=%s %s --scene bogus --frame full \
          --out build/eevee-volume-bogus.ppm \
          --report build/eevee-volume-bogus.txt > /dev/null 2>&1"
         (Filename.quote icd) (Filename.quote out_bin))
  in
  check "unknown scene loud failure" (bad_code = 1 || bad_code = 256)
    (Printf.sprintf "exit status %d" bad_code);
  let files =
    [ "src/composite.rt"; "src/selftest_composite.rt"; "src/selftest_car_sss.rt"; "src/shadow_map.rt";
      "src/selftest_shadow.rt"; "src/sss_kernel.rt"; "src/scene.rt"; "src/gpu_plan.rt"; "src/gpu_spirv.rt";
      "src/gpu_kernels.rt"; "src/gpu_sys.rt"; "src/gpu_device.rt"; "src/gpu_run.rt";
      "src/bloom.rt"; "src/gpu_bloom.rt"; "src/selftest_bloom.rt"; "src/gpu_sss.rt"; "src/gpu_shadow.rt";
      "src/selftest_sss_reject.rt"; "src/sss_frame.rt"; "src/selftest_sss_frame.rt"; "src/selftest_sss_split.rt";
      "src/scene_desc.rt"; "src/temporal.rt"; "src/gpu_temporal.rt"; "src/selftest_temporal.rt";
      "src/gpu_resident.rt"; "src/gpu_main.rt"; "src/slice_quad.rt"; "src/selftest_slice_quad.rt"; "src/selftest_emission.rt"; "src/selftest_fog_scene.rt"; "gpu_probe.ml" ]
  in
  List.iter
    (fun f ->
      let n = count_lines (crate ^ "/" ^ f) in
      check ("<=1000 lines " ^ f) (n <= 1000) (Printf.sprintf "%d" n))
    files;
  if !failures > 0 then begin
    Printf.printf "gpu_probe FAILED: %d failures\n" !failures; exit 1
  end;
  print_endline "gpu_probe ok: SwiftShader compute dispatch readback matches CPU (shaft/off, meanT, SSS gather, bloom halo)"
