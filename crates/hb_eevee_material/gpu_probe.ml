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
  check "uniform block 144B / 9 members"
    (value "uniform_block_bytes" = 144.
     && value "uniform_members" = 9.) "";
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
    [ "lambert"; "oren_nayar"; "lambert_rerun" ];
  check "oren-nayar differs from lambert on GPU"
    (value "gpu_oren_nayar_differs" = 1.) "";
  check "lambert rerun byte-identical"
    (value "gpu_lambert_rerun_identical" = 1.) "";
  check "gpu_material_ok" (value "gpu_material_ok" = 1.) "";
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
  (* House rules inside the crate *)
  List.iter
    (fun f ->
       let n = count_lines ("crates/hb_eevee_material/" ^ f) in
       check ("<=1000 lines " ^ f) (n <= 1000)
         (Printf.sprintf "%d" n))
    [ "src/glsl.rt"; "src/gpu_main.rt"; "gpu_probe.ml" ];
  if !failures > 0 then begin
    Printf.printf "gpu_probe FAILED: %d failures\n" !failures;
    exit 1
  end;
  print_endline "gpu_probe ok: GPU BxDF draw + readback verified"
