(* hb_eevee_core probe driver (OCaml 4.14.1): compile standalone
   with rattle --unproved against the precompiled std
   (tools/rattle_std.ml, user rule 2026-12-31), run selftest,
   then execute a full frame on the CPU-reference executor and
   verify the PPM artefact under build/ (never preview/; bob
   traced remains the sole acceptance truth).
   Usage from repo root: ocaml -I tools crates/hb_eevee_core/probe.ml *)
#use "rattle_std.ml";;
let getenv_or k d = try Sys.getenv k with Not_found -> d
let home = getenv_or "HOME" ""
let rattle = getenv_or "RATTLE" (home ^ "/workspace/rattle/rattle")
let lib = getenv_or "RATTLE_SRC" (home ^ "/workspace/rattle-src/rattle")
          ^ "/library"
let run args =
  Printf.printf "+ %s\n%!" (String.concat " " args);
  let code =
    Sys.command (String.concat " " (List.map Filename.quote args))
  in
  if code <> 0 then exit code

(* Verify the PPM on disk: P6 header, exact byte size,
   non-constant pixels with a sane mean. *)
let verify_ppm path w h =
  let ic = open_in_bin path in
  let len = in_channel_length ic in
  let data = Bytes.create len in
  really_input ic data 0 len;
  close_in ic;
  let header = Printf.sprintf "P6\n%d %d\n255\n" w h in
  let hlen = String.length header in
  if len <> hlen + w * h * 3 then
    failwith (Printf.sprintf "ppm size %d, expected %d"
                len (hlen + w * h * 3));
  if Bytes.sub_string data 0 hlen <> header then
    failwith "ppm header mismatch";
  let seen = Array.make 256 false in
  let sum = ref 0 in
  for i = hlen to len - 1 do
    let b = Char.code (Bytes.get data i) in
    seen.(b) <- true;
    sum := !sum + b
  done;
  let distinct =
    Array.fold_left (fun n s -> if s then n + 1 else n) 0 seen
  in
  let mean = float_of_int !sum /. float_of_int (w * h * 3) /. 255.0 in
  Printf.printf
    "probe ppm verified: %s %dx%d bytes %d distinct_byte_values %d \
     mean %.4f\n%!"
    path w h len distinct mean;
  if distinct < 64 then failwith "ppm nearly constant";
  if mean <= 0.05 || mean >= 0.95 then failwith "ppm mean out of range"

let () =
  let out_bin = Filename.temp_file "hb_eevee_core_probe" "" in
  let args =
    [ rattle; "build"; "--crate-name"; "hb_eevee_core_probe";
      "--output"; out_bin; "--unproved";
      "--library-crates"; Rattle_std.library_crates ]
    @ Rattle_std.specs ~rattle ~lib
    @ [ "hb_eevee_core_probe=crates/hb_eevee_core/src/main.rt,core,std" ]
  in
  run args;
  run [ out_bin ];
  let ppm = "build/eevee_core_probe.ppm" in
  run [ out_bin; "render"; ppm; "320"; "240"; "64"; "0.0" ];
  verify_ppm ppm 320 240;
  print_endline
    "probe ok: hb_eevee_core selftest + executor frame passed \
     (CPU reference shading; GPU film face below, bob traced \
     sole acceptance)";;

(* ---- GPU film face (gpu_main.rt) ----
   Same foreign-code chain as tools/pc_render_exec_build.ml
   (hb_gpu::sys externs need an --image): per-crate
   interface/bodies/object, imports object, cc -lvulkan
   image, rattle link --image. Intermediates and binary
   use unique eevee-core-gpu names so no other line's
   build cache is clobbered; std comes from the shared
   precompiled .rti cache, never recompiled here.
   Run under the SwiftShader ICD (software Vulkan) unless
   $EEVEE_GPU_ICD overrides; exit 3 from the binary is
   loud BLOCKED (no ICD/device), propagated as failure
   here because this probe is the GPU evidence gate. *)
#load "unix.cma";;

let gpu_obj_dir = "build/eevee-core-gpu-obj"
let gpu_bin = "build/eevee-core-gpu"
let cc = getenv_or "CC" "cc"

let gpu_crates = [
  ("hb_pc_spirv", "crates/hb_pc_spirv/src/lib.rt",
   ["core"; "std"]);
  ("hb_pc_graphics", "crates/hb_pc_graphics/src/lib.rt",
   ["core"; "std"; "hb_pc_spirv"]);
  ("hb_eevee_core", "crates/hb_eevee_core/src/lib.rt",
   ["core"; "std"]);
  ("hb_gpu", "crates/hb_gpu/src/lib.rt",
   ["core"; "std"; "hb_pc_spirv"; "hb_pc_graphics"]);
  ("eevee_core_gpu", "crates/hb_eevee_core/src/gpu_main.rt",
   ["core"; "std"; "hb_eevee_core"; "hb_pc_spirv"; "hb_gpu"]);
]

let gpu_artifact name ext =
  if List.exists (fun (n, _) -> n = name) Rattle_std.crates
  then Rattle_std.artifact name ext
  else gpu_obj_dir ^ "/" ^ name ^ ext

let gpu_deps name =
  match List.find_opt (fun (n, _, _) -> n = name) gpu_crates with
  | Some (_, _, deps) -> deps
  | None ->
      (match List.find_opt (fun (n, _) -> n = name) Rattle_std.crates with
       | Some (_, deps) -> deps
       | None -> failwith ("unknown crate " ^ name))

let rec gpu_transitive name =
  let below =
    List.concat_map (fun d -> gpu_transitive d @ [d]) (gpu_deps name)
  in
  List.fold_left
    (fun acc d -> if List.mem d acc then acc else acc @ [d])
    [] below

let mtime p = try (Unix.stat p).Unix.st_mtime with _ -> 0.0
let newer a b = mtime a > mtime b

let rec dir_newer dir rts =
  let entries =
    try Sys.readdir dir |> Array.to_list with _ -> []
  in
  List.exists
    (fun f ->
       let path = dir ^ "/" ^ f in
       if Filename.check_suffix f ".rt" then newer path rts
       else if Sys.is_directory path then dir_newer path rts
       else false)
    entries

let build_gpu_crate (name, root, deps) =
  let rti = gpu_artifact name ".rti" in
  let rtc = gpu_artifact name ".rtc" in
  let rtb = gpu_artifact name ".rtb" in
  let rtg = gpu_artifact name ".rtg" in
  let rts = gpu_artifact name ".rts" in
  let stale =
    not (Sys.file_exists rts)
    || dir_newer (Filename.dirname root) rts
    || List.exists
         (fun d -> newer (gpu_artifact d ".rti") rts)
         (gpu_transitive name)
  in
  if not stale then
    Printf.printf "eevee-core-gpu probe: %s cached\n%!" name
  else begin
    let dep_args =
      List.concat_map
        (fun d -> [ "--interface"; gpu_artifact d ".rti";
                    "--codegen-interface"; gpu_artifact d ".rtc" ])
        deps
    in
    let step s extra =
      run ([ rattle; s; "--crate-name"; name;
             "--library-crates"; Rattle_std.library_crates ] @ extra)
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
  ignore (Sys.command ("mkdir -p " ^ Filename.quote gpu_obj_dir));
  ignore (Rattle_std.ensure ~rattle ~lib);
  List.iter build_gpu_crate gpu_crates;
  let objects =
    List.map (fun (name, _) -> gpu_artifact name ".rts")
      Rattle_std.crates
    @ List.map (fun (name, _, _) -> gpu_artifact name ".rts")
        gpu_crates
  in
  let imports_o = gpu_obj_dir ^ "/eevee_core_gpu.imports.o" in
  let image = gpu_obj_dir ^ "/eevee_core_gpu.image" in
  run ([ rattle; "imports"; "--crate-name"; "eevee_core_gpu";
         "--library-crates"; Rattle_std.library_crates;
         "--output"; imports_o ] @ objects);
  run [ cc; imports_o; "-o"; image; vulkan_flag ();
        "-lpthread"; "-ldl"; "-lm" ];
  run ([ rattle; "link"; "--crate-name"; "eevee_core_gpu";
         "--library-crates"; Rattle_std.library_crates;
         "--output"; gpu_bin; "--unproved"; "--image"; image ]
       @ objects);
  let icd =
    getenv_or "EEVEE_GPU_ICD"
      "/opt/meta-chromium/vk_swiftshader_icd.json"
  in
  let cmd =
    "VK_ICD_FILENAMES=" ^ Filename.quote icd ^ " "
    ^ String.concat " "
        (List.map Filename.quote
           [ gpu_bin; "build/eevee-core-gpu"; "160"; "120";
             "16"; "0.0" ])
  in
  Printf.printf "+ %s\n%!" cmd;
  let code = Sys.command cmd in
  if code <> 0 then begin
    Printf.eprintf
      "eevee-core-gpu probe FAILED: binary exit %d \
       (3 = no Vulkan ICD/device, loud BLOCKED)\n%!" code;
    exit code
  end;
  verify_ppm "build/eevee-core-gpu.ppm" 160 120;
  verify_ppm "build/eevee-core-gpu-cpu.ppm" 160 120;
  print_endline
    "probe ok: eevee-core-gpu film accumulate/resolve/display \
     executed on Vulkan (SwiftShader software) and compared \
     against the CPU accumulator; shading CPU reference, \
     bob traced sole acceptance"
