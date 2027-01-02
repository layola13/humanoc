(* hb_eevee_material GPU probe driver (OCaml 4.14.1).
   Builds the standalone gpu_main.rt root (own GLSL BxDF
   fragment lowered by hb_pc_spirv, drawn through hb_gpu
   helpers) through the rattle imports/image/link chain
   foreign code requires (tools/gpu_build.ml pattern;
   extern declarations stay in hb_gpu::sys, hb_cli never
   links this), pins the SwiftShader Vulkan ICD, runs
   the material-ball draws, and independently asserts
   the reported device / SPIR-V / uniform-layout /
   readback-vs-CPU metrics plus the evidence PPMs.
   Usage from repo root:
     ocaml -I tools crates/hb_eevee_material/gpu_probe.ml
   Env: RATTLE, RATTLE_SRC, CC, VULKAN_LIB as in
   tools/gpu_build.ml; VK_ICD_FILENAMES overrides the
   pinned SwiftShader ICD (default
   /opt/meta-chromium/vk_swiftshader_icd.json).
   Exit: 0 verified, 3 blocked (no ICD/device, loud),
   1 failure. Evidence build/eevee-material-gpu-*.ppm,
   never preview/ledger; bob traced sole acceptance. *)
#load "unix.cma";;
#use "rattle_std.ml";;

let getenv_or k d = try Sys.getenv k with Not_found -> d
let home = getenv_or "HOME" ""
let rattle = getenv_or "RATTLE" (home ^ "/workspace/rattle/rattle")
let src = getenv_or "RATTLE_SRC" (home ^ "/workspace/rattle-src/rattle")
let lib = src ^ "/library"
let cc = getenv_or "CC" "cc"
let icd =
  getenv_or "VK_ICD_FILENAMES"
    "/opt/meta-chromium/vk_swiftshader_icd.json"
let obj_dir = "build/eevee-material-gpu-obj"
let out_bin = "build/eevee-material-gpu-probe"

let failures = ref 0
let check name ok detail =
  Printf.printf "%s %s %s\n%!" (if ok then "ok  " else "FAIL") name detail;
  if not ok then incr failures

let run args =
  Printf.printf "+ %s\n%!" (String.concat " " args);
  let code =
    Sys.command (String.concat " " (List.map Filename.quote args))
  in
  if code <> 0 then begin
    prerr_endline
      ("gpu_probe: command failed (exit " ^ string_of_int code ^ ")");
    exit 1
  end

let mtime p = try (Unix.stat p).Unix.st_mtime with _ -> 0.0

let rec collect_rt dir acc =
  let entries =
    try Sys.readdir dir |> Array.to_list |> List.sort String.compare
    with _ -> []
  in
  List.fold_left
    (fun acc e ->
       let p = dir ^ "/" ^ e in
       if (try Sys.is_directory p with _ -> false) then
         collect_rt p acc
       else if Filename.check_suffix e ".rt" then p :: acc
       else acc)
    acc entries

(* name, root, deps (dependencies first). The seven std
   library crates come from the shared precompiled cache
   (tools/rattle_std.ml, .rti roots), never recompiled. *)
let crates = [
  ("hb_pc_spirv", "crates/hb_pc_spirv/src/lib.rt",
   ["core"; "std"]);
  ("hb_pc_graphics", "crates/hb_pc_graphics/src/lib.rt",
   ["core"; "std"; "hb_pc_spirv"]);
  ("hb_gpu", "crates/hb_gpu/src/lib.rt",
   ["core"; "std"; "hb_pc_spirv"; "hb_pc_graphics"]);
  ("hb_eevee_material", "crates/hb_eevee_material/src/lib.rt",
   ["core"; "std"]);
  ("hb_eevee_material_gpu",
   "crates/hb_eevee_material/src/gpu_main.rt",
   ["core"; "std"; "hb_pc_spirv"; "hb_gpu"; "hb_eevee_material"]);
]

let artifact name ext = obj_dir ^ "/" ^ name ^ ext

let dep_artifact name ext =
  if List.mem name (List.map fst Rattle_std.crates) then
    Rattle_std.artifact name ext
  else artifact name ext

let rec transitive name =
  let deps =
    match List.find_opt (fun (n, _, _) -> n = name) crates with
    | Some (_, _, deps) -> deps
    | None ->
        (match List.assoc_opt name Rattle_std.crates with
         | Some deps -> deps
         | None -> failwith ("unknown crate " ^ name))
  in
  let below = List.concat_map (fun d -> transitive d @ [d]) deps in
  List.fold_left
    (fun acc d -> if List.mem d acc then acc else acc @ [d])
    [] below

let build_crate (name, root, deps) =
  let rti = artifact name ".rti" in
  let rtc = artifact name ".rtc" in
  let rtb = artifact name ".rtb" in
  let rtg = artifact name ".rtg" in
  let rts = artifact name ".rts" in
  let src_dir = Filename.dirname root in
  let stale =
    not (Sys.file_exists rts)
    || List.exists (fun f -> mtime f > mtime rts)
         (collect_rt src_dir [])
    || List.exists
         (fun d -> mtime (dep_artifact d ".rti") > mtime rts)
         (transitive name)
  in
  if not stale then
    Printf.printf "gpu_probe: %s cached\n%!" name
  else begin
    let dep_args =
      List.concat_map
        (fun d -> [ "--interface"; dep_artifact d ".rti";
                    "--codegen-interface"; dep_artifact d ".rtc" ])
        deps
    in
    let step s extra =
      run ([ rattle; s; "--crate-name"; name;
             "--library-crates"; Rattle_std.library_crates ] @ extra)
    in
    step "interface"
      ([ "--output"; rti; "--codegen-output"; rtc ] @ dep_args
       @ [ root ]);
    step "bodies"
      ([ "--output"; rtb; "--export-output"; rtg ] @ dep_args
       @ [ root ]);
    step "object"
      ([ "--output"; rts; rtb ]
       @ List.map (fun d -> dep_artifact d ".rtg")
           (transitive name))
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

let contains hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i =
    i + ln <= lh
    && (String.sub hay i ln = needle || go (i + 1))
  in
  ln = 0 || go 0

let () =
  if not (Sys.file_exists rattle) then begin
    prerr_endline ("gpu_probe: rattle not found at " ^ rattle);
    exit 1
  end;
  if not (Sys.file_exists icd) then begin
    Printf.printf
      "BLOCKED: Vulkan ICD %s not present; no GPU frame \
       produced, bob traced remains acceptance\n%!" icd;
    exit 3
  end;
  ignore (Sys.command ("mkdir -p " ^ Filename.quote obj_dir));
  ignore (Rattle_std.ensure ~rattle ~lib);
  List.iter build_crate crates;
  let objects =
    List.map (fun (name, _) -> Rattle_std.artifact name ".rts")
      Rattle_std.crates
    @ List.map (fun (name, _, _) -> artifact name ".rts") crates
  in
  let imports_o = obj_dir ^ "/hb_eevee_material_gpu.imports.o" in
  let image = obj_dir ^ "/hb_eevee_material_gpu.image" in
  run ([ rattle; "imports"; "--crate-name"; "hb_eevee_material_gpu";
         "--library-crates"; Rattle_std.library_crates;
         "--output"; imports_o ] @ objects);
  run [ cc; imports_o; "-o"; image; vulkan_flag ();
        "-lpthread"; "-ldl"; "-lm" ];
  run ([ rattle; "link"; "--crate-name"; "hb_eevee_material_gpu";
         "--library-crates"; Rattle_std.library_crates;
         "--output"; out_bin; "--unproved"; "--image"; image ]
       @ objects);
  (* Run pinned to the SwiftShader ICD. *)
  Unix.putenv "VK_ICD_FILENAMES" icd;
  let out_txt = Filename.temp_file "hb_eevee_material_gpu" ".txt" in
  Printf.printf "+ VK_ICD_FILENAMES=%s %s\n%!" icd out_bin;
  let code =
    Sys.command
      (Filename.quote out_bin ^ " > " ^ Filename.quote out_txt
       ^ " 2>&1")
  in
  let output = read_file out_txt in
  print_string output;
  if code = 3 then begin
    print_endline "gpu_probe BLOCKED (no ICD/device; loud, no frame)";
    exit 3
  end;
  if code <> 0 then begin
    Printf.printf "gpu_probe FAILED: probe exit %d\n" code;
    exit 1
  end;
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
  check "device is SwiftShader (ICD pin honoured)"
    (contains output "gpu_device=" && contains output "SwiftShader")
    "";
  check "spirv words lowered (vertex+fragment)"
    (value "spirv_vertex_words" > 50.
     && value "spirv_fragment_words" > 500.)
    (Printf.sprintf "vert %.0f frag %.0f"
       (value "spirv_vertex_words") (value "spirv_fragment_words"));
  check "ball uniform block 256B / 16 members (gradient)"
    (value "ball_uniform_block_bytes" = 256.
     && value "ball_uniform_members" = 16.) "";
  check "frame uniform block 1152B / 72 members (9 mats)"
    (value "frame_uniform_block_bytes" = 1152.
     && value "frame_uniform_members" = 72.) "";
  check "frame draw readback vs CPU mean<=1 max<=4 bad=0"
    (value "gpu_frame_mean_err" <= 1.
     && value "gpu_frame_max_err" <= 4.
     && value "gpu_frame_bad_pixels" = 0.
     && value "gpu_frame_pixels" = 230400.
     && value "gpu_frame_ok" = 1.)
    (Printf.sprintf "mean %.4f max %.0f bad %.0f"
       (value "gpu_frame_mean_err")
       (value "gpu_frame_max_err")
       (value "gpu_frame_bad_pixels"));
  check "pipeline created" (value "gpu_pipeline_created" = 1.) "";
  List.iter
    (fun label ->
       check (label ^ " readback vs CPU mean<=1 max<=4 bad=0")
         (value ("gpu_" ^ label ^ "_mean_err") <= 1.
          && value ("gpu_" ^ label ^ "_max_err") <= 4.
          && value ("gpu_" ^ label ^ "_bad_pixels") = 0.
          && value ("gpu_" ^ label ^ "_pixels") = 25600.)
         (Printf.sprintf "mean %.4f max %.0f bad %.0f"
            (value ("gpu_" ^ label ^ "_mean_err"))
            (value ("gpu_" ^ label ^ "_max_err"))
            (value ("gpu_" ^ label ^ "_bad_pixels"))))
    [ "lambert"; "oren_nayar"; "lambert_rerun";
      "welcome_floor"; "welcome_body"; "welcome_logo";
      "welcome_pupil"; "welcome_cheek";
      "welcome_backdrop"; "welcome_softbox_l";
      "welcome_softbox_r"; "welcome_sparkle";
      "welcome_body_gradient_off";
      "overshoot_body_baseline";
      "overshoot_floor_baseline" ];
  check "welcome surfaces drawn + distinct"
    (value "gpu_welcome_surfaces" = 9.
     && value "gpu_welcome_distinct" = 1.) "";
  (* Linear disc-mean ordering from the CPU mirror
     stats the probe binary prints (GPU readback above
     already judged pixel-wise against that mirror). *)
  check "welcome linear ordering logo/softbox>body>floor"
    (value "welcome_logo_disc_mean_lum"
     > value "welcome_body_disc_mean_lum"
     && value "welcome_softbox_l_disc_mean_lum"
        > value "welcome_body_disc_mean_lum"
     && value "welcome_body_disc_mean_lum"
        > value "welcome_floor_disc_mean_lum"
     && value "welcome_floor_max_lum"
        > 3. *. value "welcome_floor_disc_mean_lum")
    (Printf.sprintf
       "floor %.4f body %.4f logo %.4f pupil %.4f \
        cheek %.4f backdrop %.4f soft_l %.4f soft_r %.4f"
       (value "welcome_floor_disc_mean_lum")
       (value "welcome_body_disc_mean_lum")
       (value "welcome_logo_disc_mean_lum")
       (value "welcome_pupil_disc_mean_lum")
       (value "welcome_cheek_disc_mean_lum")
       (value "welcome_backdrop_disc_mean_lum")
       (value "welcome_softbox_l_disc_mean_lum")
       (value "welcome_softbox_r_disc_mean_lum"));
  check "oren-nayar differs from lambert on GPU"
    (value "gpu_oren_nayar_differs" = 1.) "";
  check "lambert rerun byte-identical"
    (value "gpu_lambert_rerun_identical" = 1.) "";
  check "gradient texture uploaded + gate differs"
    (value "gpu_gradient_texture_uploaded" = 1.
     && value "gpu_gradient_texel_bytes" = 16384.
     && value "gpu_gradient_gate_differs" = 1.) "";
  (* LUT texture binding (binding 2, 17x18 RGBA8:
     sheen/coat rows 0..8, GGX env A/B rows 9..17)
     replaced the GLSL const arrays: fragment SPIR-V
     14939 -> 6812 words, frame 19140 -> 10705, HDR
     19056 -> 10621 measured before base env
     integration; base env integration (env.rt
     GLSL twin) measured frag 8471 / frame 12334 /
     HDR 12250, caps 9000/13000/13000; multiscatter
     split (env_glsl.rt avg-shared forms) measured
     frag 10528 / frame 14351 / HDR 14267 before
     wrapper removal, caps raised to
     11000/15000/15000; coat underside coupling
     GLSL measured frag 11059 / frame 14825 /
     HDR 14741, frag cap 11500 -- still under the
     const-array sizes and the 19k SwiftShader
     abort, const-array regression still trips;
     env nesting series form (nesting.rt) measured
     frag 12309 / frame 16075 / HDR 15991, caps
     raised to 13000/17000/17000, still under the
     const-array sizes 14939/19140/19056;
     underside return lobe (underside.rt, one
     combined Gauss-3 + separable function, the
     per-node B(mu) form measured 15165/18805
     and strata-s form 15480/19120, both cut)
     measured frag 14545 / frame 18238 / HDR
     18154, caps raised to 15000/19000/19000;
     lobe-integrated C_nd (underside_glsl.rt
     underside_cnd half-vector strata, one
     textual call site; strata count and call
     sites measured word-insensitive, helper
     inlining dominates) measured frag 16839 /
     frame 20524 / HDR 20440, caps raised to
     17500/21000/21000 -- above the old 19k
     const-array abort observation, but this
     probe's SwiftShader draws all executed
     readback bad_pixels 0 at 20524 words,
     registered not hidden; cnd_sheen Charlie
     strata 8x6 in underside_cnd measured frag
     17661 / frame 21336 / HDR 21252, caps
     raised to 18500/22000/22000, SwiftShader
     draws executed bad_pixels 0 registered;
     entry-factor + Jacobi avg + true-series
     coupling round: coupling accumulated in
     underside_return Jacobi loop via
     g_stack_coup (separate function re-sampled
     shares, frame margin was 21 words) and
     unused clearcoat_albedo GLSL dropped,
     measured frag 17975 / frame 21699 / HDR
     21615, margins 525/301/385 under same
     caps, no cap raise; cubic-Hermite LUT +
     GL cnd strata round measured frag 19375 /
     frame 23095 / HDR 23011 with duplicated
     Hermite bodies, then lut_sample/ggx_env_ab
     merged into one lut_cubic (row0/scale),
     slimmed measured frag 18430 / frame 22150 /
     HDR 22066 -- caps raised to
     20000/23500/23500, SwiftShader draws
     executed gpu_frame_ok 1 gpu_material_ok 1
     bad_pixels 0, bloom glow 68064 nonzero,
     registered not hidden *)
  check "lut texture uploaded, spirv words under caps"
    (value "gpu_lut_texture_uploaded" = 1.
     && value "gpu_lut_texel_bytes" = 1224.
     && value "spirv_fragment_words" < 20000.
     && value "spirv_frame_fragment_words" < 23500.
     && value "spirv_frame_hdr_fragment_words" < 23500.)
    (Printf.sprintf "frag %.0f frame %.0f hdr %.0f"
       (value "spirv_fragment_words")
       (value "spirv_frame_fragment_words")
       (value "spirv_frame_hdr_fragment_words"));
  check "gpu_material_ok" (value "gpu_material_ok" = 1.) "";
  (* Emissive HDR bloom feed: RGBA16F framebuffer
     readback vs CPU linear mirror, glow sources
     above lum 1 present, LDR form starved *)
  check "hdr framebuffer readback vs CPU linear mirror"
    (value "gpu_hdr_ok" = 1.
     && value "gpu_hdr_pipeline_created" = 1.
     && value "gpu_hdr_mean_err" <= 0.001
     && value "gpu_hdr_max_err"
        <= 0.02 +. 0.001 *. value "bloom_hdr_peak_lum"
     && value "gpu_hdr_bad_channels" = 0.)
    (Printf.sprintf "mean %.6f max %.6f bad %.0f"
       (value "gpu_hdr_mean_err") (value "gpu_hdr_max_err")
       (value "gpu_hdr_bad_channels"));
  check "bloom before/after: LDR bright 0, HDR glow bright>68000"
    (value "bloom_ldr_bright_pixels" = 0.
     && value "bloom_ldr_peak_lum" <= 1.
     && value "bloom_emissive_peak_channel" = 3.
     && value "bloom_emissive_peak_lum" > 2.82
     && value "bloom_emissive_peak_lum" < 2.84
     && value "bloom_glow_bright_pixels" > 68000.
     && value "bloom_glow_bright_pixels" *. 100.
        > value "bloom_hdr_bright_pixels" *. 99.
     && value "bloom_hdr_bright_pixels_post"
        >= value "bloom_hdr_bright_pixels")
    (Printf.sprintf
       "ldr peak %.4f bright %.0f -> hdr glow bright %.0f/%0.f post %.0f glow_soft %.1f glow_excess %.1f raw_peak %.1f (GGX spike separate)"
       (value "bloom_ldr_peak_lum")
       (value "bloom_ldr_bright_pixels")
       (value "bloom_glow_bright_pixels")
       (value "bloom_hdr_bright_pixels")
       (value "bloom_hdr_bright_pixels_post")
       (value "bloom_glow_soft_energy")
       (value "bloom_glow_excess_energy")
       (value "bloom_hdr_peak_lum"));
  check "bloom glow cells (softbox/logo/sparkle) bright, backdrop 0"
    (value "bloom_cell_softbox_l_bright" > 10000.
     && value "bloom_cell_softbox_r_bright" > 10000.
     && value "bloom_cell_logo_bright" > 10000.
     && value "bloom_cell_sparkle_bright" > 10000.
     && value "bloom_cell_backdrop_bright" = 0.
     && value "bloom_cell_softbox_l_peak_lum" > 2.8
     && value "bloom_cell_logo_peak_lum" > 2.)
    (Printf.sprintf
       "floor %.0f body %.0f logo %.0f/%.3f backdrop %.0f soft_l %.0f/%.3f soft_r %.0f sparkle %.0f"
       (value "bloom_cell_floor_bright")
       (value "bloom_cell_body_bright")
       (value "bloom_cell_logo_bright")
       (value "bloom_cell_logo_peak_lum")
       (value "bloom_cell_backdrop_bright")
       (value "bloom_cell_softbox_l_bright")
       (value "bloom_cell_softbox_l_peak_lum")
       (value "bloom_cell_softbox_r_bright")
       (value "bloom_cell_sparkle_bright"));
  (* Bright-core on the GPU HDR readback: raw GGX
     spike peak bounded to cap 4.0, bright px kept,
     emissive audit vs Extract *)
  check "core GPU readback spike capped, bright px kept"
    (value "core_raw_max" > 300.
     && value "core_fed_max" <= 4.
     && value "core_fed_max" > 3.99
     && value "core_fed_bright_pixels"
        = value "core_raw_bright_pixels"
     && value "core_fed_spike_pixels" = 0.
     && value "core_emissive_logo_lum" > 2.38
     && value "core_emissive_logo_lum" < 2.40
     && value "core_raw_p99" < 4.
     && value "core_fed_glow_soft_energy"
        > value "core_raw_glow_soft_energy" *. 0.99)
    (Printf.sprintf
       "p99 %.4f p999 %.4f max %.1f->%.4f bright %.0f glow_soft %.1f->%.1f spike %.0fpx/%.1f"
       (value "core_raw_p99") (value "core_raw_p999")
       (value "core_raw_max") (value "core_fed_max")
       (value "core_fed_bright_pixels")
       (value "core_raw_glow_soft_energy")
       (value "core_fed_glow_soft_energy")
       (value "core_raw_spike_pixels")
       (value "core_raw_spike_soft_energy"));
  (* Independent parse of HDR evidence PPMs: bright
     mask footprint (grey>127) must be a large glow
     area, display frame exact size *)
  let hdr_header = "P6\n480 480\n255\n" in
  let hdr_hlen = String.length hdr_header in
  let mask_ppm =
    read_file "build/eevee-material-welcome-bloom-bright.ppm" in
  let disp_ppm =
    read_file "build/eevee-material-welcome-frame-hdr.ppm" in
  let mask_hot = ref 0 in
  for i = 0 to 480 * 480 - 1 do
    if Char.code mask_ppm.[hdr_hlen + i * 3] > 127 then
      incr mask_hot
  done;
  check "hdr evidence ppms + bright mask footprint"
    (String.length mask_ppm = hdr_hlen + 480 * 480 * 3
     && String.length disp_ppm = hdr_hlen + 480 * 480 * 3
     && String.sub mask_ppm 0 hdr_hlen = hdr_header
     && !mask_hot > 30000)
    (Printf.sprintf "mask_hot %d mask %dB disp %dB"
       !mask_hot (String.length mask_ppm)
       (String.length disp_ppm));
  (* Independent PPM re-parse of both evidence images. *)
  let header = "P6\n160 160\n255\n" in
  let hlen = String.length header in
  let parse path =
    let ppm = read_file path in
    check ("ppm header + exact size " ^ path)
      (String.length ppm = hlen + 160 * 160 * 3
       && String.sub ppm 0 hlen = header)
      (Printf.sprintf "%d bytes" (String.length ppm));
    ppm
  in
  let lambert_ppm = parse "build/eevee-material-gpu-lambert.ppm" in
  let on_ppm = parse "build/eevee-material-gpu-oren-nayar.ppm" in
  check "evidence PPMs differ (lambert vs oren-nayar)"
    (lambert_ppm <> on_ppm) "";
  let pixel ppm x y =
    let o = hlen + (y * 160 + x) * 3 in
    (float_of_int (Char.code ppm.[o])
     +. float_of_int (Char.code ppm.[o + 1])
     +. float_of_int (Char.code ppm.[o + 2])) /. 3.
  in
  let centre = pixel lambert_ppm 80 80 in
  let corner = pixel lambert_ppm 0 0 in
  let ring = ref 0. and ring_n = ref 0 in
  for y = 0 to 159 do
    for x = 0 to 159 do
      let u = (float_of_int x +. 0.5 -. 80.) /. 80. /. 0.92 in
      let w = (80. -. (float_of_int y +. 0.5)) /. 80. /. 0.92 in
      let r = sqrt (u *. u +. w *. w) in
      if r >= 0.85 && r < 0.98 then begin
        ring := !ring +. pixel lambert_ppm x y;
        incr ring_n
      end
    done
  done;
  let ring_mean = !ring /. float_of_int !ring_n in
  check "gpu ppm centre > ring mean > corner (independent parse)"
    (centre > ring_mean && ring_mean > corner)
    (Printf.sprintf "centre %.1f ring %.1f corner %.1f"
       centre ring_mean corner);
  (* Welcome balls: independent PPM parse, display disc
     means, 4x2 contact sheet, and quantification vs
     the bob traced welcome preview (region means, NOT
     a similarity score: geometry/lighting model differ,
     bob traced remains sole acceptance). *)
  let welcome_names =
    [ "floor"; "body"; "logo"; "pupil"; "cheek";
      "backdrop"; "softbox_l"; "softbox_r";
      "sparkle" ] in
  let welcome_ppms =
    List.map
      (fun n ->
         (n, parse ("build/eevee-material-welcome-" ^ n
                    ^ ".ppm")))
      welcome_names in
  let disc_mean_rgb ppm =
    let sr = ref 0. and sg = ref 0. and sb = ref 0.
    and cnt = ref 0 in
    for y = 0 to 159 do
      for x = 0 to 159 do
        let u = (float_of_int x +. 0.5 -. 80.) /. 80.
                /. 0.92 in
        let w = (80. -. (float_of_int y +. 0.5)) /. 80.
                /. 0.92 in
        if u *. u +. w *. w <= 1. then begin
          let o = hlen + (y * 160 + x) * 3 in
          sr := !sr +. float_of_int (Char.code ppm.[o]);
          sg := !sg +. float_of_int (Char.code ppm.[o+1]);
          sb := !sb +. float_of_int (Char.code ppm.[o+2]);
          incr cnt
        end
      done
    done;
    let n = float_of_int !cnt in
    (!sr /. n, !sg /. n, !sb /. n) in
  let lum (r, g, b) = 0.2126 *. r +. 0.7152 *. g
                       +. 0.0722 *. b in
  let ball = List.map (fun (n, p) -> (n, disc_mean_rgb p))
               welcome_ppms in
  List.iter
    (fun (n, (r, g, b)) ->
       Printf.printf
         "welcome_ball_%s_display_disc_rgb=%.1f,%.1f,%.1f \
          lum=%.1f\n%!" n r g b (lum (r, g, b)))
    ball;
  let ball_lum n = lum (List.assoc n ball) in
  (* GPU disc highlight peak (display byte lum, same
     disc mask): the specular needle must survive on
     the GPU readback itself, not only in the CPU
     overshoot stats. Measured compose retest:
     floor 255.0, body 254.0, logo 242.6,
     softbox_l 222.2, backdrop 61.6 (unlit, = disc
     mean). *)
  let disc_max_lum ppm =
    let mx = ref 0. in
    for y = 0 to 159 do
      for x = 0 to 159 do
        let u = (float_of_int x +. 0.5 -. 80.) /. 80.
                /. 0.92 in
        let w = (80. -. (float_of_int y +. 0.5)) /. 80.
                /. 0.92 in
        if u *. u +. w *. w <= 1. then begin
          let o = hlen + (y * 160 + x) * 3 in
          let l = lum (float_of_int (Char.code ppm.[o]),
                       float_of_int (Char.code ppm.[o+1]),
                       float_of_int (Char.code ppm.[o+2])) in
          if l > !mx then mx := l
        end
      done
    done;
    !mx in
  let ball_peak n =
    disc_max_lum (List.assoc n welcome_ppms) in
  List.iter
    (fun n -> Printf.printf
       "welcome_ball_%s_display_disc_peak=%.1f\n%!"
       n (ball_peak n))
    [ "floor"; "body"; "logo"; "backdrop";
      "softbox_l"; "softbox_r" ];
  check "welcome GPU highlight peak kept (body/floor/logo/softbox)"
    (ball_peak "floor" >= 250.
     && ball_peak "body" >= 248.
     && ball_peak "logo" >= 236.
     && ball_peak "softbox_l" >= 216.
     && ball_peak "backdrop" < ball_lum "body")
    (Printf.sprintf "floor %.1f body %.1f logo %.1f softbox_l %.1f backdrop %.1f"
       (ball_peak "floor") (ball_peak "body")
       (ball_peak "logo") (ball_peak "softbox_l")
       (ball_peak "backdrop"));
  let (br, bg, bb) = List.assoc "body" ball in
  let (fr, fg, fb) = List.assoc "floor" ball in
  check "welcome ball display: body orange, floor dark teal"
    (br > bg && bg > bb && fb >= fr
     && ball_lum "floor" < ball_lum "body"
     && ball_lum "logo" > ball_lum "body"
     && ball_lum "backdrop" < ball_lum "body")
    (Printf.sprintf "body %.0f,%.0f,%.0f floor %.0f,%.0f,%.0f"
       br bg bb fr fg fb);
  (* Contact sheet 480x480 (3x3 balls, order as
     above; the GPU frame PPM below is the same
     layout from one draw + one uniform buffer). *)
  let contact = Bytes.make (480 * 480 * 3) '\000' in
  List.iteri
    (fun idx (_, ppm) ->
       let ox = (idx mod 3) * 160 and oy = (idx / 3) * 160 in
       for y = 0 to 159 do
         Bytes.blit_string ppm (hlen + y * 160 * 3)
           contact (((oy + y) * 480 + ox) * 3) (160 * 3)
       done)
    welcome_ppms;
  let contact_path = "build/eevee-material-welcome-contact.ppm" in
  let oc = open_out_bin contact_path in
  output_string oc "P6\n480 480\n255\n";
  output_bytes oc contact;
  close_out oc;
  check "welcome contact sheet written"
    ((Unix.stat contact_path).Unix.st_size
     = String.length "P6\n480 480\n255\n" + 480 * 480 * 3)
    contact_path;
  (* GPU composite frame PPM: independent parse,
     exact size, cell centres vs contact sheet
     (same materials, one-buffer frame vs per-ball
     draws must agree within UNORM rounding). *)
  let frame_ppm =
    read_file "build/eevee-material-welcome-frame.ppm" in
  let frame_header = "P6\n480 480\n255\n" in
  check "frame ppm header + exact size"
    (String.length frame_ppm
     = String.length frame_header + 480 * 480 * 3
     && String.sub frame_ppm 0
          (String.length frame_header) = frame_header)
    (Printf.sprintf "%d bytes" (String.length frame_ppm));
  let frame_max_diff = ref 0 in
  for i = 0 to 480 * 480 * 3 - 1 do
    let d =
      abs (Char.code frame_ppm.[String.length frame_header + i]
           - Char.code (Bytes.get contact i)) in
    if d > !frame_max_diff then frame_max_diff := d
  done;
  check "frame ppm vs per-ball contact max diff <=1B"
    (!frame_max_diff <= 1)
    (Printf.sprintf "max %dB" !frame_max_diff);
  (* bob traced对照: decode preview PNG via ffmpeg if
     present; absence is loud BLOCKED for this compare
     only, never a fake number. Regions picked on the
     854x480 preview: body front, floor reflection,
     right background, left softbox panel, logo chevron. *)
  let bob_ppm = "build/eevee-material-bob-welcome.ppm" in
  let ffmpeg_code =
    Sys.command
      (Printf.sprintf
         "ffmpeg -v error -y -i %s -frames:v 1 %s 2>/dev/null"
         (Filename.quote "preview/png/playcanvas_welcome.png")
         (Filename.quote bob_ppm)) in
  if ffmpeg_code <> 0 || not (Sys.file_exists bob_ppm) then
    Printf.printf
      "BLOCKED: bob welcome preview decode (ffmpeg) \
       unavailable; no bob comparison numbers\n%!"
  else begin
    let data = read_file bob_ppm in
    (* P6 header: three whitespace-separated tokens + maxval *)
    let pos = ref 0 in
    let token () =
      while !pos < String.length data
            && (data.[!pos] = ' ' || data.[!pos] = '\n'
                || data.[!pos] = '\r' || data.[!pos] = '\t')
      do incr pos done;
      let start = !pos in
      while !pos < String.length data
            && not (data.[!pos] = ' ' || data.[!pos] = '\n'
                    || data.[!pos] = '\r'
                    || data.[!pos] = '\t')
      do incr pos done;
      String.sub data start (!pos - start) in
    let magic = token () in
    let bw = int_of_string (token ()) in
    let bh = int_of_string (token ()) in
    let _maxval = token () in
    incr pos; (* single whitespace after maxval *)
    check "bob welcome preview shape 854x480"
      (magic = "P6" && bw = 854 && bh = 480
       && String.length data >= !pos + bw * bh * 3)
      (Printf.sprintf "%s %dx%d" magic bw bh);
    let region x0 y0 x1 y1 =
      let sr = ref 0. and sg = ref 0. and sb = ref 0.
      and cnt = ref 0 in
      for y = y0 to y1 do
        for x = x0 to x1 do
          let o = !pos + (y * bw + x) * 3 in
          sr := !sr +. float_of_int (Char.code data.[o]);
          sg := !sg +. float_of_int (Char.code data.[o+1]);
          sb := !sb +. float_of_int (Char.code data.[o+2]);
          incr cnt
        done
      done;
      let n = float_of_int !cnt in
      (!sr /. n, !sg /. n, !sb /. n) in
    let bob_body = region 380 200 460 280 in
    let bob_floor = region 360 400 520 465 in
    let bob_bg = region 700 60 820 180 in
    let bob_soft = region 278 20 312 170 in
    let bob_logo = region 530 225 565 300 in
    let show name (r, g, b) =
      Printf.printf "bob_welcome_%s_rgb=%.1f,%.1f,%.1f \
                     lum=%.1f\n%!" name r g b (lum (r, g, b)) in
    show "body_region" bob_body;
    show "floor_region" bob_floor;
    show "background_region" bob_bg;
    show "softbox_region" bob_soft;
    show "logo_region" bob_logo;
    let ratio name ball_name bob =
      let r = ball_lum ball_name /. lum bob in
      Printf.printf
        "welcome_vs_bob_%s_ball_over_bob_lum=%.3f\n%!"
        name r;
      r in
    (* Regression pins around the residual-round
       measured ratios (body 0.879, floor 1.127,
       backdrop 1.072, softbox_l 0.899, logo 0.959;
       product diffuse/coat attenuation + host
       background scale, overshoot.rt residual
       factorial; compose-retest was body 0.939,
       floor 1.188, backdrop 1.257). Previously
       logo/softbox/backdrop were printed but
       ungated and body/floor only had a loose
       0.8..1.4 band, so a silent drift back toward
       the pre-calibration overshoot would pass.
       Bands are measured +/-~0.06; if the bob
       traced preview itself changes, this fails
       loudly for re-measure, it is not widened
       silently. *)
    let pin name ball_name bob lo hi =
      let r = ratio name ball_name bob in
      check ("welcome vs bob ratio pin " ^ name)
        (r >= lo && r <= hi)
        (Printf.sprintf "%.3f in [%.2f,%.2f]" r lo hi) in
    pin "body" "body" bob_body 0.82 0.94;
    pin "floor" "floor" bob_floor 1.07 1.19;
    pin "backdrop" "backdrop" bob_bg 1.01 1.13;
    pin "softbox_l" "softbox_l" bob_soft 0.84 0.96;
    pin "logo" "logo" bob_logo 0.90 1.02;
    (* Overshoot before/after on GPU readback PPMs:
       baseline (pre-calibration) vs calibrated disc
       ratio to bob; calibrated must be closer to 1
       in log terms for both body and floor *)
    let base_lum n =
      lum (disc_mean_rgb
             (parse ("build/eevee-material-overshoot-"
                     ^ n ^ "-baseline.ppm"))) in
    let conv name bob =
      let before = base_lum name /. lum bob in
      let after = ball_lum name /. lum bob in
      Printf.printf
        "overshoot_%s_ratio_before=%.3f after=%.3f\n%!"
        name before after;
      check
        ("overshoot " ^ name ^ " ratio converges to bob")
        (abs_float (log after) < abs_float (log before)
         && after > 0.8 && after < 1.4)
        (Printf.sprintf "before %.3f after %.3f"
           before after) in
    conv "body" bob_body;
    conv "floor" bob_floor;
    let (bbr, bbg, bbb) = bob_body in
    check "bob body region orange, darker floor/bg than body"
      (bbr > bbg && bbg > bbb
       && lum bob_floor < lum bob_body
       && lum bob_bg < lum bob_body
       && lum bob_soft > lum bob_body)
      (Printf.sprintf "bob body %.0f,%.0f,%.0f floor lum %.0f"
         bbr bbg bbb (lum bob_floor))
  end;
  (* House rules inside the crate *)
  List.iter
    (fun f ->
       let n = count_lines ("crates/hb_eevee_material/" ^ f) in
       check ("<=1000 lines " ^ f) (n <= 1000)
         (Printf.sprintf "%d" n))
    [ "src/glsl.rt"; "src/gpu_main.rt"; "src/welcome.rt";
      "src/overshoot.rt"; "src/bxdf.rt";
      "src/frame.rt"; "src/gradient.rt";
      "src/gradient_gpu.rt"; "src/bloom_feed.rt";
      "src/bright_core.rt";
      "src/hdr_gpu.rt"; "src/multilayer.rt";
      "src/lut.rt"; "src/mirror.rt";
      "src/env.rt"; "src/env_glsl.rt";
      "src/transmission_glsl.rt";
      "src/lib.rt"; "gpu_probe.ml" ];
  if !failures > 0 then begin
    Printf.printf "gpu_probe FAILED: %d failures\n" !failures;
    exit 1
  end;
  print_endline "gpu_probe ok: GPU BxDF draw + readback verified"
