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
     bob traced sole acceptance";;

(* ---- Welcome scene wiring stage ----
   Real Extract + GLB parts (gen.ml regenerated when
   missing, same as tools/pc_render_welcome.ml) ->
   executor shading steps rasterise welcome on CPU ->
   film accumulate/resolve/display on GPU (SwiftShader)
   at 854x480 -> side-by-side + quantified comparison
   against the bob traced preview under build/ only.
   bob traced remains the sole acceptance truth; the
   eevee frame enters no preview/gallery/ledger and the
   numbers below are a difference report, not a
   similarity score. *)
#use "png_palette.ml";;

let decode_png path =
  let data = Png_palette.read_file path in
  if String.length data < 8
     || String.sub data 0 8 <> "\137PNG\r\n\026\n" then
    failwith (path ^ " is not a PNG");
  let pos = ref 8 in
  let w = ref 0 and h = ref 0 and ctype = ref (-1) in
  let idat = Buffer.create 65536 in
  while !pos + 8 <= String.length data do
    let len = Png_palette.be32 data !pos in
    let typ = String.sub data (!pos + 4) 4 in
    let chunk = String.sub data (!pos + 8) len in
    (match typ with
     | "IHDR" ->
         w := Png_palette.be32 chunk 0;
         h := Png_palette.be32 chunk 4;
         if Char.code chunk.[8] <> 8 then
           failwith (path ^ " bit depth <> 8");
         ctype := Char.code chunk.[9];
         if Char.code chunk.[12] <> 0 then
           failwith (path ^ " interlaced, unsupported")
     | "IDAT" -> Buffer.add_string idat chunk
     | _ -> ());
    pos := !pos + 12 + len
  done;
  let channels =
    match !ctype with
    | 2 -> 3
    | 6 -> 4
    | other ->
        failwith
          (Printf.sprintf "%s colour type %d" path other)
  in
  let raw = Png_palette.inflate_zlib (Buffer.contents idat) in
  let stride = !w * channels in
  let out = Bytes.create (!w * !h * 3) in
  let prev = Bytes.make stride '\000' in
  for y = 0 to !h - 1 do
    let filter = Char.code raw.[y * (stride + 1)] in
    let row =
      Bytes.of_string
        (String.sub raw (y * (stride + 1) + 1) stride)
    in
    for x = 0 to stride - 1 do
      let a =
        if x >= channels then
          Char.code (Bytes.get row (x - channels))
        else 0
      in
      let b = Char.code (Bytes.get prev x) in
      let c =
        if x >= channels then
          Char.code (Bytes.get prev (x - channels))
        else 0
      in
      let v = Char.code (Bytes.get row x) in
      let recon =
        match filter with
        | 0 -> v
        | 1 -> (v + a) land 0xFF
        | 2 -> (v + b) land 0xFF
        | 3 -> (v + (a + b) / 2) land 0xFF
        | 4 ->
            let p = a + b - c in
            let pa = abs (p - a) and pb = abs (p - b)
            and pc = abs (p - c) in
            let pr =
              if pa <= pb && pa <= pc then a
              else if pb <= pc then b
              else c
            in
            (v + pr) land 0xFF
        | other ->
            failwith
              (Printf.sprintf "%s filter %d" path other)
      in
      Bytes.set row x (Char.chr recon)
    done;
    Bytes.blit row 0 prev 0 stride;
    for x = 0 to !w - 1 do
      for ch = 0 to 2 do
        Bytes.set out ((y * !w + x) * 3 + ch)
          (Bytes.get row (x * channels + ch))
      done
    done
  done;
  (!w, !h, Bytes.to_string out)

let read_ppm path =
  let data = Png_palette.read_file path in
  let header = "P6\n854 480\n255\n" in
  let hlen = String.length header in
  if String.length data <> hlen + 854 * 480 * 3
     || String.sub data 0 hlen <> header then
    failwith (path ^ " is not an 854x480 P6 ppm");
  String.sub data hlen (854 * 480 * 3)

(* mean_rgb, coverage proxy (lum > corner lum + 12),
   reflection-zone (bottom 38% rows) mean lum + bright
   fraction (lum > 60), plus display bands
   (bright>128, core>200, halo 96..128, dark<32 as
   fractions, max lum) -- the overshoot-convergence
   caliber, single-sourced here so retests need no
   build/ scratch stats script. *)
let frame_stats w h rgb =
  let n = w * h in
  let lum i =
    let r = float_of_int (Char.code rgb.[i * 3]) in
    let g = float_of_int (Char.code rgb.[i * 3 + 1]) in
    let b = float_of_int (Char.code rgb.[i * 3 + 2]) in
    (0.2126 *. r) +. (0.7152 *. g) +. (0.0722 *. b)
  in
  let corner = lum 0 in
  let sum = Array.make 3 0.0 in
  let covered = ref 0 in
  let zone_y = int_of_float (0.62 *. float_of_int h) in
  let zone_n = ref 0 and zone_sum = ref 0.0 in
  let zone_bright = ref 0 in
  let bright128 = ref 0 and core200 = ref 0 in
  let halo = ref 0 and dark32 = ref 0 in
  let max_lum = ref 0.0 in
  for y = 0 to h - 1 do
    for x = 0 to w - 1 do
      let i = (y * w) + x in
      for ch = 0 to 2 do
        sum.(ch) <-
          sum.(ch) +. float_of_int (Char.code rgb.[i * 3 + ch])
      done;
      let l = lum i in
      if l > corner +. 12.0 then incr covered;
      if l > 128.0 then incr bright128;
      if l > 200.0 then incr core200;
      if l >= 96.0 && l <= 128.0 then incr halo;
      if l < 32.0 then incr dark32;
      if l > !max_lum then max_lum := l;
      if y >= zone_y then begin
        incr zone_n;
        zone_sum := !zone_sum +. l;
        if l > 60.0 then incr zone_bright
      end
    done
  done;
  let frac c = float_of_int c /. float_of_int n in
  ( Array.map (fun s -> s /. float_of_int n) sum,
    frac !covered,
    !zone_sum /. float_of_int !zone_n,
    float_of_int !zone_bright /. float_of_int !zone_n,
    (frac !bright128, frac !core200, frac !halo,
     frac !dark32, !max_lum) )

let band_line who (bright, core, halo, dark, max_lum) =
  Printf.sprintf
    "%s bands bright>128 %.2f%% core>200 %.2f%% \
     halo96-128 %.2f%% dark<32 %.2f%% max_lum %.1f"
    who (100.0 *. bright) (100.0 *. core) (100.0 *. halo)
    (100.0 *. dark) max_lum

(* Bright core / halo must stay visibly non-zero: a
   convergence trim that kills bloom/reflect glow or
   the bright core is a regression, not a pass. *)
let assert_bands_visible scene (bright, core, halo, _, max_lum) =
  if bright <= 0.0 || core <= 0.0 || halo <= 0.0
     || max_lum <= 200.0
  then
    failwith
      (Printf.sprintf
         "%s eevee bands not visible: bright %.4f core \
          %.4f halo %.4f max_lum %.1f"
         scene bright core halo max_lum)

let contains hay needle =
  let hn = String.length hay and nn = String.length needle in
  let rec go i =
    i + nn <= hn
    && (String.sub hay i nn = needle || go (i + 1))
  in
  nn = 0 || go 0

(* Echo a compose run log and gate on the bloom /
   planar-reflect stages reporting present (non-zero
   bright_px/halo_px and reflected_px in the binary);
   a silent stage death must fail the probe. *)
let assert_compose_log scene path =
  let ic = open_in_bin path in
  let len = in_channel_length ic in
  let data = Bytes.create len in
  really_input ic data 0 len;
  close_in ic;
  let text = Bytes.to_string data in
  print_string text;
  flush stdout;
  if not (contains text "(bloom present: true)") then
    failwith (scene ^ " compose bloom stage not present");
  if not (contains text "(planar layer present: true)")
  then
    failwith (scene ^ " compose reflect stage not present");
  (* Directional IBL + body/floor bounce must report
     present on welcome (declared body/floor parts);
     car declares neither, so its bounce is honestly
     zero and not gated here. *)
  if scene = "welcome"
     && not (contains text "(indirect present: true)")
  then
    failwith (scene ^ " compose indirect stage not present")

let () =
  let welcome_dir = "examples/playcanvas_welcome" in
  if not (Sys.file_exists (welcome_dir ^ "/body.glb")) then begin
    if Sys.getenv_opt "HB_CLI" = None
       && Sys.file_exists "build/hb_cli" then
      Unix.putenv "HB_CLI"
        (Filename.concat (Sys.getcwd ()) "build/hb_cli");
    run
      [ "sh"; "-c";
        "cd " ^ Filename.quote welcome_dir ^ " && ocaml gen.ml" ]
  end;
  let icd =
    getenv_or "EEVEE_GPU_ICD"
      "/opt/meta-chromium/vk_swiftshader_icd.json"
  in
  let ev = getenv_or "EEVEE_WELCOME_EV" "0.0" in
  let cmd =
    "VK_ICD_FILENAMES=" ^ Filename.quote icd ^ " "
    ^ String.concat " "
        (List.map Filename.quote
           [ gpu_bin; "--welcome"; welcome_dir;
             "build/eevee-welcome"; "16"; ev ])
  in
  Printf.printf "+ %s\n%!" cmd;
  let code = Sys.command cmd in
  if code <> 0 then begin
    Printf.eprintf
      "eevee-welcome probe FAILED: binary exit %d \
       (3 = no Vulkan ICD/device or missing GLB part, \
       loud BLOCKED)\n%!"
      code;
    exit code
  end;
  verify_ppm "build/eevee-welcome.ppm" 854 480;
  verify_ppm "build/eevee-welcome-cpu.ppm" 854 480;
  let eevee = read_ppm "build/eevee-welcome.ppm" in
  let (bw, bh, bob) =
    decode_png "preview/png/playcanvas_welcome.png"
  in
  if bw <> 854 || bh <> 480 then
    failwith
      (Printf.sprintf "bob preview %dx%d, want 854x480" bw bh);
  let n = 854 * 480 in
  let mae = Array.make 3 0.0 in
  let mse = ref 0.0 in
  for i = 0 to n - 1 do
    for ch = 0 to 2 do
      let d =
        float_of_int (Char.code eevee.[i * 3 + ch])
        -. float_of_int (Char.code bob.[i * 3 + ch])
      in
      mae.(ch) <- mae.(ch) +. abs_float d;
      mse := !mse +. (d *. d)
    done
  done;
  let mae = Array.map (fun s -> s /. float_of_int n) mae in
  let rmse = sqrt (!mse /. float_of_int (n * 3)) in
  let (bmean, bcov, bzone, bbright, bbands) =
    frame_stats 854 480 bob
  in
  let (emean, ecov, ezone, ebright, ebands) =
    frame_stats 854 480 eevee
  in
  assert_bands_visible "frame" ebands;
  let side = Bytes.create (854 * 2 * 480 * 3) in
  for y = 0 to 479 do
    Bytes.blit_string bob (y * 854 * 3) side
      (y * 854 * 2 * 3) (854 * 3);
    Bytes.blit_string eevee (y * 854 * 3) side
      ((y * 854 * 2 * 3) + (854 * 3)) (854 * 3)
  done;
  Png_palette.write_png_rgb8
    "build/eevee-welcome-side-by-side.png" (854 * 2) 480
    (Bytes.to_string side);
  let lines =
    [ "eevee welcome vs bob traced (854x480, build/ only)";
      "left=bob traced preview/png/playcanvas_welcome.png \
       right=eevee (welcome Extract+GLB CPU raster -> \
       executor -> GPU film SwiftShader)";
      Printf.sprintf
        "bob   mean_rgb=(%.1f,%.1f,%.1f) coverage_proxy=%.4f \
         reflection_zone_mean_lum=%.1f bright_frac=%.4f"
        bmean.(0) bmean.(1) bmean.(2) bcov bzone bbright;
      Printf.sprintf
        "eevee mean_rgb=(%.1f,%.1f,%.1f) coverage_proxy=%.4f \
         reflection_zone_mean_lum=%.1f bright_frac=%.4f"
        emean.(0) emean.(1) emean.(2) ecov ezone ebright;
      band_line "bob  " bbands;
      band_line "eevee" ebands;
      Printf.sprintf
        "diff mae_rgb=(%.2f,%.2f,%.2f) rmse=%.2f \
         mean_delta=(%.1f,%.1f,%.1f) coverage_delta=%.4f \
         zone_lum_delta=%.1f zone_bright_delta=%.4f (byte \
         units; different renderer/lighting, not a \
         similarity score, no ledger)"
        mae.(0) mae.(1) mae.(2) rmse
        (emean.(0) -. bmean.(0))
        (emean.(1) -. bmean.(1))
        (emean.(2) -. bmean.(2))
        (ecov -. bcov) (ezone -. bzone) (ebright -. bbright) ]
  in
  List.iter print_endline lines;
  let oc = open_out "build/eevee-welcome-stats.txt" in
  List.iter (fun l -> output_string oc (l ^ "\n")) lines;
  close_out oc;
  print_endline
    "probe ok: eevee welcome frame executed (Extract+GLB \
     raster, GPU film SwiftShader) and compared against \
     bob traced preview under build/; bob traced sole \
     acceptance, eevee frame in no preview/ledger"

(* ---- Full-frame composition stage (compose_main.rt) ----
   All eight hb_eevee_* crates linked read-only into one
   standalone root: welcome Extract+GLB through sync ->
   shadow -> GBuffer/deferred -> lighting -> probe/
   planar -> volume -> post -> film (GPU film on
   SwiftShader) at 854x480, quantified against the bob
   traced preview under build/ only. Difference report,
   not a similarity score; bob traced sole acceptance,
   composed frame in no preview/gallery/ledger. *)
let compose_bin = "build/eevee-compose"

let compose_crates = [
  ("hb_pc_spirv", "crates/hb_pc_spirv/src/lib.rt",
   ["core"; "std"]);
  ("hb_pc_graphics", "crates/hb_pc_graphics/src/lib.rt",
   ["core"; "std"; "hb_pc_spirv"]);
  ("hb_eevee_core", "crates/hb_eevee_core/src/lib.rt",
   ["core"; "std"]);
  ("hb_eevee_light", "crates/hb_eevee_light/src/lib.rt",
   ["core"; "std"]);
  ("hb_eevee_probe", "crates/hb_eevee_probe/src/lib.rt",
   ["core"; "std"]);
  ("hb_eevee_deferred", "crates/hb_eevee_deferred/src/lib.rt",
   ["core"; "std"]);
  ("hb_eevee_volume", "crates/hb_eevee_volume/src/lib.rt",
   ["core"; "std"]);
  ("hb_eevee_material", "crates/hb_eevee_material/src/lib.rt",
   ["core"; "std"]);
  ("hb_eevee_post", "crates/hb_eevee_post/src/lib.rt",
   ["core"; "std"]);
  ("hb_eevee_shader", "crates/hb_eevee_shader/src/lib.rt",
   ["core"; "std"; "hb_pc_spirv"]);
  ("hb_gpu", "crates/hb_gpu/src/lib.rt",
   ["core"; "std"; "hb_pc_spirv"; "hb_pc_graphics"]);
  ("eevee_compose", "crates/hb_eevee_core/src/compose_main.rt",
   ["core"; "std"; "hb_eevee_core"; "hb_eevee_light";
    "hb_eevee_probe"; "hb_eevee_deferred"; "hb_eevee_volume";
    "hb_eevee_material"; "hb_eevee_post"; "hb_eevee_shader";
    "hb_pc_spirv"; "hb_gpu"]);
]

(* build_gpu_crate/gpu_deps read gpu_crates; the compose
   graph is a superset with the same per-crate deps, so
   register it by rebuilding the lookup through a
   shadow list the helpers consult first. *)
let compose_deps name =
  match List.find_opt (fun (n, _, _) -> n = name) compose_crates with
  | Some (_, _, deps) -> deps
  | None -> gpu_deps name

let rec compose_transitive name =
  let below =
    List.concat_map
      (fun d -> compose_transitive d @ [d]) (compose_deps name)
  in
  List.fold_left
    (fun acc d -> if List.mem d acc then acc else acc @ [d])
    [] below

let build_compose_crate (name, root, deps) =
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
         (compose_transitive name)
  in
  if not stale then
    Printf.printf "eevee-compose probe: %s cached\n%!" name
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
           (compose_transitive name))
  end

let () =
  ignore (Sys.command ("mkdir -p " ^ Filename.quote gpu_obj_dir));
  ignore (Rattle_std.ensure ~rattle ~lib);
  List.iter build_compose_crate compose_crates;
  let objects =
    List.map (fun (name, _) -> gpu_artifact name ".rts")
      Rattle_std.crates
    @ List.map (fun (name, _, _) -> gpu_artifact name ".rts")
        compose_crates
  in
  let imports_o = gpu_obj_dir ^ "/eevee_compose.imports.o" in
  let image = gpu_obj_dir ^ "/eevee_compose.image" in
  run ([ rattle; "imports"; "--crate-name"; "eevee_compose";
         "--library-crates"; Rattle_std.library_crates;
         "--output"; imports_o ] @ objects);
  run [ cc; imports_o; "-o"; image; vulkan_flag ();
        "-lpthread"; "-ldl"; "-lm" ];
  run ([ rattle; "link"; "--crate-name"; "eevee_compose";
         "--library-crates"; Rattle_std.library_crates;
         "--output"; compose_bin; "--unproved"; "--image"; image ]
       @ objects);
  let icd =
    getenv_or "EEVEE_GPU_ICD"
      "/opt/meta-chromium/vk_swiftshader_icd.json"
  in
  let samples = getenv_or "EEVEE_COMPOSE_SAMPLES" "8" in
  let cmd =
    "VK_ICD_FILENAMES=" ^ Filename.quote icd ^ " "
    ^ String.concat " "
        (List.map Filename.quote
           [ compose_bin; "examples/playcanvas_welcome";
             "build/eevee-compose"; samples; "0.0" ])
    ^ " > build/eevee-compose-welcome.log 2>&1"
  in
  Printf.printf "+ %s\n%!" cmd;
  let code = Sys.command cmd in
  if code <> 0 then begin
    ignore (Sys.command "cat build/eevee-compose-welcome.log");
    Printf.eprintf
      "eevee-compose probe FAILED: binary exit %d \
       (3 = no Vulkan ICD/device or missing GLB part, \
       loud BLOCKED)\n%!"
      code;
    exit code
  end;
  assert_compose_log "welcome"
    "build/eevee-compose-welcome.log";
  verify_ppm "build/eevee-compose.ppm" 854 480;
  verify_ppm "build/eevee-compose-cpu.ppm" 854 480;
  let eevee = read_ppm "build/eevee-compose.ppm" in
  let (bw, bh, bob) =
    decode_png "preview/png/playcanvas_welcome.png"
  in
  if bw <> 854 || bh <> 480 then
    failwith
      (Printf.sprintf "bob preview %dx%d, want 854x480" bw bh);
  let n = 854 * 480 in
  let mae = Array.make 3 0.0 in
  let mse = ref 0.0 in
  for i = 0 to n - 1 do
    for ch = 0 to 2 do
      let d =
        float_of_int (Char.code eevee.[i * 3 + ch])
        -. float_of_int (Char.code bob.[i * 3 + ch])
      in
      mae.(ch) <- mae.(ch) +. abs_float d;
      mse := !mse +. (d *. d)
    done
  done;
  let mae = Array.map (fun s -> s /. float_of_int n) mae in
  let rmse = sqrt (!mse /. float_of_int (n * 3)) in
  let (bmean, bcov, bzone, bbright, bbands) =
    frame_stats 854 480 bob
  in
  let (emean, ecov, ezone, ebright, ebands) =
    frame_stats 854 480 eevee
  in
  assert_bands_visible "frame" ebands;
  let side = Bytes.create (854 * 2 * 480 * 3) in
  for y = 0 to 479 do
    Bytes.blit_string bob (y * 854 * 3) side
      (y * 854 * 2 * 3) (854 * 3);
    Bytes.blit_string eevee (y * 854 * 3) side
      ((y * 854 * 2 * 3) + (854 * 3)) (854 * 3)
  done;
  Png_palette.write_png_rgb8
    "build/eevee-compose-side-by-side.png" (854 * 2) 480
    (Bytes.to_string side);
  let lines =
    [ "eevee compose vs bob traced (854x480, build/ only)";
      "left=bob traced preview/png/playcanvas_welcome.png \
       right=eevee compose (sync->shadow->gbuffer->lighting\
       ->probe/planar->volume->post->film, SwiftShader)";
      Printf.sprintf
        "bob   mean_rgb=(%.1f,%.1f,%.1f) coverage_proxy=%.4f \
         reflection_zone_mean_lum=%.1f bright_frac=%.4f"
        bmean.(0) bmean.(1) bmean.(2) bcov bzone bbright;
      Printf.sprintf
        "eevee mean_rgb=(%.1f,%.1f,%.1f) coverage_proxy=%.4f \
         reflection_zone_mean_lum=%.1f bright_frac=%.4f"
        emean.(0) emean.(1) emean.(2) ecov ezone ebright;
      band_line "bob  " bbands;
      band_line "eevee" ebands;
      Printf.sprintf
        "diff mae_rgb=(%.2f,%.2f,%.2f) rmse=%.2f \
         mean_delta=(%.1f,%.1f,%.1f) coverage_delta=%.4f \
         zone_lum_delta=%.1f zone_bright_delta=%.4f (byte \
         units; different renderer/lighting, not a \
         similarity score, no ledger)"
        mae.(0) mae.(1) mae.(2) rmse
        (emean.(0) -. bmean.(0))
        (emean.(1) -. bmean.(1))
        (emean.(2) -. bmean.(2))
        (ecov -. bcov) (ezone -. bzone) (ebright -. bbright) ]
  in
  List.iter print_endline lines;
  let oc = open_out "build/eevee-compose-stats.txt" in
  List.iter (fun l -> output_string oc (l ^ "\n")) lines;
  close_out oc;
  print_endline
    "probe ok: eevee compose frame executed (all eight \
     hb_eevee_* crates, GPU film SwiftShader) and compared \
     against bob traced preview under build/; bob traced \
     sole acceptance, eevee frame in no preview/ledger"

(* ---- Car second-scene composition stage ----
   Same compose root, car Extract + 118 true GLB parts
   (gen.ml pinned fetch when missing) through sync ->
   shadow -> gbuffer/deferred -> lighting ->
   probe/planar reflect -> volume -> post GTAO+bloom
   -> film (GPU film SwiftShader) at 854x480,
   quantified against the bob traced car preview
   under build/ only. Bloom/reflect are true stages
   (binary prints bright_px/reflected_px); difference
   report, not a similarity score; bob traced sole
   acceptance, frame in no preview/gallery/ledger. *)
let () =
  let car_dir = "examples/playcanvas_car" in
  if not (Sys.file_exists (car_dir ^ "/CarConcept.glb"))
     || not (Sys.file_exists (car_dir ^ "/car-showroom.glb"))
  then
    run
      [ "sh"; "-c";
        "cd " ^ Filename.quote car_dir ^ " && ocaml gen.ml" ];
  let icd =
    getenv_or "EEVEE_GPU_ICD"
      "/opt/meta-chromium/vk_swiftshader_icd.json"
  in
  let samples = getenv_or "EEVEE_COMPOSE_SAMPLES" "8" in
  let ev = getenv_or "EEVEE_CAR_EV" "0.0" in
  let cmd =
    "VK_ICD_FILENAMES=" ^ Filename.quote icd ^ " "
    ^ String.concat " "
        (List.map Filename.quote
           [ compose_bin; car_dir; "build/eevee-compose-car";
             samples; ev ])
    ^ " > build/eevee-compose-car.log 2>&1"
  in
  Printf.printf "+ %s\n%!" cmd;
  let code = Sys.command cmd in
  if code <> 0 then begin
    ignore (Sys.command "cat build/eevee-compose-car.log");
    Printf.eprintf
      "eevee-compose-car probe FAILED: binary exit %d \
       (3 = no Vulkan ICD/device or missing GLB part, \
       loud BLOCKED)\n%!"
      code;
    exit code
  end;
  assert_compose_log "car" "build/eevee-compose-car.log";
  verify_ppm "build/eevee-compose-car.ppm" 854 480;
  verify_ppm "build/eevee-compose-car-cpu.ppm" 854 480;
  let eevee = read_ppm "build/eevee-compose-car.ppm" in
  let (bw, bh, bob) = decode_png "preview/png/playcanvas_car.png" in
  if bw <> 854 || bh <> 480 then
    failwith
      (Printf.sprintf "bob car preview %dx%d, want 854x480" bw bh);
  let n = 854 * 480 in
  let mae = Array.make 3 0.0 in
  let mse = ref 0.0 in
  for i = 0 to n - 1 do
    for ch = 0 to 2 do
      let d =
        float_of_int (Char.code eevee.[i * 3 + ch])
        -. float_of_int (Char.code bob.[i * 3 + ch])
      in
      mae.(ch) <- mae.(ch) +. abs_float d;
      mse := !mse +. (d *. d)
    done
  done;
  let mae = Array.map (fun s -> s /. float_of_int n) mae in
  let rmse = sqrt (!mse /. float_of_int (n * 3)) in
  let (bmean, bcov, bzone, bbright, bbands) =
    frame_stats 854 480 bob
  in
  let (emean, ecov, ezone, ebright, ebands) =
    frame_stats 854 480 eevee
  in
  assert_bands_visible "frame" ebands;
  let side = Bytes.create (854 * 2 * 480 * 3) in
  for y = 0 to 479 do
    Bytes.blit_string bob (y * 854 * 3) side (y * 854 * 2 * 3)
      (854 * 3);
    Bytes.blit_string eevee (y * 854 * 3) side
      ((y * 854 * 2 * 3) + (854 * 3)) (854 * 3)
  done;
  Png_palette.write_png_rgb8
    "build/eevee-compose-car-side-by-side.png" (854 * 2) 480
    (Bytes.to_string side);
  let lines =
    [ "eevee compose car vs bob traced (854x480, build/ only)";
      "left=bob traced preview/png/playcanvas_car.png \
       right=eevee compose car (sync->shadow->gbuffer->lighting\
       ->probe/planar reflect->volume->post GTAO+bloom->film, \
       SwiftShader; bloom+reflect stages present, see binary \
       bright_px/reflected_px)";
      Printf.sprintf
        "bob   mean_rgb=(%.1f,%.1f,%.1f) coverage_proxy=%.4f \
         reflection_zone_mean_lum=%.1f bright_frac=%.4f"
        bmean.(0) bmean.(1) bmean.(2) bcov bzone bbright;
      Printf.sprintf
        "eevee mean_rgb=(%.1f,%.1f,%.1f) coverage_proxy=%.4f \
         reflection_zone_mean_lum=%.1f bright_frac=%.4f"
        emean.(0) emean.(1) emean.(2) ecov ezone ebright;
      band_line "bob  " bbands;
      band_line "eevee" ebands;
      Printf.sprintf
        "diff mae_rgb=(%.2f,%.2f,%.2f) rmse=%.2f \
         mean_delta=(%.1f,%.1f,%.1f) coverage_delta=%.4f \
         zone_lum_delta=%.1f zone_bright_delta=%.4f (byte \
         units; different renderer/lighting, not a \
         similarity score, no ledger)"
        mae.(0) mae.(1) mae.(2) rmse
        (emean.(0) -. bmean.(0))
        (emean.(1) -. bmean.(1))
        (emean.(2) -. bmean.(2))
        (ecov -. bcov) (ezone -. bzone) (ebright -. bbright) ]
  in
  List.iter print_endline lines;
  let oc = open_out "build/eevee-compose-car-stats.txt" in
  List.iter (fun l -> output_string oc (l ^ "\n")) lines;
  close_out oc;
  print_endline
    "probe ok: eevee compose car frame executed (Extract+true \
     GLB parts, reflect+bloom stages, GPU film SwiftShader) \
     and compared against bob traced car preview under \
     build/; bob traced sole acceptance, eevee frame in no \
     preview/ledger"
