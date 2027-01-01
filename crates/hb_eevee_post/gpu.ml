(* hb_eevee_post GPU driver (OCaml 4.14.1 glue, line6):
   build the standalone post GPU binary (own GLSL ->
   hb_pc_spirv lowering -> hb_gpu Vulkan fragment draws,
   DOF gather/scatter + TAA reprojection/clamp + GTAO
   horizon AO vs CPU executors) through the same foreign
   chain as tools/gpu_build.ml (hb_gpu externs need
   rattle imports/image/link; --unproved, std precompiled
   via tools/rattle_std.ml .rti reuse), then run it with
   VK_ICD_FILENAMES pinned to SwiftShader.
   Usage from repo root:
     ocaml -I tools crates/hb_eevee_post/gpu.ml [out_dir]
       [welcome_png]
   Default out_dir build/eevee-post-gpu-evidence,
   welcome_png preview/png/playcanvas_welcome.png
   (bob-traced frame for the scene-wired post chain)
   (gitignored; never preview/). Intermediates and the
   binary use unique eevee-post-gpu names so parallel
   lines never collide. Exit: 0 checks passed; 3 BLOCKED
   (ICD/libvulkan/device missing, loud); else failure.
   bob traced remains the sole acceptance truth. *)
#load "unix.cma";;
#use "rattle_std.ml";;

let getenv_or k d = try Sys.getenv k with Not_found -> d
let home = getenv_or "HOME" ""
let rattle = getenv_or "RATTLE" (home ^ "/workspace/rattle/rattle")
let lib = getenv_or "RATTLE_SRC" (home ^ "/workspace/rattle-src/rattle")
          ^ "/library"
let cc = getenv_or "CC" "cc"
let icd = getenv_or "VK_ICD_FILENAMES"
            "/opt/meta-chromium/vk_swiftshader_icd.json"
let obj_dir = "build/eevee-post-gpu-obj"
let binary = "build/eevee-post-gpu"

let fail fmt =
  Printf.ksprintf
    (fun msg -> prerr_endline ("eevee_post_gpu: " ^ msg); exit 2)
    fmt

let blocked fmt =
  Printf.ksprintf
    (fun msg ->
       prerr_endline ("eevee_post_gpu BLOCKED: " ^ msg); exit 3)
    fmt

let run args =
  Printf.printf "+ %s\n%!" (String.concat " " args);
  let code =
    Sys.command (String.concat " " (List.map Filename.quote args))
  in
  if code <> 0 then
    fail "command failed (exit %d): %s" code
      (String.concat " " args)

let mtime p = try (Unix.stat p).Unix.st_mtime with _ -> 0.0
let newer a b = mtime a > mtime b

(* name, root, deps, src_dir for staleness scan *)
let crates = [
  ("hb_pc_spirv", "crates/hb_pc_spirv/src/lib.rt",
   ["core"; "std"], "crates/hb_pc_spirv/src");
  ("hb_pc_graphics", "crates/hb_pc_graphics/src/lib.rt",
   ["core"; "std"; "hb_pc_spirv"], "crates/hb_pc_graphics/src");
  ("hb_gpu", "crates/hb_gpu/src/lib.rt",
   ["core"; "std"; "hb_pc_spirv"; "hb_pc_graphics"],
   "crates/hb_gpu/src");
  ("hb_eevee_post_gpu", "crates/hb_eevee_post/src/gpu_main.rt",
   ["core"; "std"; "hb_pc_spirv"; "hb_gpu"],
   "crates/hb_eevee_post/src");
]

let std_names =
  [ "core"; "os"; "global"; "access"; "alloc"; "heap"; "std" ]

let artifact name ext =
  if List.mem name std_names then Rattle_std.artifact name ext
  else obj_dir ^ "/" ^ name ^ ext

let rec transitive name =
  let deps =
    match List.find_opt (fun (n, _, _, _) -> n = name) crates with
    | Some (_, _, deps, _) -> deps
    | None ->
        (* std crates: deps from the precompiled registry *)
        (match List.find_opt
                 (fun (n, _) -> n = name) Rattle_std.crates with
         | Some (_, deps) -> deps
         | None -> fail "unknown crate %s" name)
  in
  let below = List.concat_map (fun d -> transitive d @ [d]) deps in
  List.fold_left
    (fun acc d -> if List.mem d acc then acc else acc @ [d])
    [] below

let rec dir_newer dir rts =
  let entries =
    try Sys.readdir dir |> Array.to_list with _ -> []
  in
  List.exists
    (fun f ->
       let p = dir ^ "/" ^ f in
       if Sys.is_directory p then dir_newer p rts
       else Filename.check_suffix f ".rt" && newer p rts)
    entries

let build_crate (name, root, deps, src_dir) =
  let rti = artifact name ".rti" in
  let rtc = artifact name ".rtc" in
  let rtb = artifact name ".rtb" in
  let rtg = artifact name ".rtg" in
  let rts = artifact name ".rts" in
  let stale =
    not (Sys.file_exists rts)
    || dir_newer src_dir rts
    || List.exists
         (fun d -> newer (artifact d ".rti") rts)
         (transitive name)
  in
  if not stale then
    Printf.printf "eevee_post_gpu: %s cached\n%!" name
  else begin
    let dep_args =
      List.concat_map
        (fun d -> [ "--interface"; artifact d ".rti";
                    "--codegen-interface"; artifact d ".rtc" ])
        deps
    in
    let step s extra =
      run ([ rattle; s; "--crate-name"; name;
             "--library-crates"; Rattle_std.library_crates ]
           @ extra)
    in
    step "interface"
      ([ "--output"; rti; "--codegen-output"; rtc ]
       @ dep_args @ [ root ]);
    step "bodies"
      ([ "--output"; rtb; "--export-output"; rtg ]
       @ dep_args @ [ root ]);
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
          "/usr/lib/x86_64-linux-gnu/libvulkan.so.1";
          "/usr/lib/libvulkan.so"; "/usr/local/lib/libvulkan.so" ]
      in
      if List.exists Sys.file_exists candidates
      then "-l:libvulkan.so.1"
      else blocked "libvulkan not found (no Vulkan loader)"

let () =
  let out_dir, welcome_png, gbuffer_dir =
    match List.tl (Array.to_list Sys.argv) with
    | [] -> ("build/eevee-post-gpu-evidence",
             "preview/png/playcanvas_welcome.png", "build")
    | [ o ] when not (String.length o > 0 && o.[0] = '-') ->
        (o, "preview/png/playcanvas_welcome.png", "build")
    | [ o; p ]
      when not (String.length o > 0 && o.[0] = '-') ->
        (o, p, "build")
    | [ o; p; g ]
      when not (String.length o > 0 && o.[0] = '-') ->
        (o, p, g)
    | _ -> fail "usage: ocaml -I tools crates/hb_eevee_post/gpu.ml [out_dir] [welcome_png] [gbuffer_dir]"
  in
  if not (Sys.file_exists rattle) then
    fail "rattle not found at %s (set $RATTLE)" rattle;
  if not (Sys.file_exists icd) then
    blocked "SwiftShader ICD not found at %s" icd;
  ignore (Sys.command ("mkdir -p " ^ Filename.quote obj_dir));
  ignore (Sys.command ("mkdir -p " ^ Filename.quote out_dir));
  ignore (Rattle_std.ensure ~rattle ~lib);
  List.iter build_crate crates;
  let objects =
    List.map (fun n -> artifact n ".rts") std_names
    @ List.map (fun (name, _, _, _) -> artifact name ".rts") crates
  in
  let imports_o = obj_dir ^ "/hb_eevee_post_gpu.imports.o" in
  let image = obj_dir ^ "/hb_eevee_post_gpu.image" in
  run ([ rattle; "imports"; "--crate-name"; "hb_eevee_post_gpu";
         "--library-crates"; Rattle_std.library_crates;
         "--output"; imports_o ] @ objects);
  run [ cc; imports_o; "-o"; image; vulkan_flag ();
        "-lpthread"; "-ldl"; "-lm" ];
  run ([ rattle; "link"; "--crate-name"; "hb_eevee_post_gpu";
         "--library-crates"; Rattle_std.library_crates;
         "--output"; binary; "--unproved";
         "--image"; image ] @ objects);
  Unix.putenv "VK_ICD_FILENAMES" icd;
  Printf.printf "+ VK_ICD_FILENAMES=%s %s %s %s %s\n%!"
    icd binary out_dir welcome_png gbuffer_dir;
  let code =
    Sys.command
      (Filename.quote binary ^ " " ^ Filename.quote out_dir
       ^ " " ^ Filename.quote welcome_png
       ^ " " ^ Filename.quote gbuffer_dir)
  in
  if code = 3 then
    blocked "binary reports no usable Vulkan device (SwiftShader)"
  else if code <> 0 then
    fail "hb_eevee_post_gpu exit %d" code
  else
    Printf.printf "eevee_post_gpu ok: evidence -> %s\n" out_dir
