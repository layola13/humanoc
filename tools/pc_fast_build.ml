(* Compile hb_pc_fast, the generic PlayCanvas fast
   renderer binary (crates/hb_pc_fast, docs/PC_FAST.md):
   any example's gpu-scene/2 package -> hb_pc_graphics
   lit assembly -> hb_pc_spirv lowering -> hb_gpu draw.
   Helper language: OCaml 4.14.1 (AGENTS.md). Rattle
   --unproved, no proof verification, serial steps.

   Same foreign-code chain as tools/gpu_build.ml
   (hb_gpu::sys externs need an --image): per crate
   interface/bodies/object, imports object, cc
   -lvulkan image, rattle link --image. Intermediates
   live in build/pc-fast-obj/ so this line never
   clobbers another line's obj cache; the seven
   library crates come from the shared precompiled
   std cache (tools/rattle_std.ml, build/rattle-std/),
   called as .rti roots, never recompiled here.
   hb_cli/bob are untouched.

   Usage:
     ocaml tools/pc_fast_build.ml [output]
       (default build/hb_pc_fast)
   Env: RATTLE, RATTLE_SRC (same defaults as
        tools/build.ml), CC, VULKAN_LIB. *)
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
    (fun msg -> prerr_endline ("pc_fast_build: " ^ msg); exit 2)
    fmt

let run args =
  Printf.printf "+ %s\n%!" (String.concat " " args);
  let code = Sys.command (String.concat " " (List.map Filename.quote args)) in
  if code <> 0 then fail "command failed (exit %d): %s" code
      (String.concat " " args)

let mtime p = try (Unix.stat p).Unix.st_mtime with _ -> 0.0
let newer a b = mtime a > mtime b

(* name, root, deps, is_library_crate. hb_pc_render is
   the shared device/math/png face (lib.rt); its
   welcome program/scene modules are not in the lib
   face and not compiled here. *)
let crates = [
  ("core", lib ^ "/core/src/lib.rt", [], true);
  ("os", lib ^ "/os/src/lib.rt", ["core"], true);
  ("global", lib ^ "/global/src/lib.rt", ["core"], true);
  ("access", lib ^ "/access/src/lib.rt", ["core"; "os"], true);
  ("alloc", lib ^ "/alloc/src/lib.rt", ["core"; "global"], true);
  ("heap", lib ^ "/heap/src/lib.rt", ["core"; "access"; "os"], true);
  ("std", lib ^ "/std/src/lib.rt",
   ["core"; "access"; "alloc"; "global"; "heap"; "os"], true);
  ("hb_pc_spirv", "crates/hb_pc_spirv/src/lib.rt",
   ["core"; "std"], false);
  ("hb_pc_graphics", "crates/hb_pc_graphics/src/lib.rt",
   ["core"; "std"; "hb_pc_spirv"], false);
  ("hb_gpu", "crates/hb_gpu/src/lib.rt",
   ["core"; "std"; "hb_pc_spirv"; "hb_pc_graphics"], false);
  ("hb_pc_render", "crates/hb_pc_render/src/lib.rt",
   ["core"; "std"; "hb_pc_spirv"; "hb_pc_graphics";
    "hb_gpu"], false);
  ("hb_pc_fast", "crates/hb_pc_fast/src/main.rt",
   ["core"; "std"; "hb_pc_spirv"; "hb_pc_graphics";
    "hb_gpu"; "hb_pc_render"], false);
]

let library_crates =
  String.concat ","
    (List.filter_map
       (fun (name, _, _, is_lib) -> if is_lib then Some name else None)
       crates)

let obj_dir = "build/pc-fast-obj"

let is_library name =
  List.exists (fun (n, _, _, is_lib) -> n = name && is_lib) crates

let artifact name ext =
  if is_library name then Rattle_std.artifact name ext
  else obj_dir ^ "/" ^ name ^ ext

let rec transitive name =
  let deps =
    match List.find_opt (fun (n, _, _, _) -> n = name) crates with
    | Some (_, _, deps, _) -> deps
    | None -> fail "unknown crate %s" name
  in
  let below = List.concat_map (fun d -> transitive d @ [d]) deps in
  List.fold_left
    (fun acc d -> if List.mem d acc then acc else acc @ [d])
    [] below

(* Any .rt under the crate src dir (one subdir level,
   hb_gpu sys/) newer than the object rebuilds it:
   hand-maintained file lists went stale before. *)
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

let src_dir_of root = Filename.dirname root

(* Crates rebuilt in this run: a rebuilt dependency
   invalidates every downstream object even when
   mtimes tie (rattle link rejects mixed versions). *)
let rebuilt = ref []

let build_crate (name, root, deps, is_lib) =
  if is_lib then
    Printf.printf
      "pc_fast_build: %s precompiled std (shared cache)\n%!" name
  else
  let rti = artifact name ".rti" in
  let rtc = artifact name ".rtc" in
  let rtb = artifact name ".rtb" in
  let rtg = artifact name ".rtg" in
  let rts = artifact name ".rts" in
  let stale =
    not (Sys.file_exists rts)
    || dir_newer (src_dir_of root) rts
    || List.exists
         (fun d -> newer (artifact d ".rti") rts
                   || newer (artifact d ".rts") rts
                   || List.mem d !rebuilt)
         (transitive name)
  in
  if not stale then
    Printf.printf "pc_fast_build: %s cached\n%!" name
  else begin
    rebuilt := name :: !rebuilt;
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
  let out =
    match List.tl (Array.to_list Sys.argv) with
    | [] -> "build/hb_pc_fast"
    | [ o ] when not (String.length o > 0 && o.[0] = '-') -> o
    | _ -> fail "usage: ocaml tools/pc_fast_build.ml [output]"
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
  let imports_o = obj_dir ^ "/hb_pc_fast.imports.o" in
  let image = obj_dir ^ "/hb_pc_fast.image" in
  run ([ rattle; "imports"; "--crate-name"; "hb_pc_fast";
         "--library-crates"; library_crates;
         "--output"; imports_o ] @ objects);
  run [ cc; imports_o; "-o"; image; vulkan_flag (); "-lpthread"; "-ldl"; "-lm" ];
  run ([ rattle; "link"; "--crate-name"; "hb_pc_fast";
         "--library-crates"; library_crates;
         "--output"; out; "--unproved"; "--image"; image ] @ objects);
  Printf.printf "pc_fast_build ok: hb_pc_fast -> %s\n%!" out
