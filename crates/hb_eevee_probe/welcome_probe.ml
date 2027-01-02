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

(* Byte floor-zone stats (compose retest round): the
   linear HDR factorial gates cannot see a downstream
   compose/tonemap change killing the reflection in
   the displayed byte frame, and the floor-vs-bob
   byte numbers previously existed only as a one-off
   commit-message measurement. Recompute them here
   from the evidence PPMs every run: zone y>=300 of
   854x480 (floor + reflection streak; same zone as
   the convergence-round numbers), lum =
   0.2126R+0.7152G+0.0722B, mean/p999/max via a
   0.1-byte histogram. Visibility floors below are
   set well under the measured contributions so a
   real kill trips them and calibration drift does
   not. Bob traced is the acceptance reference, not
   a gate target: the eevee floor mean staying above
   bob is a registered residual (diffuse/env round
   cut reflect+bloom 73.01 -> 57.38 vs bob 39.59;
   cubemap round cut it further to 52.19 by
   capturing the true scene cubemap into the env
   atlas and removing the CORE_BOOST energy
   injection; GGX convolve round cut it to 49.57
   (GGX importance prefilter atlas chain + body
   env-spec ENV_I factor + direct-light ambient
   floors removed as env-diffuse double count);
   the remaining gap is capture body/background
   brightness + evidence-tonemap distribution,
   reported, never hidden). *)
type zone = { zmean : float; zp999 : float; zmax : float }

let ppm_zone path =
  let ic = open_in_bin path in
  let n = in_channel_length ic in
  let b = Bytes.create n in
  really_input ic b 0 n;
  close_in ic;
  let i = ref 0 in
  let tok () =
    while !i < n
          && (let c = Bytes.get b !i in
              c = ' ' || c = '\n' || c = '\t' || c = '\r')
    do incr i done;
    let s = !i in
    while !i < n
          && (let c = Bytes.get b !i in
              c <> ' ' && c <> '\n' && c <> '\t' && c <> '\r')
    do incr i done;
    Bytes.sub_string b s (!i - s)
  in
  let magic = tok () in
  let w = int_of_string (tok ()) in
  let h = int_of_string (tok ()) in
  let _maxv = int_of_string (tok ()) in
  incr i;
  if magic <> "P6" || w <> 854 || h <> 480 then
    fail "floor-zone: %s not 854x480 P6 (%s %dx%d)"
      path magic w h;
  let hist = Array.make 2561 0 in
  let sum = ref 0.0 and mx = ref 0.0 and cnt = ref 0 in
  for y = 300 to h - 1 do
    let row = !i + y * w * 3 in
    for x = 0 to w - 1 do
      let j = row + x * 3 in
      let lum =
        0.2126 *. float_of_int (Char.code (Bytes.get b j))
        +. 0.7152
           *. float_of_int (Char.code (Bytes.get b (j + 1)))
        +. 0.0722
           *. float_of_int (Char.code (Bytes.get b (j + 2)))
      in
      sum := !sum +. lum;
      if lum > !mx then mx := lum;
      incr cnt;
      let bin = min 2560 (int_of_float (lum *. 10.0)) in
      hist.(bin) <- hist.(bin) + 1
    done
  done;
  let need = int_of_float (0.999 *. float_of_int !cnt) in
  let acc = ref 0 and p999 = ref 0.0 in
  for bin = 0 to 2560 do
    acc := !acc + hist.(bin);
    if !acc >= need && !p999 = 0.0 then
      p999 := float_of_int bin /. 10.0
  done;
  { zmean = !sum /. float_of_int !cnt; zp999 = !p999;
    zmax = !mx }

let floor_zone_report bob =
  let cell name path = (name, ppm_zone path) in
  let on = cell "on" "build/eevee-probe-welcome-composite.ppm" in
  let planar_off =
    cell "planar-off" "build/eevee-probe-welcome-off.ppm" in
  let env_off =
    cell "env-off" "build/eevee-probe-welcome-env-off.ppm" in
  let both_off =
    cell "both-off" "build/eevee-probe-welcome-both-off.ppm" in
  let bloom =
    cell "reflect+bloom" "build/eevee-probe-welcome-bloom.ppm" in
  let bloom_planar_off =
    cell "bloom-planar-off"
      "build/eevee-probe-welcome-bloom-planar-off.ppm" in
  let projective_off =
    cell "projective-off"
      "build/eevee-probe-welcome-projective-off.ppm" in
  let halo_legacy =
    cell "halo-legacy"
      "build/eevee-probe-welcome-halo-legacy.ppm" in
  let floor_spec =
    cell "floor-spec"
      "build/eevee-probe-welcome-floor-spec.ppm" in
  let floor_partition =
    cell "floor-partition"
      "build/eevee-probe-welcome-floor-partition.ppm" in
  (* Bob traced cell: decode the acceptance PNG to a
     build/ PPM via ffmpeg; missing bob/ffmpeg is a
     loud note and the eevee cells still gate. *)
  let bob_cell =
    if not (Sys.file_exists bob) then begin
      Printf.printf
        "eevee_probe_welcome: NOTE bob traced %s missing, \
         floor-zone bob cell skipped (loud, not faked)\n%!"
        bob;
      None
    end else begin
      let ppm = "build/eevee-probe-bob-welcome-854.ppm" in
      let args =
        [ "ffmpeg"; "-y"; "-loglevel"; "error"; "-i"; bob;
          "-vf"; "scale=854:480"; ppm ]
      in
      if Sys.command
           (String.concat " " (List.map Filename.quote args))
         <> 0
      then begin
        Printf.printf
          "eevee_probe_welcome: NOTE ffmpeg bob decode \
           failed, floor-zone bob cell skipped\n%!";
        None
      end else Some (cell "bob-traced" ppm)
    end
  in
  let cells =
    [ on; planar_off; env_off; both_off; bloom;
      bloom_planar_off; projective_off; halo_legacy;
      floor_spec; floor_partition ]
    @ (match bob_cell with Some c -> [ c ] | None -> [])
  in
  let lines =
    List.map
      (fun (name, z) ->
         Printf.sprintf
           "floor_zone_byte %s mean=%.2f p999=%.1f max=%.1f"
           name z.zmean z.zp999 z.zmax)
      cells
  in
  let planar = (snd on).zmean -. (snd planar_off).zmean in
  let env = (snd on).zmean -. (snd env_off).zmean in
  let interaction =
    (snd on).zmean -. (snd planar_off).zmean
    -. (snd env_off).zmean +. (snd both_off).zmean
  in
  let bloom_floor = (snd bloom).zmean -. (snd on).zmean in
  let bloom_planar =
    (snd bloom).zmean -. (snd bloom_planar_off).zmean
  in
  let contrib =
    Printf.sprintf
      "floor_zone_byte contrib planar=%+.2f env=%+.2f \
       interaction=%+.2f bloom_floor=%+.2f \
       bloom_planar=%+.2f projective=%+.2f halo=%+.2f \
       floor_spec=%+.2f floor_partition=%+.2f \
       p999_on_minus_planar_off=%+.1f \
       (zone y>=300, SwiftShader byte frame; bob traced \
       sole acceptance, eevee mean above bob is the \
       registered capture-brightness/tonemap residual)"
      planar env interaction bloom_floor bloom_planar
      ((snd on).zmean -. (snd projective_off).zmean)
      ((snd on).zmean -. (snd halo_legacy).zmean)
      ((snd floor_spec).zmean -. (snd on).zmean)
      ((snd floor_partition).zmean -. (snd on).zmean)
      ((snd on).zp999 -. (snd planar_off).zp999)
  in
  List.iter
    (fun l -> Printf.printf "eevee_probe_welcome: %s\n%!" l)
    (lines @ [ contrib ]);
  let oc =
    open_out_gen [ Open_append; Open_creat ] 0o644
      "build/eevee-probe-welcome.txt"
  in
  List.iter
    (fun l -> output_string oc (l ^ "\n"))
    (lines @ [ contrib ]);
  close_out oc;
  (* Visibility floors (measured GGX convolve
     round: planar +15.15, env +2.91, interaction
     +1.70, bloom_floor +1.09, bloom_planar
     +16.23, p999 gap +61.9; floors sit far below
     all of them, so trimming the mean cannot trim
     the reflection away unseen). *)
  if planar < 5.0 || env < 1.0 || bloom_floor < 0.5
     || bloom_planar < 5.0
     || (snd on).zp999 -. (snd planar_off).zp999 < 20.0
  then
    fail
      "floor-zone reflection not visible in byte frame: \
       planar %+.2f env %+.2f bloom_floor %+.2f \
       bloom_planar %+.2f p999 gap %+.1f"
      planar env bloom_floor bloom_planar
      ((snd on).zp999 -. (snd planar_off).zp999)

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
  floor_zone_report bob;
  print_endline
    "welcome probe ok: hb_eevee_probe welcome scene wiring verified"
