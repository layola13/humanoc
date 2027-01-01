(* Build + run the hb_eevee_deferred GPU executor (eevee
   branch line 7). OCaml 4.14.1 glue; Rattle --unproved;
   std precompiled .rti reuse via tools/rattle_std.ml.
   Foreign Vulkan code needs the imports/image/link chain
   (same shape as tools/gpu_build.ml): per-crate
   interface/bodies/object, rattle imports, cc -lvulkan
   image, rattle link --image. Intermediates live in
   build/eevee-deferred-gpu-obj/ (unique to this line, no
   shared gpu-obj clobbering); binary
   build/eevee-deferred-gpu; evidence
   build/eevee-deferred-gpu* (never preview/).
   Run from repo root:
     ocaml -I tools crates/hb_eevee_deferred/build_gpu.ml [out_dir]
   The run step pins VK_ICD_FILENAMES to SwiftShader
   (/opt/meta-chromium/vk_swiftshader_icd.json) unless
   EEVEE_DEFERRED_GPU_ICD overrides it; a missing ICD is
   a loud blocked exit 3 from the binary, never a fake
   frame. bob traced stays sole acceptance. *)
#load "unix.cma";;
#use "rattle_std.ml";;

let getenv_or k d = try Sys.getenv k with Not_found -> d
let home = getenv_or "HOME" ""
let rattle = getenv_or "RATTLE" (home ^ "/workspace/rattle/rattle")
let src = getenv_or "RATTLE_SRC" (home ^ "/workspace/rattle-src/rattle")
let lib = src ^ "/library"
let cc = getenv_or "CC" "cc"

let fail fmt =
  Printf.ksprintf
    (fun msg -> prerr_endline ("build_gpu: " ^ msg); exit 2)
    fmt

let run args =
  Printf.printf "+ %s\n%!" (String.concat " " args);
  let code = Sys.command (String.concat " " (List.map Filename.quote args)) in
  if code <> 0 then fail "command failed (exit %d): %s" code
      (String.concat " " args)

let mtime p = try (Unix.stat p).Unix.st_mtime with _ -> 0.0
let newer a b = mtime a > mtime b

(* name, root, deps, is_library_crate, src_dir for stale scan *)
let crates = [
  ("core", lib ^ "/core/src/lib.rt", [], true, "");
  ("os", lib ^ "/os/src/lib.rt", ["core"], true, "");
  ("global", lib ^ "/global/src/lib.rt", ["core"], true, "");
  ("access", lib ^ "/access/src/lib.rt", ["core"; "os"], true, "");
  ("alloc", lib ^ "/alloc/src/lib.rt", ["core"; "global"], true, "");
  ("heap", lib ^ "/heap/src/lib.rt", ["core"; "access"; "os"], true, "");
  ("std", lib ^ "/std/src/lib.rt",
   ["core"; "access"; "alloc"; "global"; "heap"; "os"], true, "");
  ("hb_pc_spirv", "crates/hb_pc_spirv/src/lib.rt",
   ["core"; "std"], false, "crates/hb_pc_spirv/src");
  ("hb_pc_graphics", "crates/hb_pc_graphics/src/lib.rt",
   ["core"; "std"; "hb_pc_spirv"], false, "crates/hb_pc_graphics/src");
  ("hb_gpu", "crates/hb_gpu/src/lib.rt",
   ["core"; "std"; "hb_pc_spirv"; "hb_pc_graphics"], false,
   "crates/hb_gpu/src");
  ("hb_eevee_deferred", "crates/hb_eevee_deferred/src/lib.rt",
   ["core"; "std"], false, "crates/hb_eevee_deferred/src");
  ("hb_eevee_deferred_gpu", "crates/hb_eevee_deferred/src/gpu_main.rt",
   ["core"; "std"; "hb_pc_spirv"; "hb_gpu"; "hb_eevee_deferred"],
   false, "crates/hb_eevee_deferred/src");
]

let library_crates =
  String.concat ","
    (List.filter_map
       (fun (name, _, _, is_lib, _) -> if is_lib then Some name else None)
       crates)

let obj_dir = "build/eevee-deferred-gpu-obj"

let is_library name =
  List.exists (fun (n, _, _, is_lib, _) -> n = name && is_lib) crates

let artifact name ext =
  if is_library name then Rattle_std.artifact name ext
  else obj_dir ^ "/" ^ name ^ ext

let rec transitive name =
  let deps =
    match List.find_opt (fun (n, _, _, _, _) -> n = name) crates with
    | Some (_, _, deps, _, _) -> deps
    | None -> fail "unknown crate %s" name
  in
  let below = List.concat_map (fun d -> transitive d @ [d]) deps in
  List.fold_left
    (fun acc d -> if List.mem d acc then acc else acc @ [d])
    [] below

(* Any .rt under the crate src dir (one level of subdirs,
   e.g. hb_gpu/src/sys/) newer than the object rebuilds. *)
let dir_newer dir rts =
  let scan d =
    let entries = try Sys.readdir d |> Array.to_list with _ -> [] in
    List.exists
      (fun f ->
         let p = d ^ "/" ^ f in
         if Filename.check_suffix f ".rt" then newer p rts
         else if Sys.is_directory p then
           let sub = try Sys.readdir p |> Array.to_list with _ -> [] in
           List.exists
             (fun g -> Filename.check_suffix g ".rt"
                       && newer (p ^ "/" ^ g) rts)
             sub
         else false)
      entries
  in
  dir <> "" && scan dir

let build_crate (name, root, deps, is_lib, src_dir) =
  if is_lib then
    Printf.printf "build_gpu: %s precompiled std (shared cache)\n%!" name
  else
  let rti = artifact name ".rti" in
  let rtc = artifact name ".rtc" in
  let rtb = artifact name ".rtb" in
  let rtg = artifact name ".rtg" in
  let rts = artifact name ".rts" in
  let stale =
    not (Sys.file_exists rts)
    || newer root rts
    || List.exists (fun d -> newer (artifact d ".rti") rts)
         (transitive name)
    || dir_newer src_dir rts
  in
  if not stale then
    Printf.printf "build_gpu: %s cached\n%!" name
  else begin
    let dep_args =
      List.concat_map
        (fun d -> [ "--interface"; artifact d ".rti";
                    "--codegen-interface"; artifact d ".rtc" ])
        deps
    in
    let step s extra =
      run ([ rattle; s; "--crate-name"; name;
             "--library-crates"; library_crates ] @ extra)
    in
    step "interface"
      ([ "--output"; rti; "--codegen-output"; rtc ] @ dep_args @ [ root ]);
    step "bodies"
      ([ "--output"; rtb; "--export-output"; rtg ] @ dep_args @ [ root ]);
    step "object"
      ([ "--output"; rts; rtb ]
       @ List.map (fun d -> artifact d ".rtg") (transitive name))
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
  (* [out_dir] [welcome_dir] [bob_ppm] [composite_slot]: extra args are
     forwarded to the binary (welcome deferred frame +
     bob traced side-by-side quantification). *)
  let run_args = List.tl (Array.to_list Sys.argv) in
  let out_dir =
    match run_args with
    | [] -> "build"
    | d :: _ -> d
  in
  if List.length run_args > 4 then
    fail "usage: ocaml -I tools crates/hb_eevee_deferred/build_gpu.ml \
          [out_dir] [welcome_dir] [bob_ppm] [composite_slot]";
  if not (Sys.file_exists rattle) then
    fail "rattle not found at %s (set $RATTLE)" rattle;
  ignore (Sys.command ("mkdir -p " ^ Filename.quote obj_dir));
  ignore (Sys.command ("mkdir -p " ^ Filename.quote out_dir));
  ignore (Rattle_std.ensure ~rattle ~lib);
  List.iter build_crate crates;
  let objects =
    List.map (fun (name, _, _, _, _) -> artifact name ".rts") crates
  in
  let imports_o = obj_dir ^ "/hb_eevee_deferred_gpu.imports.o" in
  let image = obj_dir ^ "/hb_eevee_deferred_gpu.image" in
  let out = "build/eevee-deferred-gpu" in
  run ([ rattle; "imports"; "--crate-name"; "hb_eevee_deferred_gpu";
         "--library-crates"; library_crates;
         "--output"; imports_o ] @ objects);
  run [ cc; imports_o; "-o"; image; vulkan_flag (); "-lpthread"; "-ldl"; "-lm" ];
  run ([ rattle; "link"; "--crate-name"; "hb_eevee_deferred_gpu";
         "--library-crates"; library_crates;
         "--output"; out; "--unproved"; "--image"; image ] @ objects);
  Printf.printf "build_gpu ok: -> %s\n%!" out;
  let icd =
    getenv_or "EEVEE_DEFERRED_GPU_ICD"
      "/opt/meta-chromium/vk_swiftshader_icd.json"
  in
  let forwarded =
    match run_args with [] -> [ out_dir ] | args -> args
  in
  Printf.printf "build_gpu: VK_ICD_FILENAMES=%s %s %s\n%!" icd out
    (String.concat " " forwarded);
  let code =
    Sys.command
      (Printf.sprintf "VK_ICD_FILENAMES=%s %s %s"
         (Filename.quote icd) (Filename.quote out)
         (String.concat " " (List.map Filename.quote forwarded)))
  in
  if code <> 0 then begin
    prerr_endline (Printf.sprintf "build_gpu: gpu run exit %d" code);
    exit code
  end
