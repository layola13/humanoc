(* Compile hb_gpu_probe, the Vulkan spike binary (crates/hb_gpu).
   Helper language: OCaml 4.14.1 (AGENTS.md). Rattle --unproved,
   no proof verification, serial steps (low concurrency).

   Why not tools/build.ml: a Rattle program that calls foreign
   code (extern "C" in hb_gpu::sys) cannot use plain
   `rattle build` — the compiler refuses with "the program calls
   foreign code ..., so it needs an `--image`" (verified
   2026-12-31, docs/GPU_SPIKE.md). The foreign chain is:
     per crate:  rattle interface / bodies / object
     rattle imports <all .rts>  -> ELF object naming the foreign
                                   symbols (plus a main stub)
     cc imports.o -lvulkan      -> the image (system linker)
     rattle link --image image <all .rts> --unproved
   hb_cli/bob never take this path and are untouched by it.

   Usage:
     ocaml tools/gpu_build.ml [output]   (default build/hb_gpu_probe)
   Env: RATTLE, RATTLE_SRC (same defaults as tools/build.ml),
        CC (default cc), VULKAN_LIB (explicit path/flag override).
   libvulkan discovery: $VULKAN_LIB, else -lvulkan when a
   libvulkan.so is on the linker path, else -l:libvulkan.so.1
   (runtime-only install, no -dev package: this machine). If
   neither links, the cc step fails loudly with its own output.
   Per-crate intermediates cache in build/gpu-obj/ by mtime:
   a crate is rebuilt only when its root or a dependency's
   interface is newer than its object. The seven library
   crates are NOT rebuilt here at all: they come from the
   shared precompiled std cache (tools/rattle_std.ml,
   build/rattle-std/, content-fingerprinted), called as-is. *)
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
    (fun msg -> prerr_endline ("gpu_build: " ^ msg); exit 2)
    fmt

let run args =
  Printf.printf "+ %s\n%!" (String.concat " " args);
  let code = Sys.command (String.concat " " (List.map Filename.quote args)) in
  if code <> 0 then fail "command failed (exit %d): %s" code
      (String.concat " " args)

let mtime p = try (Unix.stat p).Unix.st_mtime with _ -> 0.0
let newer a b = mtime a > mtime b

(* name, root, deps, is_library_crate *)
let crates = [
  ("core", lib ^ "/core/src/lib.rt", [], true);
  ("os", lib ^ "/os/src/lib.rt", ["core"], true);
  ("global", lib ^ "/global/src/lib.rt", ["core"], true);
  ("access", lib ^ "/access/src/lib.rt", ["core"; "os"], true);
  ("alloc", lib ^ "/alloc/src/lib.rt", ["core"; "global"], true);
  ("heap", lib ^ "/heap/src/lib.rt", ["core"; "access"; "os"], true);
  ("std", lib ^ "/std/src/lib.rt",
   ["core"; "access"; "alloc"; "global"; "heap"; "os"], true);
  (* hb_pc_spirv: emitter crate (core/std, no extern) whose
     generated modules hb_gpu feeds through its SPIR-V
     consumption gate (spirv_emitter_gate.rt). Same crate
     tools/build.ml registers for hb_cli; built here into
     build/gpu-obj/ because hb_gpu is not in hb_cli. *)
  ("hb_pc_spirv", "crates/hb_pc_spirv/src/lib.rt",
   ["core"; "std"], false);
  (* hb_pc_graphics: lit assembly face (options -> VS/PS
     text) whose assembled program hb_gpu feeds through
     lowering + the SPIR-V gate (spirv_lit_gate.rt), and
     whose Shader.compile() lowers through hb_pc_spirv's
     contract door (Shader.ready wiring). No extern; same
     crate tools/build.ml registers for hb_cli. *)
  ("hb_pc_graphics", "crates/hb_pc_graphics/src/lib.rt",
   ["core"; "std"; "hb_pc_spirv"], false);
  ("hb_gpu", "crates/hb_gpu/src/lib.rt",
   ["core"; "std"; "hb_pc_spirv"; "hb_pc_graphics"], false);
  ("hb_gpu_probe", "crates/hb_gpu/src/probe_main.rt",
   ["core"; "std"; "hb_gpu"], false);
]

let library_crates =
  String.concat ","
    (List.filter_map
       (fun (name, _, _, is_lib) -> if is_lib then Some name else None)
       crates)

let obj_dir = "build/gpu-obj"

(* Library crates resolve into the shared precompiled std
   cache; only hb_gpu/hb_gpu_probe intermediates live here. *)
let is_library name =
  List.exists (fun (n, _, _, is_lib) -> n = name && is_lib) crates

let artifact name ext =
  if is_library name then Rattle_std.artifact name ext
  else obj_dir ^ "/" ^ name ^ ext

(* Transitive deps, dependencies first, for export lists. *)
let rec transitive name =
  let deps =
    match List.find_opt (fun (n, _, _, _) -> n = name) crates with
    | Some (_, _, deps, _) -> deps
    | None -> fail "unknown crate %s" name
  in
  let below =
    List.concat_map (fun d -> transitive d @ [d]) deps
  in
  List.fold_left
    (fun acc d -> if List.mem d acc then acc else acc @ [d])
    [] below

(* Any .rt in a crate src dir newer than the object:
   hand-maintained file lists went stale as glsl_*/chunk
   modules landed, silently reusing old objects. *)
let dir_newer dir rts =
  let entries =
    try Sys.readdir dir |> Array.to_list with _ -> []
  in
  List.exists
    (fun f ->
       Filename.check_suffix f ".rt"
       && newer (dir ^ "/" ^ f) rts)
    entries

let build_crate (name, root, deps, is_lib) =
  if is_lib then
    Printf.printf "gpu_build: %s precompiled std (shared cache)\n%!" name
  else
  let rti = artifact name ".rti" in
  let rtc = artifact name ".rtc" in
  let rtb = artifact name ".rtb" in
  let rtg = artifact name ".rtg" in
  let rts = artifact name ".rts" in
  let stale =
    not (Sys.file_exists rts)
    || newer root rts
    || List.exists
         (fun d -> newer (artifact d ".rti") rts)
         (transitive name)
    (* hb_pc_spirv / hb_pc_graphics modules beside
       lib.rt, same rule (directory scan) *)
    || (name = "hb_pc_spirv"
        && dir_newer "crates/hb_pc_spirv/src" rts)
    || (name = "hb_pc_graphics"
        && dir_newer "crates/hb_pc_graphics/src" rts)
    (* hb_gpu modules beside lib.rt: any .rt newer rebuilds it *)
    || (name = "hb_gpu"
        && List.exists
             (fun f -> newer ("crates/hb_gpu/src/" ^ f) rts)
             [ "lib.rt"; "sys.rt"; "sys/pipeline_types.rt";
               "probe.rt"; "selftest.rt";
               "shader.rt"; "coverage.rt"; "resources.rt"; "pipeline.rt";
               "camera.rt"; "geometry.rt"; "geometry_upload.rt";
               "fog_pass.rt"; "fog_depth.rt"; "fog_frame.rt"; "fog_pipeline.rt";
               "fog_scene.rt"; "fog_selftest.rt"; "fog_shadow.rt";
               "fog_shaders.rt";
               "fog_local_scene.rt"; "fog_local_spirv.rt";
               "fog_local_pipeline.rt"; "fog_local_frame.rt";
               "fog_local_selftest.rt";
               "fog_spirv.rt"; "fog_reflection.rt";
               "fog_reflection_spirv.rt"; "fog_reflection_frame.rt";
               "fog_reflection_selftest.rt";
               "fog_upsample.rt"; "fog_upsample_spirv.rt";
               "fog_upsample_pipeline.rt"; "fog_upsample_frame.rt";
               "fog_upsample_selftest.rt";
               "fog_chain.rt"; "fog_chain_selftest.rt";
               "fog_chain_frame.rt"; "fog_device.rt";
               "ssao.rt"; "ssao_spirv.rt";
               "ssao_frame.rt"; "ssao_selftest.rt";
               "ssr_pass.rt"; "ssr_spirv.rt";
               "ssr_pipeline.rt"; "ssr_frame.rt";
               "ssr_selftest.rt";
               "planar_floor.rt"; "planar_floor_spirv.rt";
               "planar_floor_composite.rt";
               "planar_floor_frame.rt";
               "planar_floor_selftest.rt";
               "planar_main.rt"; "planar_main_spirv.rt";
               "planar_main_device.rt";
               "planar_main_setup.rt";
               "planar_main_frame.rt";
               "planar_main_selftest.rt";
               "scene_package.rt"; "scene_env.rt"; "scene_glb.rt";
               "scene_node.rt";
               "scene_consume.rt"; "scene_selftest.rt";
               "scene_shader.rt"; "scene_setup.rt"; "scene_frame.rt";
               "scene_verify.rt"; "env_ibl.rt";
               "package_shader.rt";
               "package_verify.rt"; "package_frame.rt";
               "package_fog_shader.rt"; "fog_package.rt";
               "hdr_present.rt";
               "fog_package_chain.rt"; "fog_package_frame.rt";
               "fog_package_upsample.rt";
               "fog_package_upsample_frame.rt";
               "fog_package_shadow.rt";
               "fog_shadow_producer/multi.rt";
               "package_surface_shadow.rt";
               "spirv_consume.rt";
               "spirv_consume_selftest.rt";
               "spirv_emitter_gate.rt";
               "spirv_emitter_gate_selftest.rt";
               "spirv_lit_gate.rt";
               "spirv_lit_gate_selftest.rt";
               "spirv_lit_link.rt";
               "spirv_lit_link_selftest.rt";
               "spirv_lit_draw.rt";
               "spirv_lit_draw_device.rt";
               "spirv_lit_draw_resources.rt";
               "spirv_module_create.rt";
               "spirv_module_frame.rt";
               "sys/pipeline_types.rt" ])
  in
  if not stale then
    Printf.printf "gpu_build: %s cached\n%!" name
  else begin
    let dep_args =
      List.concat_map
        (fun d -> [ "--interface"; artifact d ".rti";
                    "--codegen-interface"; artifact d ".rtc" ])
        deps
    in
    (* step word must come first: rattle STEP --crate-name ... *)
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
  let out =
    match List.tl (Array.to_list Sys.argv) with
    | [] -> "build/hb_gpu_probe"
    | [ o ] when not (String.length o > 0 && o.[0] = '-') -> o
    | _ -> fail "usage: ocaml tools/gpu_build.ml [output]"
  in
  if not (Sys.file_exists rattle) then
    fail "rattle not found at %s (set $RATTLE)" rattle;
  ignore (Sys.command ("mkdir -p " ^ Filename.quote obj_dir));
  ignore (Sys.command
            ("mkdir -p " ^ Filename.quote (Filename.dirname out)));
  ignore (Rattle_std.ensure ~rattle ~lib);
  List.iter build_crate crates;
  let objects =
    List.map (fun (name, _, _, _) -> artifact name ".rts") crates
  in
  let imports_o = obj_dir ^ "/hb_gpu_probe.imports.o" in
  let image = obj_dir ^ "/hb_gpu_probe.image" in
  run ([ rattle; "imports"; "--crate-name"; "hb_gpu_probe";
         "--library-crates"; library_crates;
         "--output"; imports_o ] @ objects);
  run [ cc; imports_o; "-o"; image; vulkan_flag (); "-lpthread"; "-ldl"; "-lm" ];
  run ([ rattle; "link"; "--crate-name"; "hb_gpu_probe";
         "--library-crates"; library_crates;
         "--output"; out; "--unproved"; "--image"; image ] @ objects);
  Printf.printf "gpu_build ok: hb_gpu_probe -> %s\n%!" out
