(* hb_eevee_probe welcome scene wiring driver (OCaml 4.14.1): build
   the standalone welcome binary (src/welcome_main.rt) through the
   rattle imports/image/link foreign chain (hb_gpu::sys
   extern "C" Vulkan; same shape as tools/gpu_build.ml,
   which this line may not modify) and run it.
   Usage from repo root:
     ocaml -I tools crates/hb_eevee_probe/welcome_probe.ml
   Rattle --unproved, std via precompiled .rti reuse
   (tools/rattle_std.ml). Intermediates cache in
   build/eevee-probe-welcome-obj/ by mtime. VK_ICD_FILENAMES
   defaults to the SwiftShader ICD when unset and present;
   no ICD/device is a loud BLOCKED (exit 3) from the
   binary, never a fake frame. Evidence:
   build/eevee-probe-welcome* (never preview/), plus a
   side-by-side PNG: eevee welcome reflection frame
   (left, non-acceptance) vs bob traced welcome
   preview/png/playcanvas_welcome.png (right, sole
   acceptance), composed with ffmpeg when available;
   missing ffmpeg/preview is a loud note, the eevee
   frame itself is never faked. *)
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
    (fun msg -> prerr_endline ("eevee_probe_welcome: " ^ msg); exit 2)
    fmt

let run args =
  Printf.printf "+ %s\n%!" (String.concat " " args);
  let code =
    Sys.command (String.concat " " (List.map Filename.quote args))
  in
  if code <> 0 then
    fail "command failed (exit %d): %s" code (String.concat " " args)

let mtime p = try (Unix.stat p).Unix.st_mtime with _ -> 0.0
let newer a b = mtime a > mtime b

(* name, root, deps, src dir scanned for staleness *)
let crates = [
  ("hb_pc_spirv", "crates/hb_pc_spirv/src/lib.rt",
   ["core"; "std"], "crates/hb_pc_spirv/src");
  ("hb_pc_graphics", "crates/hb_pc_graphics/src/lib.rt",
   ["core"; "std"; "hb_pc_spirv"], "crates/hb_pc_graphics/src");
  ("hb_gpu", "crates/hb_gpu/src/lib.rt",
   ["core"; "std"; "hb_pc_spirv"; "hb_pc_graphics"],
   "crates/hb_gpu/src");
  ("hb_eevee_probe", "crates/hb_eevee_probe/src/lib.rt",
   ["core"; "std"], "crates/hb_eevee_probe/src");
  ("hb_eevee_probe_welcome", "crates/hb_eevee_probe/src/welcome_main.rt",
   ["core"; "std"; "hb_gpu"; "hb_pc_spirv"; "hb_eevee_probe"],
   "crates/hb_eevee_probe/src");
]

let obj_dir = "build/eevee-probe-welcome-obj"
let artifact name ext = obj_dir ^ "/" ^ name ^ ext

let rec transitive name =
  let deps =
    match List.find_opt (fun (n, _, _, _) -> n = name) crates with
    | Some (_, _, deps, _) ->
        List.filter
          (fun d -> List.exists (fun (n, _, _, _) -> n = d) crates)
          deps
    | None -> fail "unknown crate %s" name
  in
  let below = List.concat_map (fun d -> transitive d @ [d]) deps in
  List.fold_left
    (fun acc d -> if List.mem d acc then acc else acc @ [d])
    [] below

let dir_newer dir rts =
  let entries =
    try Sys.readdir dir |> Array.to_list with _ -> []
  in
  List.exists
    (fun f ->
       (Filename.check_suffix f ".rt"
        && newer (dir ^ "/" ^ f) rts)
       (* hb_gpu sys/ subdir modules *)
       || (try
             let sub = dir ^ "/" ^ f in
             (Unix.stat sub).Unix.st_kind = Unix.S_DIR
             && Array.exists
                  (fun g ->
                     Filename.check_suffix g ".rt"
                     && newer (sub ^ "/" ^ g) rts)
                  (Sys.readdir sub)
           with _ -> false))
    entries

let dep_artifact d ext =
  if List.exists (fun (n, _, _, _) -> n = d) crates then artifact d ext
  else Rattle_std.artifact d ext

let build_crate (name, root, deps, dir) =
  let rti = artifact name ".rti" in
  let rtc = artifact name ".rtc" in
  let rtb = artifact name ".rtb" in
  let rtg = artifact name ".rtg" in
  let rts = artifact name ".rts" in
  let stale =
    not (Sys.file_exists rts)
    || newer root rts
    || dir_newer dir rts
    || List.exists
         (fun d -> newer (dep_artifact d ".rti") rts)
         (transitive name)
  in
  if not stale then
    Printf.printf "eevee_probe_welcome: %s cached\n%!" name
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
      ([ "--output"; rti; "--codegen-output"; rtc ] @ dep_args @ [ root ]);
    step "bodies"
      ([ "--output"; rtb; "--export-output"; rtg ] @ dep_args @ [ root ]);
    step "object"
      ([ "--output"; rts; rtb ]
       @ List.map (fun d -> dep_artifact d ".rtg")
           ([ "core"; "os"; "global"; "access"; "alloc"; "heap";
              "std" ]
            @ transitive name))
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
  if not (Sys.file_exists rattle) then
    fail "rattle not found at %s (set $RATTLE)" rattle;
  ignore (Sys.command ("mkdir -p " ^ Filename.quote obj_dir));
  ignore (Rattle_std.ensure ~rattle ~lib);
  List.iter build_crate crates;
  let std_objects =
    List.map
      (fun n -> Rattle_std.artifact n ".rts")
      [ "core"; "os"; "global"; "access"; "alloc"; "heap"; "std" ]
  in
  let objects =
    std_objects
    @ List.map (fun (name, _, _, _) -> artifact name ".rts") crates
  in
  let imports_o = obj_dir ^ "/hb_eevee_probe_welcome.imports.o" in
  let image = obj_dir ^ "/hb_eevee_probe_welcome.image" in
  let out = obj_dir ^ "/hb_eevee_probe_welcome" in
  run ([ rattle; "imports"; "--crate-name"; "hb_eevee_probe_welcome";
         "--library-crates"; Rattle_std.library_crates;
         "--output"; imports_o ] @ objects);
  run [ cc; imports_o; "-o"; image; vulkan_flag ();
        "-lpthread"; "-ldl"; "-lm" ];
  run ([ rattle; "link"; "--crate-name"; "hb_eevee_probe_welcome";
         "--library-crates"; Rattle_std.library_crates;
         "--output"; out; "--unproved"; "--image"; image ] @ objects);
  (match Sys.getenv_opt "VK_ICD_FILENAMES" with
   | Some _ -> ()
   | None ->
       let icd = "/opt/meta-chromium/vk_swiftshader_icd.json" in
       if Sys.file_exists icd then begin
         Unix.putenv "VK_ICD_FILENAMES" icd;
         Printf.printf
           "eevee_probe_welcome: VK_ICD_FILENAMES=%s (SwiftShader)\n%!" icd
       end);
  Printf.printf "+ %s\n%!" out;
  let code = Sys.command (Filename.quote out) in
  if code <> 0 then exit code;
  (* Side-by-side vs bob traced welcome (acceptance). *)
  let bob = "preview/png/playcanvas_welcome.png" in
  let side = "build/eevee-probe-welcome-sidebyside.png" in
  if not (Sys.file_exists bob) then
    Printf.printf
      "eevee_probe_welcome: NOTE bob traced %s missing, \
       side-by-side skipped (loud, not faked)\n%!" bob
  else begin
    let label txt x =
      Printf.sprintf
        "drawtext=text='%s':x=%d:y=10:fontsize=22:\
         fontcolor=white:box=1:boxcolor=black@0.55" txt x
    in
    let filter labeled =
      "[0]scale=854:480[a];[1]scale=854:480[b];\
       [2]scale=854:480[d];[3]scale=854:480[e];\
       [a][b][d][e]hstack=inputs=4[c]"
      ^ (if labeled then
           ";[c]"
           ^ label "eevee reflect+bloom (non-acc.)" 12
           ^ "," ^ label "eevee reflect no bloom" 866
           ^ "," ^ label "eevee bloom planar-off" 1720
           ^ "," ^ label "bob traced (acceptance)" 2574
           ^ "[out]"
         else "")
    in
    let ffmpeg labeled =
      let args =
        [ "ffmpeg"; "-y"; "-loglevel"; "error";
          "-i"; "build/eevee-probe-welcome-bloom.ppm";
          "-i"; "build/eevee-probe-welcome-composite.ppm";
          "-i"; "build/eevee-probe-welcome-bloom-planar-off.ppm";
          "-i"; bob; "-filter_complex"; filter labeled;
          "-map"; (if labeled then "[out]" else "[c]");
          "-frames:v"; "1"; side ]
      in
      Printf.printf "+ %s\n%!" (String.concat " " args);
      Sys.command (String.concat " " (List.map Filename.quote args))
    in
    if ffmpeg true <> 0 && ffmpeg false <> 0 then
      Printf.printf
        "eevee_probe_welcome: NOTE ffmpeg side-by-side \
         failed, eevee frame stands alone in build/\n%!"
    else
      Printf.printf
        "eevee_probe_welcome: side-by-side %s \
         (eevee reflect+bloom | reflect no-bloom | \
          bloom planar-off | bob traced)\n%!"
        side
  end;
  print_endline
    "welcome probe ok: hb_eevee_probe welcome scene wiring verified"
