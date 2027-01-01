(* hb_eevee_material GPU probe driver (OCaml 4.14.1).
   Builds the standalone transmission_main.rt root (own GLSL transmission
   fragment lowered by hb_pc_spirv, drawn through hb_gpu
   helpers) through the rattle imports/image/link chain
   foreign code requires (tools/gpu_build.ml pattern;
   extern declarations stay in hb_gpu::sys, hb_cli never
   links this), pins the SwiftShader Vulkan ICD, runs
   the car-glass refraction draws, and independently asserts
   the reported device / SPIR-V / uniform-layout /
   readback-vs-CPU metrics plus the evidence PPMs.
   Usage from repo root:
     ocaml -I tools crates/hb_eevee_material/transmission_probe.ml
   Env: RATTLE, RATTLE_SRC, CC, VULKAN_LIB as in
   tools/gpu_build.ml; VK_ICD_FILENAMES overrides the
   pinned SwiftShader ICD (default
   /opt/meta-chromium/vk_swiftshader_icd.json).
   Exit: 0 verified, 3 blocked (no ICD/device, loud),
   1 failure. Evidence build/eevee-material-transmission-*.ppm,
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
let obj_dir = "build/eevee-material-transmission-obj"
let out_bin = "build/eevee-material-transmission-probe"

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
      ("transmission_probe: command failed (exit " ^ string_of_int code ^ ")");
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
  ("hb_eevee_material_transmission",
   "crates/hb_eevee_material/src/transmission_main.rt",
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
    Printf.printf "transmission_probe: %s cached\n%!" name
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
    prerr_endline ("transmission_probe: rattle not found at " ^ rattle);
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
  let imports_o = obj_dir ^ "/hb_eevee_material_transmission.imports.o" in
  let image = obj_dir ^ "/hb_eevee_material_transmission.image" in
  run ([ rattle; "imports"; "--crate-name"; "hb_eevee_material_transmission";
         "--library-crates"; Rattle_std.library_crates;
         "--output"; imports_o ] @ objects);
  run [ cc; imports_o; "-o"; image; vulkan_flag ();
        "-lpthread"; "-ldl"; "-lm" ];
  run ([ rattle; "link"; "--crate-name"; "hb_eevee_material_transmission";
         "--library-crates"; Rattle_std.library_crates;
         "--output"; out_bin; "--unproved"; "--image"; image ]
       @ objects);
  (* Run pinned to the SwiftShader ICD. *)
  Unix.putenv "VK_ICD_FILENAMES" icd;
  let out_txt = Filename.temp_file "hb_eevee_material_transmission" ".txt" in
  Printf.printf "+ VK_ICD_FILENAMES=%s %s\n%!" icd out_bin;
  let code =
    Sys.command
      (Filename.quote out_bin ^ " > " ^ Filename.quote out_txt
       ^ " 2>&1")
  in
  let output = read_file out_txt in
  print_string output;
  if code = 3 then begin
    print_endline "transmission_probe BLOCKED (no ICD/device; loud, no frame)";
    exit 3
  end;
  if code <> 0 then begin
    Printf.printf "transmission_probe FAILED: probe exit %d\n" code;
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
    (contains output "gpu_device="
     && contains output "SwiftShader") "";
  check "spirv words lowered (vertex+transmission fragment)"
    (value "spirv_vertex_words" > 50.
     && value "spirv_transmission_fragment_words" > 500.)
    (Printf.sprintf "vert %.0f frag %.0f"
       (value "spirv_vertex_words")
       (value "spirv_transmission_fragment_words"));
  check "transmission uniform block 192B / 12 members"
    (value "transmission_uniform_block_bytes" = 192.
     && value "transmission_uniform_members" = 12.) "";
  check "backdrop texture uploaded 512x288 RGBA"
    (value "gpu_backdrop_texture_uploaded" = 1.
     && value "gpu_backdrop_texel_bytes" = 589824.) "";
  (* Transmission R/T LUT binding-2 texture truly
     uploaded/sampled; grazing rough shares passive *)
  check "transmission LUT texture uploaded 17x40, shares passive"
    (value "gpu_trans_lut_texture_uploaded" = 1.
     && value "gpu_trans_lut_texel_bytes" = 2720.
     && value "transmission_lut_t_graze_rough" > 0.6
     && value "transmission_lut_r_graze_rough"
        +. value "transmission_lut_t_graze_rough" <= 1.)
    (Printf.sprintf "R %.4f T %.4f"
       (value "transmission_lut_r_graze_rough")
       (value "transmission_lut_t_graze_rough"));
  List.iter
    (fun label ->
       check (label ^ " 854x480 readback vs CPU mean<=1 max<=4 bad=0")
         (value ("gpu_" ^ label ^ "_mean_err") <= 1.
          && value ("gpu_" ^ label ^ "_max_err") <= 4.
          && value ("gpu_" ^ label ^ "_bad_pixels") = 0.
          && value ("gpu_" ^ label ^ "_pixels") = 409920.)
         (Printf.sprintf "mean %.4f max %.0f bad %.0f"
            (value ("gpu_" ^ label ^ "_mean_err"))
            (value ("gpu_" ^ label ^ "_max_err"))
            (value ("gpu_" ^ label ^ "_bad_pixels"))))
    [ "transmission_car"; "transmission_opaque";
      "transmission_ior_one"; "transmission_rough";
      "transmission_volume"; "transmission_volume_off";
      "transmission_thin"; "transmission_thin_off";
      "transmission_multilayer";
      "transmission_multilayer_off";
      "transmission_multilayer_rough";
      "transmission_multilayer_tir";
      "transmission_car_rerun" ];
  check "negative probes differ + rerun identical"
    (value "gpu_transmission_opaque_differs" = 1.
     && value "gpu_transmission_ior_one_differs" = 1.
     && value "gpu_transmission_rough_differs" = 1.
     && value "gpu_transmission_volume_differs" = 1.
     && value "gpu_transmission_volume_off_identical" = 1.
     && value "gpu_transmission_thin_differs" = 1.
     && value "gpu_transmission_thin_off_identical" = 1.
     && value "gpu_transmission_multilayer_differs" = 1.
     && value "gpu_transmission_multilayer_off_identical" = 1.
     && value "gpu_transmission_multilayer_rough_differs" = 1.
     && value "gpu_transmission_multilayer_tir_differs" = 1.
     && value "gpu_transmission_rerun_identical" = 1.) "";
  check "volume attenuation: centre<rim, red most, car=1"
    (value "transmission_car_attenuation_mean_lum" = 1.
     && value "transmission_attenuation_mean_lum" < 1.
     && value "transmission_attenuation_center_r"
        < value "transmission_attenuation_rim_r"
     && value "transmission_attenuation_center_r"
        < value "transmission_attenuation_center_b"
     && value "transmission_attenuation_center_b"
        < value "transmission_attenuation_center_g"
     && value "transmission_volume_inside_mean_lum"
        < value "transmission_inside_mean_lum")
    (Printf.sprintf
       "mean T %.4f centre (%.4f,%.4f,%.4f) rim_r %.4f \
        inside lum %.4f->%.4f"
       (value "transmission_attenuation_mean_lum")
       (value "transmission_attenuation_center_r")
       (value "transmission_attenuation_center_g")
       (value "transmission_attenuation_center_b")
       (value "transmission_attenuation_rim_r")
       (value "transmission_inside_mean_lum")
       (value "transmission_volume_inside_mean_lum"));
  check "thin slab: offset exactly 0, inside lum sane"
    (value "transmission_thin_mean_offset_px" = 0.
     && value "transmission_thin_inside_mean_lum" > 0.
     && value "transmission_thin_inside_mean_lum"
        < value "transmission_inside_mean_lum" *. 1.5)
    (Printf.sprintf "offset %.4fpx inside lum %.4f (car %.4f)"
       (value "transmission_thin_mean_offset_px")
       (value "transmission_thin_inside_mean_lum")
       (value "transmission_inside_mean_lum"));
  (* Multi-layer audit: R+T+absorbed+trapped = 1
     for the smooth, rough and hollow-core TIR
     stacks; absorbed > 0 only with the teal core;
     TIR fraction strictly inside (0,1) for the
     hollow core and 0 for the flint core; rough
     stack sigma up and transmitted std down. *)
  let audit prefix =
    value (prefix ^ "_stack_r_mean")
    +. value (prefix ^ "_stack_t_mean")
    +. value (prefix ^ "_stack_absorbed_mean")
    +. value (prefix ^ "_stack_trapped_mean")
  in
  check "multilayer audit R+T+absorbed+trapped=1"
    (abs_float (audit "transmission_multilayer" -. 1.) < 0.001
     && abs_float (audit "transmission_multilayer_rough" -. 1.)
        < 0.001
     && abs_float (audit "transmission_multilayer_tir" -. 1.)
        < 0.001
     && value "transmission_multilayer_stack_absorbed_mean" > 0.
     && value "transmission_multilayer_stack_r_mean" > 0.04
     && value "transmission_multilayer_stack_t_mean" > 0.5
     && value "transmission_multilayer_stack_t_mean" < 0.95
     && value "transmission_multilayer_stack_interfaces_mean"
        > 3.
     && value "transmission_multilayer_stack_interfaces_mean"
        < 4.
     && value "transmission_multilayer_stack_tir_fraction" = 0.)
    (Printf.sprintf
       "R %.4f T %.4f abs %.4f trapped %.6f iface %.3f         sigma %.4f offset %.2fpx inside lum %.4f"
       (value "transmission_multilayer_stack_r_mean")
       (value "transmission_multilayer_stack_t_mean")
       (value "transmission_multilayer_stack_absorbed_mean")
       (value "transmission_multilayer_stack_trapped_mean")
       (value "transmission_multilayer_stack_interfaces_mean")
       (value "transmission_multilayer_stack_sigma_t_mean")
       (value "transmission_multilayer_mean_offset_px")
       (value "transmission_multilayer_inside_mean_lum"));
  check "multilayer rough frosts + hollow-core TIR band"
    (value "transmission_multilayer_rough_stack_sigma_t_mean"
     > value "transmission_multilayer_stack_sigma_t_mean"
     && value "transmission_multilayer_rough_transmitted_lum_std"
        < value "transmission_multilayer_transmitted_lum_std"
     && value
          "transmission_multilayer_rough_transmitted_mean_lum"
        > 0.7
          *. value "transmission_multilayer_transmitted_mean_lum"
     && value "transmission_multilayer_tir_stack_tir_fraction"
        > 0.01
     && value "transmission_multilayer_tir_stack_tir_fraction"
        < 0.9
     && value "transmission_multilayer_tir_stack_absorbed_mean"
        = 0.)
    (Printf.sprintf
       "sigma %.4f->%.4f trans std %.4f->%.4f mean %.4f->%.4f         tir frac %.4f tir R %.4f T %.4f"
       (value "transmission_multilayer_stack_sigma_t_mean")
       (value "transmission_multilayer_rough_stack_sigma_t_mean")
       (value "transmission_multilayer_transmitted_lum_std")
       (value "transmission_multilayer_rough_transmitted_lum_std")
       (value "transmission_multilayer_transmitted_mean_lum")
       (value
          "transmission_multilayer_rough_transmitted_mean_lum")
       (value "transmission_multilayer_tir_stack_tir_fraction")
       (value "transmission_multilayer_tir_stack_r_mean")
       (value "transmission_multilayer_tir_stack_t_mean"));
  check "BTDF lobe spreads: rough peak down, mean up"
    (value "transmission_btdf_peak_lum"
     > value "transmission_rough_btdf_peak_lum"
     && value "transmission_rough_btdf_mean_lum"
        > value "transmission_btdf_mean_lum"
     && value "transmission_rough_btdf_mean_lum" > 0.)
    (Printf.sprintf
       "smooth peak %.4f mean %.6f rough peak %.4f mean %.6f"
       (value "transmission_btdf_peak_lum")
       (value "transmission_btdf_mean_lum")
       (value "transmission_rough_btdf_peak_lum")
       (value "transmission_rough_btdf_mean_lum"));
  check "env rough blur: sigma exact, std frosts, mean kept"
    (abs_float (value "transmission_env_sigma_transmitted"
                -. 0.003) < 0.000001
     && abs_float (value "transmission_env_sigma_reflected"
                   -. 0.006) < 0.000001
     && abs_float (value "transmission_rough_env_sigma_transmitted"
                   -. 0.027) < 0.000001
     && abs_float (value "transmission_rough_env_sigma_reflected"
                   -. 0.054) < 0.000001
     && value "transmission_rough_transmitted_lum_std"
        < value "transmission_transmitted_lum_std"
     && value "transmission_rough_reflected_lum_std"
        < value "transmission_reflected_lum_std"
     && value "transmission_rough_transmitted_mean_lum"
        > 0.85 *. value "transmission_transmitted_mean_lum"
     && value "transmission_rough_transmitted_mean_lum"
        < 1.15 *. value "transmission_transmitted_mean_lum")
    (Printf.sprintf
       "sigma t %.4f->%.4f r %.4f->%.4f trans std %.4f->%.4f \
        refl std %.4f->%.4f trans mean %.4f->%.4f"
       (value "transmission_env_sigma_transmitted")
       (value "transmission_rough_env_sigma_transmitted")
       (value "transmission_env_sigma_reflected")
       (value "transmission_rough_env_sigma_reflected")
       (value "transmission_transmitted_lum_std")
       (value "transmission_rough_transmitted_lum_std")
       (value "transmission_reflected_lum_std")
       (value "transmission_rough_reflected_lum_std")
       (value "transmission_transmitted_mean_lum")
       (value "transmission_rough_transmitted_mean_lum"));
  check "refraction quantified: bend + transmitted diff"
    (value "transmission_glass_pixels" > 100000.
     && value "transmission_mean_offset_px" > 5.
     && value "transmission_max_offset_px"
        > value "transmission_mean_offset_px"
     && value "transmission_mean_diff" > 0.005
     && abs_float (value "transmission_fresnel_center"
                   -. 0.04) < 0.001
     && value "transmission_fresnel_rim" > 0.7)
    (Printf.sprintf
       "glass %.0fpx offset mean %.2f max %.2fpx \
        diff %.4f fresnel %.4f/%.4f lum in %.4f out %.4f"
       (value "transmission_glass_pixels")
       (value "transmission_mean_offset_px")
       (value "transmission_max_offset_px")
       (value "transmission_mean_diff")
       (value "transmission_fresnel_center")
       (value "transmission_fresnel_rim")
       (value "transmission_inside_mean_lum")
       (value "transmission_outside_mean_lum"));
  check "gpu_transmission_ok"
    (value "gpu_transmission_ok" = 1.) "";
  (* Independent PPM re-parse: exact 854x480 shape,
     car vs opaque vs ior-one all differ, canopy
     interior brighter than the opaque dark canopy,
     softbox strip visible outside the canopy. *)
  let header = "P6\n854 480\n255\n" in
  let hlen = String.length header in
  let parse path =
    let ppm = read_file path in
    check ("ppm header + exact size " ^ path)
      (String.length ppm = hlen + 854 * 480 * 3
       && String.sub ppm 0 hlen = header)
      (Printf.sprintf "%d bytes" (String.length ppm));
    ppm
  in
  let car_ppm =
    parse "build/eevee-material-transmission-car.ppm" in
  let opaque_ppm =
    parse "build/eevee-material-transmission-opaque.ppm" in
  let ior_ppm =
    parse "build/eevee-material-transmission-ior-one.ppm" in
  let rough_ppm =
    parse "build/eevee-material-transmission-rough.ppm" in
  let volume_ppm =
    parse "build/eevee-material-transmission-volume.ppm" in
  let volume_off_ppm =
    parse "build/eevee-material-transmission-volume-off.ppm" in
  let thin_ppm =
    parse "build/eevee-material-transmission-thin.ppm" in
  let thin_off_ppm =
    parse "build/eevee-material-transmission-thin-off.ppm" in
  let multi_ppm =
    parse "build/eevee-material-transmission-multilayer.ppm" in
  let multi_off_ppm =
    parse
      "build/eevee-material-transmission-multilayer-off.ppm" in
  let multi_rough_ppm =
    parse
      "build/eevee-material-transmission-multilayer-rough.ppm"
  in
  let multi_tir_ppm =
    parse
      "build/eevee-material-transmission-multilayer-tir.ppm" in
  check "evidence PPMs pairwise differ"
    (car_ppm <> opaque_ppm && car_ppm <> ior_ppm
     && opaque_ppm <> ior_ppm && rough_ppm <> car_ppm
     && volume_ppm <> car_ppm
     && volume_off_ppm = car_ppm
     && thin_ppm <> car_ppm
     && thin_off_ppm = car_ppm
     && multi_ppm <> car_ppm
     && multi_off_ppm = car_ppm
     && multi_rough_ppm <> multi_ppm
     && multi_tir_ppm <> car_ppm
     && multi_tir_ppm <> multi_ppm) "";
  let pixel ppm x y =
    let o = hlen + (y * 854 + x) * 3 in
    (float_of_int (Char.code ppm.[o])
     +. float_of_int (Char.code ppm.[o + 1])
     +. float_of_int (Char.code ppm.[o + 2])) /. 3.
  in
  let region_mean ppm x0 y0 x1 y1 =
    let s = ref 0. and n = ref 0 in
    for y = y0 to y1 do
      for x = x0 to x1 do
        s := !s +. pixel ppm x y; incr n
      done
    done;
    !s /. float_of_int !n
  in
  let car_centre = region_mean car_ppm 380 190 470 260 in
  let opaque_centre =
    region_mean opaque_ppm 380 190 470 260 in
  let strip = region_mean car_ppm 75 60 110 200 in
  let wall = region_mean car_ppm 180 60 240 140 in
  check "car centre brighter than opaque; strip > wall"
    (car_centre > opaque_centre +. 20.
     && strip > wall +. 20.)
    (Printf.sprintf
       "car centre %.1f opaque centre %.1f strip %.1f \
        wall %.1f" car_centre opaque_centre strip wall);
  List.iter
    (fun f ->
       let n = count_lines ("crates/hb_eevee_material/" ^ f) in
       check ("<=1000 lines " ^ f) (n <= 1000)
         (Printf.sprintf "%d" n))
    [ "src/transmission.rt"; "src/backdrop.rt";
      "src/thin_sss.rt"; "src/albedo.rt";
      "src/glass_configs.rt"; "src/bxdf.rt";
      "src/attenuation.rt"; "src/transmission_stats.rt";
      "src/transmission_main.rt"; "src/multilayer.rt";
      "src/transmission_glsl.rt";
      "src/transmission_lut.rt"; "src/multiscatter.rt";
      "src/main.rt";
      "src/gradient_gpu.rt"; "src/lib.rt";
      "transmission_probe.ml" ];
  if !failures > 0 then begin
    Printf.printf "transmission_probe FAILED: %d failures\n"
      !failures;
    exit 1
  end;
  print_endline
    "transmission_probe ok: car glass refraction sampled \
     + readback verified (SwiftShader, build/ only)"
