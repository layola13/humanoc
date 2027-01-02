(* hb_eevee_light execution probe driver (OCaml 4.14.1): compiles the crate --unproved against
   precompiled std .rti (tools/rattle_std.ml), runs selftest + stats, asserts numbers, verifies
   build/ PPMs byte by byte; builds gpu_main via foreign-code chain and runs it on SwiftShader
   (VK_ICD_FILENAMES swiftshader icd when present), GPU readback vs CPU in stated bands.
   Usage: ocaml -I tools crates/hb_eevee_light/probe.ml (repo root). No ICD = loud failure, never
   fake pass. bob traced sole acceptance; PPMs are artifacts, never preview/ledger. *)
#load "unix.cma";;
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

let value_of output key =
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

(* ---- GPU probe build (foreign-code chain) ---- *)

let gpu_obj_dir = "build/eevee-light-gpu-obj"
let gpu_bin = "build/eevee-light-gpu"
let gpu_prefix = "build/eevee-light-gpu"

(* name, root, deps, src dir scanned for staleness *)
let gpu_crates = [
  ("hb_pc_spirv", "crates/hb_pc_spirv/src/lib.rt",
   ["core"; "std"], "crates/hb_pc_spirv/src");
  ("hb_pc_graphics", "crates/hb_pc_graphics/src/lib.rt",
   ["core"; "std"; "hb_pc_spirv"], "crates/hb_pc_graphics/src");
  ("hb_gpu", "crates/hb_gpu/src/lib.rt",
   ["core"; "std"; "hb_pc_spirv"; "hb_pc_graphics"],
   "crates/hb_gpu/src");
  ("hb_eevee_light_gpu", crate ^ "/src/gpu_main.rt",
   ["core"; "std"; "hb_gpu"; "hb_pc_spirv"], crate ^ "/src");
]

let gpu_artifact name ext =
  if List.exists (fun (n, _, _, _) -> n = name) gpu_crates
  then gpu_obj_dir ^ "/" ^ name ^ ext
  else Rattle_std.artifact name ext

let rec gpu_transitive name =
  let deps =
    match List.find_opt (fun (n, _, _, _) -> n = name) gpu_crates with
    | Some (_, _, deps, _) -> deps
    | None ->
        (match List.assoc_opt name Rattle_std.crates with
         | Some deps -> deps
         | None -> [])
  in
  let below = List.concat_map (fun d -> gpu_transitive d @ [d]) deps in
  List.fold_left
    (fun acc d -> if List.mem d acc then acc else acc @ [d])
    [] below

let mtime p = try (Unix.stat p).Unix.st_mtime with _ -> 0.0

let rec collect_rt dir acc =
  let entries = try Sys.readdir dir |> Array.to_list with _ -> [] in
  List.fold_left
    (fun acc e ->
       let p = dir ^ "/" ^ e in
       if (try Sys.is_directory p with _ -> false)
       then collect_rt p acc
       else if Filename.check_suffix e ".rt" then p :: acc
       else acc)
    acc entries

let run_cmd args =
  Printf.printf "+ %s\n%!" (String.concat " " args);
  let code =
    Sys.command (String.concat " " (List.map Filename.quote args))
  in
  if code <> 0 then begin
    Printf.eprintf "probe: command failed (exit %d): %s\n" code
      (String.concat " " args);
    exit code
  end

let build_gpu_crate rattle (name, root, deps, src_dir) =
  let rti = gpu_artifact name ".rti" in
  let rtc = gpu_artifact name ".rtc" in
  let rtb = gpu_artifact name ".rtb" in
  let rtg = gpu_artifact name ".rtg" in
  let rts = gpu_artifact name ".rts" in
  let stale =
    not (Sys.file_exists rts)
    || List.exists (fun p -> mtime p > mtime rts)
         (collect_rt src_dir [])
    || List.exists
         (fun d -> mtime (gpu_artifact d ".rti") > mtime rts)
         (gpu_transitive name)
  in
  if not stale then
    Printf.printf "gpu probe: %s cached\n%!" name
  else begin
    let dep_args =
      List.concat_map
        (fun d -> [ "--interface"; gpu_artifact d ".rti";
                    "--codegen-interface"; gpu_artifact d ".rtc" ])
        deps
    in
    let step s extra =
      run_cmd ([ rattle; s; "--crate-name"; name;
                 "--library-crates"; Rattle_std.library_crates ]
               @ extra)
    in
    step "interface"
      ([ "--output"; rti; "--codegen-output"; rtc ] @ dep_args @ [ root ]);
    step "bodies"
      ([ "--output"; rtb; "--export-output"; rtg ] @ dep_args @ [ root ]);
    step "object"
      ([ "--output"; rts; rtb ]
       @ List.map (fun d -> gpu_artifact d ".rtg")
           (gpu_transitive name))
  end

let build_gpu_probe rattle lib =
  ignore (Sys.command ("mkdir -p " ^ Filename.quote gpu_obj_dir));
  ignore (Rattle_std.ensure ~rattle ~lib);
  List.iter (build_gpu_crate rattle) gpu_crates;
  let std_names = String.split_on_char ',' Rattle_std.library_crates in
  let objects =
    List.map (fun d -> Rattle_std.artifact d ".rts") std_names
    @ List.map (fun (n, _, _, _) -> gpu_artifact n ".rts") gpu_crates
  in
  let imports_o = gpu_obj_dir ^ "/hb_eevee_light_gpu.imports.o" in
  let image = gpu_obj_dir ^ "/hb_eevee_light_gpu.image" in
  run_cmd ([ rattle; "imports"; "--crate-name"; "hb_eevee_light_gpu";
             "--library-crates"; Rattle_std.library_crates;
             "--output"; imports_o ] @ objects);
  let vulkan_flag =
    match Sys.getenv_opt "VULKAN_LIB" with
    | Some v -> v
    | None ->
        let candidates =
          [ "/usr/lib/x86_64-linux-gnu/libvulkan.so";
            "/usr/lib/libvulkan.so"; "/usr/local/lib/libvulkan.so" ]
        in
        if List.exists Sys.file_exists candidates then "-lvulkan"
        else "-l:libvulkan.so.1"
  in
  let cc = getenv_or "CC" "cc" in
  run_cmd [ cc; imports_o; "-o"; image; vulkan_flag;
            "-lpthread"; "-ldl"; "-lm" ];
  run_cmd ([ rattle; "link"; "--crate-name"; "hb_eevee_light_gpu";
             "--library-crates"; Rattle_std.library_crates;
             "--output"; gpu_bin; "--unproved"; "--image"; image ]
           @ objects)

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
  (* VSM CPU: tagging fits capacity, no failures, frame 2 cache-served, PCF taps covered. *)
  check "vsm cpu tagging/allocation/coverage"
    (value "vsm_tagged_l" > 0. && value "vsm_tagged_r" > 0.
     && value "vsm_tagged"
        = value "vsm_tagged_l" +. value "vsm_tagged_r"
     && value "vsm_tagged" <= value "vsm_capacity"
     && value "vsm_allocated_new" = value "vsm_tagged"
     && value "vsm_dirty_pages" = value "vsm_tagged"
     && value "vsm_failed" = 0.
     && value "vsm_frame2_hits" = value "vsm_tagged"
     && value "vsm_frame2_dirty" = 0.
     && value "vsm_incr_changed" > 0.
     && value "vsm_incr_changed" < value "vsm_tagged"
     && value "vsm_incr_dirty" = value "vsm_incr_changed"
     && value "vsm_incr_hits" = value "vsm_tagged"
     && value "vsm_incr_failed" = 0.
     && value "vsm_taps_checked" > 0.
     && value "vsm_taps_missing" = 0.
     && value "vsm_physical_texels" < value "vsm_fixed_texels"
     && value "vsm_rendered_texels" <= value "vsm_physical_texels"
     && value "vsm_valid" = 1.)
    (Printf.sprintf
       "tagged %.0f+%.0f=%.0f/%.0f taps %.0f missing %.0f texels %.0f/%.0f"
       (value "vsm_tagged_l") (value "vsm_tagged_r")
       (value "vsm_tagged") (value "vsm_capacity")
       (value "vsm_taps_checked") (value "vsm_taps_missing")
       (value "vsm_rendered_texels") (value "vsm_fixed_texels"));
  (* Per-sample soft shadow CPU: 16 stratified emitter samples/light, penumbra present, umbra inside
     hard shadow, hard twin = analytic welcome count, 16-vs-64 converged, penumbra widens with size. *)
  check "soft shadow cpu penumbra/umbra/convergence"
    (value "soft_samples_per_light" = 16.
     && value "soft_hard_shadow_l_px" = value "welcome_floor_shadow_l_px"
     && value "soft_hard_shadow_r_px" = value "welcome_floor_shadow_r_px"
     && value "soft_penumbra_l_px" > 1000. && value "soft_penumbra_r_px" > 1000.
     && value "soft_umbra_l_px" > 0. && value "soft_umbra_l_px" < value "soft_hard_shadow_l_px"
     && value "soft_umbra_r_px" > 0. && value "soft_umbra_r_px" < value "soft_hard_shadow_r_px"
     && value "soft_mean_vis_l" > 0.7 && value "soft_mean_vis_l" < 0.9
     && value "soft_mean_vis_r" > 0.7 && value "soft_mean_vis_r" < 0.9
     && value "soft_mean_abs_soft_hard" > 0. && value "soft_sub_mean_abs_16_64" <= 0.01
     && value "soft_sub_penumbra_half_px" < value "soft_sub_penumbra_true_px"
     && value "soft_sub_penumbra_true_px" < value "soft_sub_penumbra_double_px")
    (Printf.sprintf "penumbra %.0f/%.0f umbra %.0f/%.0f hard %.0f/%.0f vis %.4f/%.4f conv %.6f scale %.0f<%.0f<%.0f"
       (value "soft_penumbra_l_px") (value "soft_penumbra_r_px") (value "soft_umbra_l_px")
       (value "soft_umbra_r_px") (value "soft_hard_shadow_l_px") (value "soft_hard_shadow_r_px")
       (value "soft_mean_vis_l") (value "soft_mean_vis_r") (value "soft_sub_mean_abs_16_64")
       (value "soft_sub_penumbra_half_px") (value "soft_sub_penumbra_true_px")
       (value "soft_sub_penumbra_double_px"));
  (* Soft visibility consumed by CPU deferred buffer (docs s13): penumbra/umbra exact vs analytic soft run, mean vis in band, vis<0.5 class inside hard shadow. *)
  check "soft shadow consumed cpu deferred"
    (value "lightbuf_floor_penumbra_l_px" = value "soft_penumbra_l_px"
     && value "lightbuf_floor_penumbra_r_px" = value "soft_penumbra_r_px"
     && value "lightbuf_floor_umbra_l_px" = value "soft_umbra_l_px"
     && value "lightbuf_floor_umbra_r_px" = value "soft_umbra_r_px"
     && abs_float (value "lightbuf_floor_mean_vis_l" -. value "soft_mean_vis_l") <= 0.01
     && abs_float (value "lightbuf_floor_mean_vis_r" -. value "soft_mean_vis_r") <= 0.01
     && value "lightbuf_floor_shadow_any_px" < value "welcome_floor_shadow_any_px"
     && value "lightbuf_floor_shadow_any_px" > 0.97 *. value "welcome_floor_shadow_any_px")
    (Printf.sprintf "penumbra %.0f/%.0f vis %.4f/%.4f class %.0f hard %.0f"
       (value "lightbuf_floor_penumbra_l_px") (value "lightbuf_floor_penumbra_r_px")
       (value "lightbuf_floor_mean_vis_l") (value "lightbuf_floor_mean_vis_r")
       (value "lightbuf_floor_shadow_any_px") (value "welcome_floor_shadow_any_px"));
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
  (* GPU execution: build gpu_main, run on SwiftShader, assert readback vs CPU. *)
  build_gpu_probe rattle lib;
  let gpu_txt = Filename.temp_file "hb_eevee_light_gpu" ".txt" in
  let icd = "/opt/meta-chromium/vk_swiftshader_icd.json" in
  let env_prefix =
    if Sys.file_exists icd
    then "VK_ICD_FILENAMES=" ^ Filename.quote icd ^ " "
    else ""
  in
  let gpu_code =
    Sys.command
      (env_prefix ^ Filename.quote gpu_bin ^ " "
       ^ Filename.quote gpu_prefix
       ^ " > " ^ Filename.quote gpu_txt ^ " 2>&1")
  in
  let gpu_output = read_file gpu_txt in
  print_string gpu_output;
  check "gpu probe ran (exit 0, not BLOCKED)"
    (gpu_code = 0)
    (Printf.sprintf "exit %d" gpu_code);
  if gpu_code = 0 then begin
    let gv = value_of gpu_output in
    check "compute lowering loud blocked"
      (gv "gpu_compute_lowering_blocked" = 1.
       && gv "gpu_compute_dispatch_blocked" = 1.) "";
    check "gpu cull visible = cpu"
      (gv "gpu_cull_visible" = gv "cpu_cull_visible"
       && gv "gpu_cull_samples" = gv "cpu_cull_samples")
      (Printf.sprintf "visible %.0f samples %.0f"
         (gv "gpu_cull_visible") (gv "gpu_cull_samples"));
    check "gpu tile list avg/max/empty ~ cpu"
      (abs_float (gv "gpu_cull_avg_tile_list"
                  -. gv "cpu_cull_avg_tile_list") <= 0.01
       && abs_float (gv "gpu_cull_max_tile_list"
                     -. gv "cpu_cull_max_tile_list") <= 2.
       && gv "gpu_cull_empty_tiles" = gv "cpu_cull_empty_tiles")
      (Printf.sprintf "avg %.4f vs %.4f max %.0f vs %.0f"
         (gv "gpu_cull_avg_tile_list") (gv "cpu_cull_avg_tile_list")
         (gv "gpu_cull_max_tile_list") (gv "cpu_cull_max_tile_list"));
    check "gpu zbin nonempty/width ~ cpu"
      (abs_float (gv "gpu_zbin_nonempty"
                  -. gv "cpu_zbin_nonempty") <= 8.
       && abs_float (gv "gpu_zbin_width_sum"
                     -. gv "cpu_zbin_width_sum")
          <= 0.01 *. gv "cpu_zbin_width_sum"
       && abs_float (gv "gpu_zbin_width_max"
                     -. gv "cpu_zbin_width_max") <= 2.)
      (Printf.sprintf "nonempty %.0f/%.0f width_sum %.0f/%.0f max %.0f/%.0f"
         (gv "gpu_zbin_nonempty") (gv "cpu_zbin_nonempty")
         (gv "gpu_zbin_width_sum") (gv "cpu_zbin_width_sum")
         (gv "gpu_zbin_width_max") (gv "cpu_zbin_width_max"));
    check "gpu candidate avg/max ~ cpu"
      (abs_float (gv "gpu_cull_avg_candidates"
                  -. gv "cpu_cull_avg_candidates") <= 0.01
       && abs_float (gv "gpu_cull_max_candidates"
                     -. gv "cpu_cull_max_candidates") <= 2.)
      (Printf.sprintf "avg %.4f vs %.4f max %.0f vs %.0f total %.0f"
         (gv "gpu_cull_avg_candidates") (gv "cpu_cull_avg_candidates")
         (gv "gpu_cull_max_candidates") (gv "cpu_cull_max_candidates")
         (gv "gpu_cull_candidate_total"));
    check "gpu shadow depth filled ~ cpu (2%)"
      (abs_float (gv "gpu_shadow_depth_filled"
                  -. gv "cpu_shadow_depth_filled")
       <= 0.02 *. gv "cpu_shadow_depth_filled")
      (Printf.sprintf "%.0f vs %.0f"
         (gv "gpu_shadow_depth_filled")
         (gv "cpu_shadow_depth_filled"));
    check "gpu receiver lit/shadow/footprint ~ cpu"
      (gv "gpu_shadow_other_px" = 0.
       && abs_float (gv "gpu_shadow_shadow_px"
                     -. gv "cpu_shadow_shadow_px")
          <= 0.03 *. gv "cpu_shadow_shadow_px"
       && abs_float (gv "gpu_shadow_lit_px"
                     -. gv "cpu_shadow_lit_px")
          <= 0.03 *. gv "cpu_shadow_lit_px"
       && abs_float (gv "gpu_shadow_footprint_px"
                     -. gv "cpu_shadow_footprint_px")
          <= 0.02 *. gv "cpu_shadow_footprint_px")
      (Printf.sprintf "lit %.0f/%.0f shadow %.0f/%.0f foot %.0f/%.0f other %.0f"
         (gv "gpu_shadow_lit_px") (gv "cpu_shadow_lit_px")
         (gv "gpu_shadow_shadow_px") (gv "cpu_shadow_shadow_px")
         (gv "gpu_shadow_footprint_px") (gv "cpu_shadow_footprint_px")
         (gv "gpu_shadow_other_px"));
    (* Evidence PPMs: header/size + class counts. *)
    let check_ppm path w h =
      let ppm = read_file path in
      let header = Printf.sprintf "P6\n%d %d\n255\n" w h in
      let ok =
        String.length ppm = String.length header + w * h * 3
        && String.sub ppm 0 (String.length header) = header
      in
      check ("evidence ppm " ^ path) ok
        (Printf.sprintf "%d bytes" (String.length ppm));
      (ppm, String.length header)
    in
    let (recv_ppm, recv_hlen) =
      check_ppm (gpu_prefix ^ "-receiver.ppm") 320 240 in
    let rlit = ref 0 and rshadow = ref 0 and rfoot = ref 0 in
    for i = 0 to 320 * 240 - 1 do
      let rgb =
        (Char.code recv_ppm.[recv_hlen + i * 3],
         Char.code recv_ppm.[recv_hlen + i * 3 + 1],
         Char.code recv_ppm.[recv_hlen + i * 3 + 2])
      in
      if rgb = (232, 214, 170) || rgb = (204, 184, 138)
      then incr rlit
      else if rgb = (52, 58, 84) || rgb = (40, 46, 68)
      then incr rshadow
      else if rgb = (176, 84, 52) then incr rfoot
    done;
    check "receiver ppm classes match gpu stats"
      (float_of_int !rlit = gv "gpu_shadow_lit_px"
       && float_of_int !rshadow = gv "gpu_shadow_shadow_px"
       && float_of_int !rfoot = gv "gpu_shadow_footprint_px")
      (Printf.sprintf "lit %d shadow %d foot %d"
         !rlit !rshadow !rfoot);
    let (viz_ppm, viz_hlen) =
      check_ppm (gpu_prefix ^ "-shadow.ppm") 256 256 in
    let filled = ref 0 in
    for i = 0 to 256 * 256 - 1 do
      if Char.code viz_ppm.[viz_hlen + i * 3] > 100 then incr filled
    done;
    check "shadow ppm filled matches gpu stats"
      (float_of_int !filled = gv "gpu_shadow_depth_filled")
      (Printf.sprintf "filled %d" !filled);
    ignore (check_ppm (gpu_prefix ^ "-culling.ppm") 1272 30);
    (* Welcome scene wiring: GPU culling exact vs CPU,
       shadow classes in band vs analytic truth. *)
    check "welcome gpu culling = cpu (exact)"
      (gv "gpu_welcome_visible" = gv "cpu_welcome_visible"
       && gv "gpu_welcome_avg_tile_list"
          = gv "cpu_welcome_avg_tile_list"
       && gv "gpu_welcome_max_tile_list"
          = gv "cpu_welcome_max_tile_list"
       && gv "gpu_welcome_empty_tiles"
          = gv "cpu_welcome_empty_tiles"
       && gv "gpu_welcome_zbin_nonempty"
          = gv "cpu_welcome_zbin_nonempty"
       && gv "gpu_welcome_zbin_width_sum"
          = gv "cpu_welcome_zbin_width_sum"
       && gv "gpu_welcome_zbin_width_max"
          = gv "cpu_welcome_zbin_width_max"
       && gv "cpu_welcome_leaks" = 0.)
      (Printf.sprintf
         "visible %.0f avg_tile %.4f zbin %.0f/%.0f cand %.4f"
         (gv "gpu_welcome_visible")
         (gv "gpu_welcome_avg_tile_list")
         (gv "gpu_welcome_zbin_nonempty")
         (gv "gpu_welcome_zbin_width_sum")
         (gv "cpu_welcome_avg_candidates"));
    check "vsm gpu tagging = cpu, allocation clean"
      (gv "gpu_vsm_tagged_l" = gv "cpu_vsm_tagged_l"
       && gv "gpu_vsm_tagged_r" = gv "cpu_vsm_tagged_r"
       && gv "gpu_vsm_tagged" = gv "cpu_vsm_tagged"
       && gv "gpu_vsm_cpu_tagged" = gv "cpu_vsm_tagged"
       && gv "gpu_vsm_tag_diff" = 0.
       && gv "gpu_vsm_allocated_new" = gv "gpu_vsm_tagged"
       && gv "gpu_vsm_dirty_pages" = gv "gpu_vsm_tagged"
       && gv "gpu_vsm_failed" = 0.
       && gv "gpu_vsm_frame2_hits" = gv "gpu_vsm_tagged"
       && gv "gpu_vsm_frame2_dirty" = 0.
       && gv "gpu_vsm_frame2_tag_diff" = 0.
       && gv "gpu_vsm_frame2_direct_byte_diff" = 0.
       && gv "gpu_vsm_frame2_class_byte_diff" = 0.
       && gv "gpu_vsm_taps_checked" > 0.
       && gv "gpu_vsm_taps_missing" = 0.
       && gv "cpu_vsm_taps_missing" = 0.
       (* Incremental dirty re-render (docs s11):
          frame3 subset = CPU subset, load-op diffs
          exactly 0, moved inside > 0 / outside 0,
          clearing negative large. *)
       && gv "gpu_vsm_incr_changed" = gv "cpu_vsm_incr_changed"
       && gv "gpu_vsm_incr_dirty" = gv "gpu_vsm_incr_changed"
       && gv "gpu_vsm_incr_hits" = gv "gpu_vsm_tagged"
       && gv "gpu_vsm_incr_failed" = 0.
       && gv "gpu_vsm_incr_rendered_texels"
          = gv "gpu_vsm_incr_dirty" *. 4096.
       && gv "gpu_vsm_incr_rendered_texels"
          < gv "cpu_vsm_rendered_texels"
       && gv "gpu_vsm_incr_viz_byte_diff" = 0.
       && gv "gpu_vsm_incr_direct_byte_diff" = 0.
       && gv "gpu_vsm_incr_class_byte_diff" = 0.
       && gv "gpu_vsm_incr_moved_inside_byte_diff" > 0.
       && gv "gpu_vsm_incr_moved_outside_byte_diff" = 0.
       && gv "gpu_vsm_incr_clear_viz_byte_diff" > 10000.)
      (Printf.sprintf
         "tagged L %.0f R %.0f diff %.0f failed %.0f taps %.0f missing %.0f"
         (gv "gpu_vsm_tagged_l") (gv "gpu_vsm_tagged_r")
         (gv "gpu_vsm_tag_diff") (gv "gpu_vsm_failed")
         (gv "gpu_vsm_taps_checked") (gv "gpu_vsm_taps_missing"));
    check "welcome vsm atlas filled in allocated pages"
      (gv "gpu_welcome_shadow_filled_l" > 50000.
       && gv "gpu_welcome_shadow_filled_r" > 50000.
       && gv "gpu_welcome_shadow_filled_l"
          <= gv "gpu_vsm_tagged_l" *. 4096.
       && gv "gpu_welcome_shadow_filled_r"
          <= gv "gpu_vsm_tagged_r" *. 4096.
       && abs_float (gv "gpu_welcome_shadow_filled_l"
                     -. gv "gpu_welcome_shadow_filled_r")
          <= 0.2 *. gv "gpu_welcome_shadow_filled_l")
      (Printf.sprintf "filled L %.0f R %.0f in %.0f/%.0f pages"
         (gv "gpu_welcome_shadow_filled_l")
         (gv "gpu_welcome_shadow_filled_r")
         (gv "gpu_vsm_tagged_l") (gv "gpu_vsm_tagged_r"));
    let within key cpu frac =
      abs_float (gv key -. gv cpu) <= frac *. gv cpu
    in
    (* Shadow class within 1% CPU analytic; floor px 5% (definition gap registered). *)
    check "welcome floor shadow gpu ~ cpu analytic"
      (within "gpu_welcome_floor_px" "cpu_welcome_floor_px" 0.05
       && within "gpu_welcome_floor_shadow_l_px"
            "cpu_welcome_floor_shadow_l_px" 0.01
       && within "gpu_welcome_floor_shadow_r_px"
            "cpu_welcome_floor_shadow_r_px" 0.01
       && within "gpu_welcome_floor_shadow_any_px"
            "cpu_welcome_floor_shadow_any_px" 0.01
       && within "gpu_welcome_floor_shadow_both_px"
            "cpu_welcome_floor_shadow_both_px" 0.05)
      (Printf.sprintf
         "floor %.0f/%.0f shadow_any %.0f/%.0f L %.0f/%.0f R %.0f/%.0f both %.0f/%.0f"
         (gv "gpu_welcome_floor_px") (gv "cpu_welcome_floor_px")
         (gv "gpu_welcome_floor_shadow_any_px")
         (gv "cpu_welcome_floor_shadow_any_px")
         (gv "gpu_welcome_floor_shadow_l_px")
         (gv "cpu_welcome_floor_shadow_l_px")
         (gv "gpu_welcome_floor_shadow_r_px")
         (gv "cpu_welcome_floor_shadow_r_px")
         (gv "gpu_welcome_floor_shadow_both_px")
         (gv "cpu_welcome_floor_shadow_both_px"));
    check "welcome frame stats sane + gated candidates"
      (gv "gpu_welcome_frame_mean_lum" > 0.15
       && gv "gpu_welcome_frame_mean_lum" < 0.40
       && gv "gpu_welcome_frame_bright_frac" > 0.01
       && gv "gpu_welcome_frame_dark_frac" > 0.01
       && gv "gpu_welcome_frame_avg_candidates" > 2.0
       && gv "gpu_welcome_frame_avg_candidates" <= 3.0)
      (Printf.sprintf "mean %.4f bright %.4f dark %.4f cand %.4f"
         (gv "gpu_welcome_frame_mean_lum")
         (gv "gpu_welcome_frame_bright_frac")
         (gv "gpu_welcome_frame_dark_frac")
         (gv "gpu_welcome_frame_avg_candidates"));
    (* Deferred lighting buffer: CPU analytic vs GPU
       viz-decoded buffer means, deferred composite vs
       direct one-pass frame, leaks = 0 full frame. *)
    check "lightbuf cpu leaks=0 + buffer bytes"
      (gv "cpu_lightbuf_leaks" = 0. && gv "cpu_lightbuf_bytes" = 6558720.
       && gv "cpu_lightbuf_gbuffer_bytes" = 3279360.)
      (Printf.sprintf "leaks %.0f bytes %.0f+%.0f cand %.4f"
         (gv "cpu_lightbuf_leaks") (gv "cpu_lightbuf_bytes")
         (gv "cpu_lightbuf_gbuffer_bytes")
         (gv "cpu_lightbuf_avg_candidates"));
    check "cone x vis gate refine+weighted audit (s37-s39 fine strata ship, GGX+LTC density-weighted rejected)"
      (value "conevis_cases" = 336. && value "conevis_diff_rms_joint4" <= 0.10
       && value "conevis_diff_rms_joint4" < value "conevis_diff_rms_vis8"
       && value "conevis_diff_zero_cur" >= 1. && value "conevis_diff_zero_adapt_refine" = 0.
       && value "conevis_diff_wmae_adapt_refine" < value "conevis_diff_wmae_joint4"
       && value "conevis_diff_rms_adapt_refine" < value "conevis_diff_rms_adapt" && value "conevis_diff_rms_adapt_refine" <= 0.05
       && value "conevis_spec_wmae_adapt_refine" < value "conevis_spec_wmae_adapt" && value "conevis_spec_wmae_adapt16" > value "conevis_spec_wmae_adapt_refine"
       && value "conevis_diff_rms_wdiff" < value "conevis_diff_rms_adapt_refine" && value "conevis_diff_rms_wdiff" <= 0.035 && value "conevis_diff_wmae_weighted" < value "conevis_diff_wmae_adapt_refine" && value "conevis_diff_zero_weighted" = 0. && value "conevis_spec_wmae_wdiff" <= value "conevis_spec_wmae_adapt_refine" && value "conevis_spec_wmae_wspec" > value "conevis_spec_wmae_adapt_refine" && value "conevis_spec_wmae_wltc" > value "conevis_spec_wmae_wdiff" && value "conevis_spec_band_wltc16" > value "conevis_spec_band_adapt_refine" && value "conevis_diff_rms_wdiff12" < value "conevis_diff_rms_wdiff" && value "conevis_diff_rms_wdiff12" <= 0.02 && value "conevis_spec_wmae_wdiff12" < value "conevis_spec_wmae_wdiff" && value "conevis_spec_band_wdiff12" < 0.2092 && value "conevis_spec_wmae_split" > value "conevis_spec_wmae_wdiff12" && value "conevis_spec_band_split" > value "conevis_spec_band_wdiff12" && value "ltc_low_offset12" < value "ltc_low_offset0" && value "ltc_low_centred12" > value "ltc_low_centred0" && value "ltc_low_rms12" < value "ltc_low_rms0" && value "ltc_high_cases" = 525. && value "ltc_high_band_cases" = 269. && value "ltc_high_rms4" < value "ltc_high_rms0" && value "ltc_high_offset4" < value "ltc_high_offset0" && value "ltc_high_centred4" > value "ltc_high_centred0" && value "ltc_high_max20" < 0.5 *. value "ltc_high_max0" && value "ltc_high_rms18" > value "ltc_high_rms0" && value "ltc_high_rms32" < value "ltc_high_rms4" && value "ltc_high_offset32" < value "ltc_high_offset4" && value "ltc_high_centred32" > value "ltc_high_centred4" && value "ltc_high_max32" < 0.5 *. value "ltc_high_max4" && value "ltc_high_rms29" < value "ltc_high_rms32" && value "ltc_high_rms79" < 0.75 *. value "ltc_high_rms32" && value "ltc_high_pos79" < value "ltc_high_pos32" && value "ltc_high_neg79" < 0.75 *. value "ltc_high_neg32" && value "ltc_low_max19" > 1.5 *. value "ltc_low_max0" && value "ltc_high_rms140" < 0.8 *. value "ltc_high_rms79" && value "ltc_high_neg140" < 0.75 *. value "ltc_high_neg79" && value "ltc_high_pos140" < value "ltc_high_pos79" && value "ltc_high_band2140" < 0.7 *. value "ltc_high_band279" && value "ltc_high_max140" < value "ltc_high_max79" && value "ltc_high_min140" > value "ltc_high_min79" && value "ltc_high_rms169" < value "ltc_high_rms140" && value "ltc_high_centred169" < value "ltc_high_centred140" && value "ltc_high_pos169" < value "ltc_high_pos140" && value "ltc_cross_rms12" < 0.85 *. value "ltc_cross_rms0" && value "ltc_cross_rms1" > value "ltc_cross_rms0" && value "ltc_low_rms30" < 0.92 *. value "ltc_low_rms0" && value "ltc_low_rms32" < value "ltc_low_rms30" && value "ltc_low_offset30" < value "ltc_low_offset0" && value "ltc_low_rms36" > value "ltc_low_rms0" && value "ltc_lowcross_band_cases" = 102. && value "ltc_lowcross_rms12" < 0.92 *. value "ltc_lowcross_rms0" && value "ltc_lowcross_rms4" > value "ltc_lowcross_rms0" && value "ltc_joint_band_cases" = 64. && value "ltc_jointf_band_cases" = 44. && value "ltc_joint_rms8" < value "ltc_joint_rms4" && value "ltc_jointf_rms8" > value "ltc_jointf_rms4" && value "ltc_jointf_rms6" < value "ltc_joint_rms6" && value "ltc_joint_rms16" > value "ltc_joint_rms4" && value "ltc_joint_rms40" < value "ltc_joint_rms4" && value "ltc_joint_rms44" < value "ltc_joint_rms40" && value "ltc_jointf_rms40" < value "ltc_jointf_rms4" && value "ltc_jointf_rms44" < value "ltc_jointf_rms40" && value "ltc_joint_rms60" > value "ltc_joint_rms4")
      (Printf.sprintf "diff_rms adapt %.4f->refine %.4f->wdiff %.4f wmae %.4f->%.4f spec %.4f->%.4f wspec %.4f zero %.0f->%.0f"
         (value "conevis_diff_rms_adapt") (value "conevis_diff_rms_adapt_refine") (value "conevis_diff_rms_wdiff") (value "conevis_diff_wmae_adapt_refine") (value "conevis_diff_wmae_weighted")
         (value "conevis_spec_wmae_adapt") (value "conevis_spec_wmae_wdiff") (value "conevis_spec_wmae_wspec")
         (value "conevis_diff_zero_cur") (value "conevis_diff_zero_weighted"));
    check "ltc cpu quadrature validation (diffuse exact, spec band)"
      (gv "cpu_ltc_cases" >= 30.
       && gv "cpu_ltc_diffuse_max_rel_err" <= 0.001
       && gv "cpu_ltc_specular_max_rel_err" <= 0.10
       && gv "cpu_ltc_specular_max_abs_err" <= 0.05
       && gv "cpu_ltc_shape_rms1" <= 0.35 && gv "cpu_ltc_shape_max1" <= 3.0 && gv "cpu_ltc_shape_max0" >= 10.0 && gv "cpu_ltc_shape_rms2" <= 0.22 && gv "cpu_ltc_shape_max2" <= 2.05 && gv "cpu_ltc_shape_rms3" <= 0.16 && gv "cpu_ltc_shape_rms3" < gv "cpu_ltc_shape_rms2" && gv "cpu_ltc_shape_max3" <= 1.95 && gv "cpu_ltc_shape_min3" >= 0.5 && gv "cpu_ltc_shape_min2" >= 0.5 && gv "cpu_ltc_shape_rms4" <= 0.145 && gv "cpu_ltc_shape_rms4" < gv "cpu_ltc_shape_rms3" && gv "cpu_ltc_shape_max4" <= 1.6 && gv "cpu_ltc_shape_min4" >= 0.55 && gv "cpu_ltc_shape_rms5" <= 0.14 && gv "cpu_ltc_shape_rms5" < gv "cpu_ltc_shape_rms4" && gv "cpu_ltc_shape_max5" <= 1.56 && gv "cpu_ltc_shape_min5" >= 0.54
       && gv "cpu_ltc_streak" > 5.
       && abs_float (gv "cpu_ltc_streak" -. gv "cpu_ltc_streak_quadrature")
          <= 0.05 *. gv "cpu_ltc_streak_quadrature")
      (Printf.sprintf
         "cases %.0f diff_rel %.6f spec_rel %.4f spec_abs %.4f streak %.4f/%.4f"
         (gv "cpu_ltc_cases") (gv "cpu_ltc_diffuse_max_rel_err")
         (gv "cpu_ltc_specular_max_rel_err")
         (gv "cpu_ltc_specular_max_abs_err")
         (gv "cpu_ltc_streak") (gv "cpu_ltc_streak_quadrature"));
    (* Per-sample soft shadow GPU vs CPU (SwiftShader): counts/mean vis match; grid-1 negative arm
       exactly zero penumbra + hard counts. Bands: floor/umbra/hard 1%, penumbra 3%, vis 0.002. *)
    check "soft shadow gpu ~ cpu, grid1 hard twin"
      (abs_float (gv "gpu_soft_floor_px" -. gv "cpu_soft_floor_px") <= 0.01 *. gv "cpu_soft_floor_px"
       && abs_float (gv "gpu_soft_umbra_l_px" -. gv "cpu_soft_umbra_l_px") <= 0.01 *. gv "cpu_soft_umbra_l_px"
       && abs_float (gv "gpu_soft_umbra_r_px" -. gv "cpu_soft_umbra_r_px") <= 0.01 *. gv "cpu_soft_umbra_r_px"
       && abs_float (gv "gpu_soft_penumbra_l_px" -. gv "cpu_soft_penumbra_l_px") <= 0.03 *. gv "cpu_soft_penumbra_l_px"
       && abs_float (gv "gpu_soft_penumbra_r_px" -. gv "cpu_soft_penumbra_r_px") <= 0.03 *. gv "cpu_soft_penumbra_r_px"
       && abs_float (gv "gpu_soft_mean_vis_l" -. gv "cpu_soft_mean_vis_l") <= 0.002
       && abs_float (gv "gpu_soft_mean_vis_r" -. gv "cpu_soft_mean_vis_r") <= 0.002
       && gv "gpu_soft_hard_penumbra_px" = 0.
       && abs_float (gv "gpu_soft_hard_shadow_l_px" -. gv "cpu_soft_hard_shadow_l_px") <= 0.01 *. gv "cpu_soft_hard_shadow_l_px"
       && abs_float (gv "gpu_soft_hard_shadow_r_px" -. gv "cpu_soft_hard_shadow_r_px") <= 0.01 *. gv "cpu_soft_hard_shadow_r_px")
      (Printf.sprintf "floor %.0f/%.0f penumbra %.0f/%.0f %.0f/%.0f umbra %.0f/%.0f %.0f/%.0f vis %.4f/%.4f %.4f/%.4f hardpen %.0f hard %.0f/%.0f %.0f/%.0f"
         (gv "gpu_soft_floor_px") (gv "cpu_soft_floor_px") (gv "gpu_soft_penumbra_l_px")
         (gv "cpu_soft_penumbra_l_px") (gv "gpu_soft_penumbra_r_px") (gv "cpu_soft_penumbra_r_px")
         (gv "gpu_soft_umbra_l_px") (gv "cpu_soft_umbra_l_px") (gv "gpu_soft_umbra_r_px")
         (gv "cpu_soft_umbra_r_px") (gv "gpu_soft_mean_vis_l") (gv "cpu_soft_mean_vis_l")
         (gv "gpu_soft_mean_vis_r") (gv "cpu_soft_mean_vis_r") (gv "gpu_soft_hard_penumbra_px")
         (gv "gpu_soft_hard_shadow_l_px") (gv "cpu_soft_hard_shadow_l_px")
         (gv "gpu_soft_hard_shadow_r_px") (gv "cpu_soft_hard_shadow_r_px"));
    (* Soft jitter consumed GPU welcome (docs s13): penumbra >> scale-0 PCF arm, within 30% of
       analytic, umbra within 3%, mean vis within 0.005 of CPU deferred consumed factor. *)
    check "soft shadow consumed gpu welcome jitter"
      (gv "gpu_welcome_soft_penumbra_l_px" > 5. *. gv "gpu_welcome_soft_hard_penumbra_l_px"
       && gv "gpu_welcome_soft_penumbra_r_px" > 5. *. gv "gpu_welcome_soft_hard_penumbra_r_px"
       && abs_float (gv "gpu_welcome_soft_penumbra_l_px" -. gv "cpu_soft_penumbra_l_px")
          <= 0.30 *. gv "cpu_soft_penumbra_l_px"
       && abs_float (gv "gpu_welcome_soft_penumbra_r_px" -. gv "cpu_soft_penumbra_r_px")
          <= 0.30 *. gv "cpu_soft_penumbra_r_px"
       && abs_float (gv "gpu_welcome_soft_umbra_l_px" -. gv "cpu_soft_umbra_l_px")
          <= 0.03 *. gv "cpu_soft_umbra_l_px"
       && abs_float (gv "gpu_welcome_soft_umbra_r_px" -. gv "cpu_soft_umbra_r_px")
          <= 0.03 *. gv "cpu_soft_umbra_r_px"
       && abs_float (gv "gpu_welcome_soft_mean_vis_l" -. gv "cpu_lightbuf_floor_mean_vis_l") <= 0.005
       && abs_float (gv "gpu_welcome_soft_mean_vis_r" -. gv "cpu_lightbuf_floor_mean_vis_r") <= 0.005)
      (Printf.sprintf "penumbra %.0f/%.0f analytic %.0f/%.0f hard %.0f/%.0f umbra %.0f/%.0f vis %.4f/%.4f cpu %.4f/%.4f"
         (gv "gpu_welcome_soft_penumbra_l_px") (gv "gpu_welcome_soft_penumbra_r_px")
         (gv "cpu_soft_penumbra_l_px") (gv "cpu_soft_penumbra_r_px")
         (gv "gpu_welcome_soft_hard_penumbra_l_px") (gv "gpu_welcome_soft_hard_penumbra_r_px")
         (gv "gpu_welcome_soft_umbra_l_px") (gv "gpu_welcome_soft_umbra_r_px")
         (gv "gpu_welcome_soft_mean_vis_l") (gv "gpu_welcome_soft_mean_vis_r")
         (gv "cpu_lightbuf_floor_mean_vis_l") (gv "cpu_lightbuf_floor_mean_vis_r"));
    (* Compose retest bands: diffuse 2% (s35 cone
       subdiv grid divergence CPU 2x8 / GPU 1x2 cells
       -- >=4 cells segfault SwiftShader compiler --
       measured diffuse gap 1.36%), specular 10%
       (RGBA8 viz scale-16 truncation, measured 7.1%). *)
    check "lightbuf gpu diffuse/specular ~ cpu analytic"
      (abs_float (gv "gpu_lightbuf_diffuse_mean_lum"
                  -. gv "cpu_lightbuf_diffuse_mean_lum")
       <= 0.02 *. gv "cpu_lightbuf_diffuse_mean_lum"
       && abs_float (gv "gpu_lightbuf_specular_mean_lum"
                     -. gv "cpu_lightbuf_specular_mean_lum")
          <= 0.10 *. gv "cpu_lightbuf_specular_mean_lum"
       && gv "gpu_lightbuf_specular_mean_lum" > 0.01)
      (Printf.sprintf "diffuse %.4f/%.4f specular %.4f/%.4f"
         (gv "gpu_lightbuf_diffuse_mean_lum")
         (gv "cpu_lightbuf_diffuse_mean_lum")
         (gv "gpu_lightbuf_specular_mean_lum")
         (gv "cpu_lightbuf_specular_mean_lum"));
    (* Pre-bloom deferred = direct; post-bloom = CPU composite. *)
    check "pre-bloom deferred = direct, post-bloom = cpu"
      (abs_float (gv "gpu_welcome_pre_bloom_mean_lum"
                  -. gv "gpu_lightbuf_direct_mean_lum") <= 0.002
       && abs_float (gv "gpu_welcome_pre_bloom_mean_lum"
                     -. gv "cpu_lightbuf_pre_bloom_mean_lum")
          <= 0.002
       && abs_float (gv "gpu_welcome_frame_mean_lum"
                     -. gv "cpu_lightbuf_composite_mean_lum")
          <= 0.002
       && abs_float (gv "gpu_welcome_frame_bright_frac"
                     -. gv "cpu_lightbuf_composite_bright_frac")
          <= 0.002)
      (Printf.sprintf
         "pre %.4f direct %.4f post %.4f cpu %.4f bright %.4f/%.4f"
         (gv "gpu_welcome_pre_bloom_mean_lum")
         (gv "gpu_lightbuf_direct_mean_lum")
         (gv "gpu_welcome_frame_mean_lum")
         (gv "cpu_lightbuf_composite_mean_lum")
         (gv "gpu_welcome_frame_bright_frac")
         (gv "cpu_lightbuf_composite_bright_frac"));
    (* Bloom feed: GPU added mean ~ CPU pyramid, post > pre. *)
    check "bloom feed gpu ~ cpu, post > pre"
      (gv "cpu_bloom_source_px" > 10000.
       && gv "cpu_bloom_source_max_lum" > 1.
       && abs_float (gv "gpu_bloom_added_mean_lum"
                     -. gv "cpu_bloom_added_mean_lum")
          <= 0.05 *. gv "cpu_bloom_added_mean_lum"
       && gv "gpu_welcome_frame_mean_lum"
          > gv "gpu_welcome_pre_bloom_mean_lum"
       && gv "gpu_welcome_frame_bright_frac"
          > gv "gpu_welcome_pre_bloom_bright_frac"
       && gv "gpu_welcome_frame_dark_frac"
          <= gv "gpu_welcome_pre_bloom_dark_frac" +. 0.001)
      (Printf.sprintf
         "source_px %.0f max %.4f added gpu %.4f cpu %.4f mean %.4f->%.4f bright %.4f->%.4f dark %.4f->%.4f"
         (gv "cpu_bloom_source_px")
         (gv "cpu_bloom_source_max_lum")
         (gv "gpu_bloom_added_mean_lum")
         (gv "cpu_bloom_added_mean_lum")
         (gv "gpu_welcome_pre_bloom_mean_lum")
         (gv "gpu_welcome_frame_mean_lum")
         (gv "gpu_welcome_pre_bloom_bright_frac")
         (gv "gpu_welcome_frame_bright_frac")
         (gv "gpu_welcome_pre_bloom_dark_frac")
         (gv "gpu_welcome_frame_dark_frac"));
    (* Env-diffuse before/after (dark arm -> mirror blur/split + SH env diffuse s21): mean rises toward bob, bright/shoulder settle, dark held in bob band, mid/core held, CPU mirror. *)
check "env-diffuse gpu before/after"
(gv "gpu_welcome_frame_dark_frac" >= 0.14
&& gv "gpu_welcome_frame_dark_frac" <= 0.19
&& gv "gpu_welcome_frame_mean_lum"
> gv "gpu_base_frame_mean_lum" +. 0.01
&& gv "gpu_welcome_frame_mean_lum"
< gv "gpu_base_frame_mean_lum" +. 0.03
&& gv "gpu_welcome_frame_bright_frac" >= 0.14
&& gv "gpu_welcome_frame_bright_frac" <= 0.16
&& gv "gpu_welcome_frame_shoulder_frac"
< gv "gpu_base_frame_shoulder_frac"
&& abs_float (gv "gpu_welcome_frame_mid_frac"
-. gv "gpu_base_frame_mid_frac")
<= 0.005
&& abs_float (gv "gpu_welcome_frame_core_frac"
-. gv "gpu_base_frame_core_frac")
<= 0.005
&& gv "gpu_welcome_frame_mean_lum"
>= gv "gpu_base_frame_mean_lum" -. 0.03
&& gv "gpu_welcome_frame_max_lum" > 0.99
&& gv "gpu_base_frame_max_lum" > 0.99
&& gv "gpu_bloom_added_mean_lum"
> gv "gpu_base_bloom_added_mean_lum"
&& abs_float (gv "gpu_welcome_frame_bright_frac"
-. gv "cpu_lightbuf_composite_bright_frac")
<= 0.002
&& abs_float (gv "gpu_welcome_frame_shoulder_frac"
-. gv "cpu_lightbuf_composite_shoulder_frac")
<= 0.002
&& abs_float (gv "gpu_welcome_frame_mid_frac"
-. gv "cpu_lightbuf_composite_mid_frac")
<= 0.002
&& abs_float (gv "gpu_welcome_frame_core_frac"
-. gv "cpu_lightbuf_composite_core_frac")
<= 0.002)
(Printf.sprintf
"mean %.4f->%.4f bright %.4f->%.4f dark %.4f->%.4f shoulder %.4f->%.4f mid %.4f->%.4f core %.4f->%.4f max %.4f->%.4f added %.4f->%.4f cpu_bright %.4f cpu_shoulder %.4f src_px %.0f src_max %.4f"
(gv "gpu_base_frame_mean_lum") (gv "gpu_welcome_frame_mean_lum")
(gv "gpu_base_frame_bright_frac") (gv "gpu_welcome_frame_bright_frac")
(gv "gpu_base_frame_dark_frac") (gv "gpu_welcome_frame_dark_frac")
(gv "gpu_base_frame_shoulder_frac") (gv "gpu_welcome_frame_shoulder_frac")
(gv "gpu_base_frame_mid_frac") (gv "gpu_welcome_frame_mid_frac")
(gv "gpu_base_frame_core_frac") (gv "gpu_welcome_frame_core_frac")
(gv "gpu_base_frame_max_lum") (gv "gpu_welcome_frame_max_lum")
(gv "gpu_base_bloom_added_mean_lum") (gv "gpu_bloom_added_mean_lum")
(gv "cpu_lightbuf_composite_bright_frac")
(gv "cpu_lightbuf_composite_shoulder_frac") (gv "cpu_bloom_source_px")
(gv "cpu_bloom_source_max_lum"));
    (* VSM LOD/clipmap: GPU mode-8 receiver counts = CPU footprint
       selection exact; CPU tagging/allocation/parent fallback +
       clipmap assignment clean (coarse GPU sampling blocked). *)
    check "vsm lod/clipmap gpu receivers = cpu, fallback clean"
      (gv "gpu_vsm_lod_receivers0" = gv "cpu_vsm_lod_receivers0"
       && gv "gpu_vsm_lod_receivers1" = gv "cpu_vsm_lod_receivers1"
       && gv "gpu_vsm_lod_receivers2" = gv "cpu_vsm_lod_receivers2"
       && gv "gpu_vsm_lod_receivers3" = gv "cpu_vsm_lod_receivers3"
       && gv "cpu_vsm_lod_receivers1" > 0.0 && gv "cpu_vsm_lod_tagged_total" > 0.0
       && gv "cpu_vsm_lod_tagged_total" < 106.0 && gv "cpu_vsm_lod_failed" = 0.0
       && gv "cpu_vsm_lod_fallback_resolved" > 0.0
       && gv "cpu_vsm_lod_fallback_missing" = 0.0 && gv "cpu_clipmap_is_clipmap" = 1.0
       && gv "cpu_clipmap_levels" > 0.0 && gv "cpu_clipmap_receivers1" > 0.0
       && gv "cpu_vsm_lod_valid" = 1.0)
      (Printf.sprintf
         "receivers %.0f/%.0f/%.0f/%.0f tagged %.0f parent %.0f alloc %.0f texels %.0f fallback %.0f/%.0f clipmap %.0f levels"
         (gv "gpu_vsm_lod_receivers0") (gv "gpu_vsm_lod_receivers1")
         (gv "gpu_vsm_lod_receivers2") (gv "gpu_vsm_lod_receivers3")
         (gv "cpu_vsm_lod_tagged_total") (gv "cpu_vsm_lod_parent_tagged")
         (gv "cpu_vsm_lod_allocated") (gv "cpu_vsm_lod_rendered_texels")
         (gv "cpu_vsm_lod_fallback_resolved") (gv "cpu_vsm_lod_fallback_missing")
         (gv "cpu_clipmap_levels"));
    ignore (check_ppm (gpu_prefix ^ "-welcome-lod.ppm") 854 480);
    ignore (check_ppm (gpu_prefix ^ "-welcome-base.ppm") 854 480);
    ignore (check_ppm (gpu_prefix ^ "-welcome-diffuse.ppm") 854 480);
    ignore (check_ppm (gpu_prefix ^ "-welcome-specular.ppm") 854 480);
    ignore (check_ppm (gpu_prefix ^ "-welcome-bloom.ppm")
              854 480);
    let (welcome_ppm, welcome_hlen) =
      check_ppm (gpu_prefix ^ "-welcome.ppm") 854 480 in
    let (class_ppm, class_hlen) =
      check_ppm (gpu_prefix ^ "-welcome-class.ppm") 854 480 in
    ignore (check_ppm (gpu_prefix ^ "-welcome-shadow.ppm")
              896 520);
    (* Soft-shadow viz PPM recount: B=floor mask, R/G=vis. *)
    let (soft_ppm, soft_hlen) =
      check_ppm (gpu_prefix ^ "-soft-shadow.ppm") 854 480 in
    let sfloor = ref 0 and spen = ref 0 in
    for i = 0 to 854 * 480 - 1 do
      if Char.code soft_ppm.[soft_hlen + i * 3 + 2] > 127 then begin
        incr sfloor;
        let r = Char.code soft_ppm.[soft_hlen + i * 3] in
        if r > 0 && r < 255 then incr spen
      end
    done;
    check "soft shadow ppm matches gpu stats"
      (float_of_int !sfloor = gv "gpu_soft_floor_px"
       && float_of_int !spen = gv "gpu_soft_penumbra_l_px")
      (Printf.sprintf "floor %d penumbra_l %d" !sfloor !spen);
    let (wsoft_ppm, wsoft_hlen) =
      check_ppm (gpu_prefix ^ "-welcome-soft.ppm") 854 480 in
    let wpen = ref 0 in
    for i = 0 to 854 * 480 - 1 do
      if Char.code wsoft_ppm.[wsoft_hlen + i * 3 + 2] > 127 then begin
        let r = Char.code wsoft_ppm.[wsoft_hlen + i * 3] in
        if r > 0 && r < 255 then incr wpen
      end
    done;
    check "welcome soft ppm matches gpu stats"
      (float_of_int !wpen = gv "gpu_welcome_soft_penumbra_l_px")
      (Printf.sprintf "penumbra_l %d" !wpen);
    (* Class PPM recount vs reported GPU stats. *)
    let cfloor = ref 0 and cshadow = ref 0 in
    for i = 0 to 854 * 480 - 1 do
      if Char.code class_ppm.[class_hlen + i * 3 + 2] > 127
      then begin
        incr cfloor;
        if Char.code class_ppm.[class_hlen + i * 3] > 100
        then incr cshadow
      end
    done;
    check "welcome class ppm matches gpu stats"
      (float_of_int !cfloor = gv "gpu_welcome_floor_px"
       && float_of_int !cshadow
          = gv "gpu_welcome_floor_shadow_any_px")
      (Printf.sprintf "floor %d shadow_any %d" !cfloor !cshadow);
    (* Bright/dark zone quantification, eevee frame vs
       bob traced welcome preview (traced spp4, the
       acceptance reference; eevee is not acceptance).
       ffmpeg is only the PNG decode step. *)
    let zone_stats ppm hlen =
      let n = 854 * 480 in
      let sum = ref 0. and bright = ref 0 and dark = ref 0 in
      let shoulder = ref 0 and mid = ref 0 and core = ref 0 in
      let quad = Array.make 4 0. in
      let bottom = ref 0. and bottom_dark = ref 0 in
      for i = 0 to n - 1 do
        let r = float_of_int (Char.code ppm.[hlen + i * 3])
                /. 255. in
        let g = float_of_int (Char.code ppm.[hlen + i * 3 + 1])
                /. 255. in
        let b = float_of_int (Char.code ppm.[hlen + i * 3 + 2])
                /. 255. in
        let y = 0.2126 *. r +. 0.7152 *. g +. 0.0722 *. b in
        sum := !sum +. y;
        if y > 0.5 then begin
          incr bright;
          if y <= 0.7 then incr shoulder
          else if y <= 0.9 then incr mid
          else incr core
        end;
        if y < 0.08 then incr dark;
        let x = i mod 854 and yy = i / 854 in
        let q = (if yy >= 240 then 2 else 0)
                + (if x >= 427 then 1 else 0) in
        quad.(q) <- quad.(q) +. y;
        if yy >= 360 then begin
          bottom := !bottom +. y;
          if y < 0.08 then incr bottom_dark
        end
      done;
      let nf = float_of_int n in
      (!sum /. nf, float_of_int !bright /. nf,
       float_of_int !dark /. nf,
       float_of_int !shoulder /. nf,
       float_of_int !mid /. nf,
       float_of_int !core /. nf,
       Array.map (fun v -> v /. (nf /. 4.)) quad,
       !bottom /. (nf /. 4.),
       float_of_int !bottom_dark /. (nf /. 4.))
    in
    let (emean, ebright, edark, eshoulder, emid, ecore,
         equad, ebottom, ebdark) =
      zone_stats welcome_ppm welcome_hlen in
    check "welcome ppm lum matches gpu stats"
      (abs_float (emean -. gv "gpu_welcome_frame_mean_lum")
       <= 0.01
       && abs_float (ebright
                     -. gv "gpu_welcome_frame_bright_frac")
          <= 0.01
       && abs_float (edark -. gv "gpu_welcome_frame_dark_frac")
          <= 0.01)
      (Printf.sprintf "mean %.4f bright %.4f dark %.4f"
         emean ebright edark);
    let bob_ppm_path = "build/eevee-light-bob-welcome.ppm" in
    let decode_code =
      Sys.command
        (Printf.sprintf
           "ffmpeg -v error -y -i %s %s"
           (Filename.quote "preview/png/playcanvas_welcome.png")
           (Filename.quote bob_ppm_path))
    in
    check "bob traced welcome decode (ffmpeg)" (decode_code = 0)
      (Printf.sprintf "exit %d" decode_code);
    if decode_code = 0 then begin
      let (bob_ppm, bob_hlen) = check_ppm bob_ppm_path 854 480 in
      let (bmean, bbright, bdark, bshoulder, bmid, bcore,
           bquad, bbottom, bbdark) =
        zone_stats bob_ppm bob_hlen in
      Printf.printf
        "bob_welcome_mean=%.4f bob_welcome_bright=%.4f bob_welcome_dark=%.4f bob_welcome_shoulder=%.4f bob_welcome_mid=%.4f bob_welcome_core=%.4f\n%!"
        bmean bbright bdark bshoulder bmid bcore;
      Printf.printf
        "eevee_welcome_mean=%.4f eevee_welcome_bright=%.4f eevee_welcome_dark=%.4f eevee_welcome_shoulder=%.4f eevee_welcome_mid=%.4f eevee_welcome_core=%.4f\n%!"
        emean ebright edark eshoulder emid ecore;
      Printf.printf
        "welcome_quad_eevee=%.4f,%.4f,%.4f,%.4f welcome_quad_bob=%.4f,%.4f,%.4f,%.4f\n%!"
        equad.(0) equad.(1) equad.(2) equad.(3)
        bquad.(0) bquad.(1) bquad.(2) bquad.(3);
      Printf.printf
        "welcome_bottom_eevee=%.4f/%.4f welcome_bottom_bob=%.4f/%.4f\n%!"
        ebottom ebdark bbottom bbdark;
      (* Vs bob traced (LTC amp refit s28_amp1): mean -0.25%, dark -0.32pp, TL gap -0.0002,
         bottom mean gap +0.0124 / bottom-dark gap +4.25pp bounded so shape regression fails. *)
check "eevee mean lum within 3% of bob traced"
(abs_float (emean -. bmean) <= 0.03 *. bmean)
(Printf.sprintf "eevee %.4f bob %.4f ratio %.4f"
emean bmean (emean /. bmean));
check "distribution vs bob (dark/TL/bottom gaps registered)"
(abs_float (ebright -. bbright) <= 0.02
&& abs_float (eshoulder -. bshoulder) <= 0.02
&& abs_float (emid -. bmid) <= 0.01
&& abs_float (ecore -. bcore) <= 0.01
&& abs_float (edark -. bdark) <= 0.008
&& abs_float (bquad.(0) -. equad.(0)) <= 0.01
&& ebottom -. bbottom >= 0.0
&& ebottom -. bbottom <= 0.014
&& ebdark >= 0.55
&& abs_float (bbdark -. ebdark) <= 0.045)
(Printf.sprintf
"bright %.4f/%.4f shoulder %.4f/%.4f mid %.4f/%.4f core %.4f/%.4f dark %.4f/%.4f TL %.4f/%.4f bottom %.4f/%.4f bottom_dark %.4f/%.4f"
ebright bbright eshoulder bshoulder emid bmid
ecore bcore edark bdark equad.(0) bquad.(0)
ebottom bbottom ebdark bbdark)
    end
  end;
  (* House rules inside the crate *)
  let files =
    [ "src/lib.rt"; "src/main.rt"; "src/light.rt"; "src/culling.rt"; "src/shadow.rt"; "src/cascade.rt"; "src/exec_culling.rt"; "src/exec_atlas.rt";
      "src/exec_shadowmap.rt"; "src/selftest.rt"; "src/gpu_shaders.rt"; "src/gpu_pass.rt"; "src/gpu_shadow.rt"; "src/gpu_culling.rt"; "src/gpu_main.rt";
      "src/welcome.rt"; "src/lighting_buffer.rt"; "src/ltc.rt"; "src/gpu_welcome.rt"; "src/gpu_welcome_stats.rt"; "src/gpu_welcome_shaders.rt";
      "src/gpu_welcome_atlas.rt"; "src/vsm.rt"; "src/bloom_feed.rt"; "src/bright_core.rt"; "src/gpu_bloom.rt"; "src/gpu_bloom_shaders.rt";
      "src/gpu_vsm.rt"; "src/gpu_vsm_shaders.rt"; "src/gpu_vsm_incremental.rt"; "src/soft_shadow.rt"; "src/gpu_soft_shadow.rt"; "src/mirror_reflect.rt";
      "src/factorial_stage9.rt"; "src/vsm_lod.rt"; "src/factorial_bottom.rt"; "src/env_diffuse.rt"; "src/factorial_amp.rt"; "src/cone_vis_audit.rt"; "src/gated_ltc.rt"; "src/ltc_low_audit.rt"; "src/ltc_high_audit.rt"; "src/ltc_high_stats.rt"; "src/horizon_fade.rt"; "probe.ml" ]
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
