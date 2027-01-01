(* pc-render welcome driver (OCaml 4.14.1 glue only,
   line R2 2027-01-01).

   Builds crates/hb_pc_render (hb_pc_framework /
   hb_pc_material scene -> hb_pc_graphics lit assembly
   -> hb_pc_spirv lowering -> hb_gpu gate/link ->
   hb_gpu SwiftShader Vulkan draw) through the same
   foreign chain as tools/gpu_build.ml (hb_gpu externs
   need imports/image/link; Rattle --unproved, std
   precompiled via tools/rattle_std.ml), regenerates
   the welcome GLB parts via gen.ml when missing, runs
   the binary with VK_ICD_FILENAMES pinned to
   SwiftShader, then writes the bob-traced side-by-side
   comparison + pixel statistics under build/pc-render/.

   bob traced remains the sole acceptance truth; the
   pc-render frame enters no preview/gallery/ledger.
   Exit: 0 frame + comparison written; 3 BLOCKED
   (cc/libvulkan/SwiftShader ICD missing, or the binary
   reports no device); 1/2 failure, loud.

   Usage: ocaml tools/pc_render_welcome.ml *)
#load "unix.cma";;
#use "rattle_std.ml";;
#use "png_palette.ml";;

let getenv_or k d = try Sys.getenv k with Not_found -> d
let home = getenv_or "HOME" ""
let rattle = getenv_or "RATTLE" (home ^ "/workspace/rattle/rattle")
let lib =
  getenv_or "RATTLE_SRC" (home ^ "/workspace/rattle-src/rattle")
  ^ "/library"
let cc = getenv_or "CC" "cc"
let icd = "/opt/meta-chromium/vk_swiftshader_icd.json"
let libvulkan = "/usr/lib/x86_64-linux-gnu/libvulkan.so.1"
let obj_dir = "build/pc-render-obj"
let out_dir = "build/pc-render"
let welcome_dir = "examples/playcanvas_welcome"
let pc_png = out_dir ^ "/playcanvas_welcome_pc.png"
let pc_noenv_png = out_dir ^ "/playcanvas_welcome_pc_noenv.png"
(* True envAtlas asset (line3): upstream studio atlas from
   the refs clone, ffmpeg-decoded to raw RGBA8 (labelled
   decode, no Python/JS); absent asset = loud failure,
   never a silent compensation-only run. *)
let env_atlas_png =
  getenv_or "PC_ENV_ATLAS"
    (home ^ "/workspace/refs/playcanvas/examples/assets/"
     ^ "cubemaps/studio-env-atlas.png")
let env_atlas_raw = out_dir ^ "/studio-env-atlas.rgba"
let bob_png = "preview/png/playcanvas_welcome.png"
let side_png = out_dir ^ "/playcanvas_welcome_side_by_side.png"
let stats_txt = out_dir ^ "/playcanvas_welcome_stats.txt"

let fail fmt =
  Printf.ksprintf
    (fun msg -> prerr_endline ("pc_render_welcome: " ^ msg); exit 2)
    fmt

let run args =
  Printf.printf "+ %s\n%!" (String.concat " " args);
  let code =
    Sys.command (String.concat " " (List.map Filename.quote args))
  in
  if code <> 0 then
    fail "command failed (exit %d): %s" code (String.concat " " args)

let file_exists p = try ignore (Unix.stat p); true with _ -> false
let mtime p = try (Unix.stat p).Unix.st_mtime with _ -> 0.0

(* name, root, deps; std library crates come from the
   shared precompiled cache (tools/rattle_std.ml). *)
let crates = [
  ("hb_ecs", "crates/hb_ecs/src/lib.rt", ["core"; "std"]);
  ("hb_app", "crates/hb_app/src/lib.rt",
   ["core"; "std"; "hb_ecs"]);
  ("hb_pc_framework", "crates/hb_pc_framework/src/lib.rt",
   ["core"; "std"; "hb_ecs"; "hb_app"]);
  ("hb_pc_material", "crates/hb_pc_material/src/lib.rt",
   ["core"; "std"]);
  ("hb_pc_spirv", "crates/hb_pc_spirv/src/lib.rt",
   ["core"; "std"]);
  ("hb_pc_graphics", "crates/hb_pc_graphics/src/lib.rt",
   ["core"; "std"; "hb_pc_spirv"]);
  ("hb_gpu", "crates/hb_gpu/src/lib.rt",
   ["core"; "std"; "hb_pc_spirv"; "hb_pc_graphics"]);
  ("hb_pc_render", "crates/hb_pc_render/src/main.rt",
   ["core"; "std"; "hb_ecs"; "hb_app"; "hb_pc_framework";
    "hb_pc_material"; "hb_pc_spirv"; "hb_pc_graphics";
    "hb_gpu"]);
]

let is_library name =
  List.exists (fun (n, _) -> n = name) Rattle_std.crates

let artifact name ext =
  if is_library name then Rattle_std.artifact name ext
  else obj_dir ^ "/" ^ name ^ ext

let rec transitive name =
  let deps =
    if is_library name then
      match List.find_opt (fun (n, _) -> n = name) Rattle_std.crates with
      | Some (_, deps) -> deps
      | None -> fail "unknown library crate %s" name
    else
      match List.find_opt (fun (n, _, _) -> n = name) crates with
      | Some (_, _, deps) -> deps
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
       Filename.check_suffix f ".rt"
       && mtime (dir ^ "/" ^ f) > mtime rts)
    entries

let build_crate (name, root, deps) =
  let rti = artifact name ".rti" in
  let rtc = artifact name ".rtc" in
  let rtb = artifact name ".rtb" in
  let rtg = artifact name ".rtg" in
  let rts = artifact name ".rts" in
  let src_dir = Filename.dirname root in
  let stale =
    not (Sys.file_exists rts)
    || mtime root > mtime rts
    || dir_newer src_dir rts
    || List.exists
         (fun d -> mtime (artifact d ".rti") > mtime rts)
         (transitive name)
  in
  if not stale then
    Printf.printf "pc_render_welcome: %s cached\n%!" name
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
          "/usr/lib/libvulkan.so"; "/usr/local/lib/libvulkan.so" ]
      in
      if List.exists Sys.file_exists candidates then "-lvulkan"
      else "-l:libvulkan.so.1"

(* ---- PNG decode (8-bit RGB/RGBA, non-interlaced) ---- *)

let decode_png path =
  let data = Png_palette.read_file path in
  if String.length data < 8
     || String.sub data 0 8 <> "\137PNG\r\n\026\n" then
    fail "%s is not a PNG" path;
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
           fail "%s bit depth %d, want 8" path (Char.code chunk.[8]);
         ctype := Char.code chunk.[9];
         if Char.code chunk.[12] <> 0 then
           fail "%s interlaced, unsupported" path
     | "IDAT" -> Buffer.add_string idat chunk
     | _ -> ());
    pos := !pos + 12 + len
  done;
  let channels =
    match !ctype with
    | 2 -> 3
    | 6 -> 4
    | other -> fail "%s colour type %d, want RGB/RGBA" path other
  in
  let raw = Png_palette.inflate_zlib (Buffer.contents idat) in
  let stride = !w * channels in
  if String.length raw < !h * (stride + 1) then
    fail "%s inflated %d bytes, want %d" path
      (String.length raw) (!h * (stride + 1));
  (* Unfilter into RGB rows. *)
  let out = Bytes.create (!w * !h * 3) in
  let prev = Bytes.make stride '\000' in
  for y = 0 to !h - 1 do
    let filter = Char.code raw.[y * (stride + 1)] in
    let row = Bytes.of_string
        (String.sub raw (y * (stride + 1) + 1) stride) in
    for x = 0 to stride - 1 do
      let a = if x >= channels then Char.code (Bytes.get row (x - channels)) else 0 in
      let b = Char.code (Bytes.get prev x) in
      let c =
        if x >= channels then Char.code (Bytes.get prev (x - channels))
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
              else if pb <= pc then b else c
            in
            (v + pr) land 0xFF
        | other -> fail "%s filter %d" path other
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

let stats name w h rgb =
  let n = w * h in
  let sum = Array.make 3 0.0 in
  let sumsq = Array.make 3 0.0 in
  for i = 0 to n - 1 do
    for ch = 0 to 2 do
      let v = float_of_int (Char.code rgb.[i * 3 + ch]) in
      sum.(ch) <- sum.(ch) +. v;
      sumsq.(ch) <- sumsq.(ch) +. v *. v
    done
  done;
  let mean = Array.map (fun s -> s /. float_of_int n) sum in
  let std =
    Array.mapi
      (fun ch s ->
         sqrt (max 0.0 (s /. float_of_int n -. mean.(ch) *. mean.(ch))))
      sumsq
  in
  let centre =
    let i = ((h / 2) * w + w / 2) * 3 in
    (Char.code rgb.[i], Char.code rgb.[i + 1], Char.code rgb.[i + 2])
  in
  let corner =
    (Char.code rgb.[0], Char.code rgb.[1], Char.code rgb.[2])
  in
  Printf.sprintf
    "%s %dx%d mean_rgb=(%.1f,%.1f,%.1f) std_rgb=(%.1f,%.1f,%.1f) \
     centre=(%d,%d,%d) corner=(%d,%d,%d)"
    name w h mean.(0) mean.(1) mean.(2) std.(0) std.(1) std.(2)
    (let (a, _, _) = centre in a)
    (let (_, b, _) = centre in b)
    (let (_, _, c) = centre in c)
    (let (a, _, _) = corner in a)
    (let (_, b, _) = corner in b)
    (let (_, _, c) = corner in c)

let () =
  if not (file_exists rattle) then
    fail "rattle not found at %s (set $RATTLE)" rattle;
  let cc_ok = Sys.command "command -v cc >/dev/null 2>&1" = 0 in
  Printf.printf "census cc %s libvulkan %s swiftshader_icd %s\n%!"
    (if cc_ok then "present" else "ABSENT")
    (if file_exists libvulkan then libvulkan else "ABSENT")
    (if file_exists icd then icd else "ABSENT");
  if not (cc_ok && file_exists libvulkan && file_exists icd) then begin
    prerr_endline
      "BLOCKED: pc-render needs cc + libvulkan.so.1 + \
       vk_swiftshader_icd.json; no frame produced, bob \
       remains the acceptance path";
    exit 3
  end;
  ignore (Sys.command ("mkdir -p " ^ Filename.quote obj_dir));
  ignore (Sys.command ("mkdir -p " ^ Filename.quote out_dir));
  ignore (Rattle_std.ensure ~rattle ~lib);
  List.iter build_crate crates;
  let objects =
    List.map
      (fun (name, _) -> artifact name ".rts") Rattle_std.crates
    @ List.map (fun (name, _, _) -> artifact name ".rts") crates
  in
  let imports_o = obj_dir ^ "/hb_pc_render.imports.o" in
  let image = obj_dir ^ "/hb_pc_render.image" in
  let binary = obj_dir ^ "/hb_pc_render" in
  run ([ rattle; "imports"; "--crate-name"; "hb_pc_render";
         "--library-crates"; Rattle_std.library_crates;
         "--output"; imports_o ] @ objects);
  run [ cc; imports_o; "-o"; image; vulkan_flag ();
        "-lpthread"; "-ldl"; "-lm" ];
  run ([ rattle; "link"; "--crate-name"; "hb_pc_render";
         "--library-crates"; Rattle_std.library_crates;
         "--output"; binary; "--unproved";
         "--image"; image ] @ objects);
  (* Welcome GLB parts are generated artefacts. *)
  if not (file_exists (welcome_dir ^ "/body.glb")) then begin
    (* gen.ml needs hb_cli (tools/hb_geometry.ml glue). *)
    if Sys.getenv_opt "HB_CLI" = None
       && file_exists "build/hb_cli" then
      Unix.putenv "HB_CLI"
        (Filename.concat (Sys.getcwd ()) "build/hb_cli");
    run [ "sh"; "-c";
          "cd " ^ Filename.quote welcome_dir ^ " && ocaml gen.ml" ]
  end;
  Unix.putenv "VK_ICD_FILENAMES" icd;
  if not (file_exists env_atlas_png) then
    fail "env atlas asset missing: %s (set $PC_ENV_ATLAS)"
      env_atlas_png;
  run [ "ffmpeg"; "-v"; "error"; "-y"; "-i"; env_atlas_png;
        "-f"; "rawvideo"; "-pix_fmt"; "rgba"; env_atlas_raw ];
  let run_pc out extra =
    let code =
      Sys.command
        (String.concat " "
           (List.map Filename.quote
              ([ binary; "--welcome-dir"; welcome_dir;
                 "--out"; out; "--size"; "854x480" ] @ extra)))
    in
    if code = 3 then begin
      prerr_endline
        "BLOCKED: hb_pc_render reports no Vulkan device";
      exit 3
    end;
    if code <> 0 then fail "hb_pc_render exit %d" code
  in
  (* A: true envAtlas upload. B: cleared-neutral A/B. *)
  run_pc pc_png
    [ "--env-atlas-raw"; env_atlas_raw;
      "--env-atlas-size"; "512" ];
  run_pc pc_noenv_png [];
  (* Side-by-side vs bob traced preview + pixel stats. *)
  let (pw, ph, pc) = decode_png pc_png in
  let (bw, bh, bob) = decode_png bob_png in
  if pw <> bw || ph <> bh then
    fail "size mismatch pc %dx%d bob %dx%d" pw ph bw bh;
  let n = pw * ph in
  let mae = Array.make 3 0.0 in
  let mse = ref 0.0 in
  for i = 0 to n - 1 do
    for ch = 0 to 2 do
      let d =
        float_of_int (Char.code pc.[i * 3 + ch])
        -. float_of_int (Char.code bob.[i * 3 + ch])
      in
      mae.(ch) <- mae.(ch) +. abs_float d;
      mse := !mse +. d *. d
    done
  done;
  let mae = Array.map (fun s -> s /. float_of_int n) mae in
  let rmse = sqrt (!mse /. float_of_int (n * 3)) in
  (* Env A/B: true atlas vs cleared-neutral compensation. *)
  let (_, _, noenv) = decode_png pc_noenv_png in
  let ab_mae = Array.make 3 0.0 in
  let ab_changed = ref 0 in
  for i = 0 to n - 1 do
    let changed = ref false in
    for ch = 0 to 2 do
      let d =
        float_of_int (Char.code pc.[i * 3 + ch])
        -. float_of_int (Char.code noenv.[i * 3 + ch])
      in
      ab_mae.(ch) <- ab_mae.(ch) +. abs_float d;
      if d <> 0.0 then changed := true
    done;
    if !changed then incr ab_changed
  done;
  let ab_mae =
    Array.map (fun s -> s /. float_of_int n) ab_mae
  in
  let side = Bytes.create (pw * 2 * ph * 3) in
  for y = 0 to ph - 1 do
    Bytes.blit_string bob (y * pw * 3) side (y * pw * 2 * 3) (pw * 3);
    Bytes.blit_string pc (y * pw * 3) side
      (y * pw * 2 * 3 + pw * 3) (pw * 3)
  done;
  Png_palette.write_png_rgb8 side_png (pw * 2) ph
    (Bytes.to_string side);
  let lines =
    [ "pc-render welcome vs bob traced (854x480)";
      "left=bob traced preview/png/playcanvas_welcome.png \
       right=pc-render (hb_pc_* lit -> SPIR-V -> hb_gpu \
       SwiftShader draw)";
      stats "bob" bw bh bob;
      stats "pc " pw ph pc;
      stats "pc-noenv" pw ph noenv;
      Printf.sprintf
        "env A/B true-atlas vs cleared-neutral: changed \
         %d/%d px (%.1f%%) mae_rgb=(%.2f,%.2f,%.2f)"
        !ab_changed n
        (float_of_int !ab_changed *. 100.0 /. float_of_int n)
        ab_mae.(0) ab_mae.(1) ab_mae.(2);
      Printf.sprintf
        "diff mae_rgb=(%.2f,%.2f,%.2f) rmse=%.2f (byte units; \
         different renderer/lighting model, not a similarity \
         score)"
        mae.(0) mae.(1) mae.(2) rmse ]
  in
  List.iter print_endline lines;
  let oc = open_out stats_txt in
  List.iter (fun l -> output_string oc (l ^ "\n")) lines;
  close_out oc;
  Printf.printf "pc_render_welcome ok: %s + %s + %s\n%!"
    pc_png side_png stats_txt
