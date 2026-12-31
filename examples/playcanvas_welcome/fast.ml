(* fast.ml -- PlayCanvas welcome fast (no ray tracing) scene
   pack driver. Chain, all fail-loud, OCaml glue only:
     1. tools/build.ml hb_cli + tools/gpu_build.ml probe
        (Rattle --unproved, precompiled std .rti cache reused)
     2. examples_rattle/build_example.ml playcanvas_welcome:
        main.rt HumanApp ECS Startup spawns, Extract system
        writes the project, equivalence vs committed
        playcanvas_welcome.humanoc, gen.ml GLBs staged
     3. this file lowers the Extract project to a static
        fast project (below), hb_cli gpu-scene-export writes
        the humanoc-gpu-scene/2 package beside the GLBs
     4. hb_gpu_probe --scene-package draws it on the Vulkan
        device found (SwiftShader ICD via VK_ICD_FILENAMES
        when the caller sets it; no ICD = BLOCKED exit 3,
        never a bob fallback)
     5. quantified comparison vs the bob traced preview
        (preview/png/playcanvas_welcome.png, spp4): global
        mean/p50/p90, dark/bright fractions, wall bands
        (top-left teal wall, top-right dark wall), floor
        band, orange-body mask. fast frame is diagnostic
        only: never preview/, gallery, ledger or verify;
        bob traced stays sole acceptance truth.
   2D UI: none (user 2026-12-31, 3D only).

   Static lowering (producer gpu-scene/2 has no rig/clip,
   clearcoat, emissive or texture face yet -- it refuses
   those loudly, so the fast pack states its approximations
   here instead of silently dropping them):
   - clip turn baked at frame 0 (yaw -18deg, the preview
     frame): boned parts lose the bone, gain
     transform=<part>;rot=0,0,-18; rig/clip lines removed.
     Hop/squash/blink stay blocked (no channel anywhere).
   - body gradient texture -> mean gradient albedo
     (0.969,0.533,0.220) x body_gain; clearcoat dropped,
     roughness kept. Vertex-gradient return is residual.
   - emissive logo/sparkle/softbox panels -> albedo x
     panel_gain/logo_gain (no emissive face in package);
     the area lights at the same pose stay, so panels are
     lit diffuse, not glowing. Emissive face is residual.
   - area light non-square panels -> square side
     sqrt(w*h) (Extract size is one extent; consumer
     area->omni approximation registered in FAST_PIPELINE).
   - floor is the PlayCanvas gloss form (metallic 0,
     roughness 0.07 = gloss 0.93) so the planar
     reflection composite in the fast main frame takes
     the dielectric Fresnel path; floor_gain only dims
     the diffuse albedo under it. The floor declares
     useSkybox=false (main.rt spawn_mat_override_env):
     planar is its specular path, scene env IBL
     (ambient+specular) is gated off for this material
     only, ending the env+planar double-count.
   - env intensity is the stated 0.25 (PlayCanvas
     skyboxIntensity) carried by the package itself
     (main.rt set_environment -> environment=studio:0.25
     -> exporter env group -> consumer, no flag); the
     env_intensity knob defaults to -1 (no override)
     and only passes --env-intensity for A/B sweeps.
     Unstated would default to 1, 4x the stated value,
     but env is not the darkness root cause (raw pack
     env 1 still mean 28.5 vs bob 70.4, FAST.md).
   - exposure/background/fog/light power knobs calibrate
     wall brightness distribution to bob mean/p50/p90.
     Root cause of the black raw pack: welcome lights
     are bob-unit area power (70/42) while the package
     present trim 0.087 (-3.52 stops, calibrated on
     physical-unit volumetric_fog) attenuates again,
     and the emissive panels/logo have no package
     face. Env studio v2 (line3) then lifted the same
     pack to mean 92.11 vs traced 70.40 (env specular
     on the gloss floor + brighter map; env0 control
     mean 65.47, floor main luma 72.95 -> 24.98), so
     line4 recalibrated: planar strength 2.0 -> 1.0
     physical Fresnel (planar_floor.rt), compensation
     retired: light_gain 16 / exposure 0.135 / fog 1.8 /
     bg_color_gain 8.3 / body_gain 1.0, fill sun 0
     (env v2 is the fill now). Mean 70.44 vs 70.40.
     Line3 useSkybox pass then gated the floor out of
     the env (mean 70.55 -> 42.77 at those knobs, floor
     band 50.47 -> 26.03: env specular was carrying
     the floor), decoupling floor from wall/orange;
     recalibrated exposure 0.85 / light_gain 19 /
     bg_color_gain 9.5 / body_gain 0.85: mean 67.07,
     wallL 98.36 (was 67.90), floor 40.78 (was 50.47),
     orange/teal on traced; residuals in FAST.md.
     Sweeps and before/after numbers are in FAST.md.
   Knob defaults below are the calibrated values; override
   with --knob name=value for sweeps. Residuals and the
   measured numbers live in FAST.md beside this file.

   Run (repo root):
     VK_ICD_FILENAMES=/opt/meta-chromium/vk_swiftshader_icd.json \
       ocaml examples/playcanvas_welcome/fast.ml [--out DIR]
         [--knob name=value]... [--skip-build] *)
#load "unix.cma";;

let fail fmt =
  Printf.ksprintf
    (fun m -> prerr_endline ("welcome_fast: " ^ m); exit 1) fmt

let file_exists p = try ignore (Unix.stat p); true with _ -> false

let read_lines path =
  let ic = open_in path in
  let rec loop acc =
    match input_line ic with
    | line -> loop (line :: acc)
    | exception End_of_file -> close_in ic; List.rev acc
  in loop []

let write_text path text =
  let oc = open_out path in
  output_string oc text; close_out oc

let rec mkdir_p dir =
  if dir = "" || dir = "." || file_exists dir then ()
  else begin mkdir_p (Filename.dirname dir); Unix.mkdir dir 0o755 end

let copy_file src dst =
  let ic = open_in_bin src and oc = open_out_bin dst in
  let buf = Bytes.create 65536 in
  let rec loop () =
    let n = input ic buf 0 (Bytes.length buf) in
    if n > 0 then begin output oc buf 0 n; loop () end
  in loop (); close_in ic; close_out oc

(* Run argv (no shell), inherit stdout/stderr; fail loud. *)
let run argv =
  Printf.printf "+ %s\n%!" (String.concat " " argv);
  match Unix.fork () with
  | 0 ->
    (try Unix.execvp (List.hd argv) (Array.of_list argv)
     with _ -> exit 127)
  | pid ->
    let (_, status) = Unix.waitpid [] pid in
    let code = match status with
      | Unix.WEXITED c -> c
      | Unix.WSIGNALED s -> 128 + s
      | Unix.WSTOPPED s -> 128 + s in
    if code <> 0 then
      fail "command failed (exit %d): %s" code
        (String.concat " " argv)

(* Run argv with stdin from [input] file, cwd [cwd]. *)
let run_stdin ~cwd ~input argv =
  Printf.printf "+ (cd %s) %s < %s\n%!" cwd
    (String.concat " " argv) input;
  match Unix.fork () with
  | 0 ->
    (try
       Unix.chdir cwd;
       let fd = Unix.openfile input [ Unix.O_RDONLY ] 0 in
       Unix.dup2 fd Unix.stdin; Unix.close fd;
       Unix.execvp (List.hd argv) (Array.of_list argv)
     with _ -> exit 127)
  | pid ->
    let (_, status) = Unix.waitpid [] pid in
    let code = match status with
      | Unix.WEXITED c -> c
      | Unix.WSIGNALED s -> 128 + s
      | Unix.WSTOPPED s -> 128 + s in
    if code <> 0 then
      fail "command failed (exit %d): %s" code
        (String.concat " " argv)

(* ---- calibration knobs (defaults = calibrated, FAST.md) ---- *)
let knobs = Hashtbl.create 16
let knob name default =
  try Hashtbl.find knobs name with Not_found -> default
let () =
  List.iter (fun (k, v) -> Hashtbl.replace knobs k v)
    [ ("exposure", 0.85); ("bg_gain", 1.0);
      ("fog_gain", 1.8); ("bg_color_gain", 9.5);
      ("light_gain", 19.0); ("body_gain", 0.85);
      ("panel_gain", 1.0); ("logo_gain", 1.0);
      ("floor_gain", 0.05); ("floor_metallic", 0.0);
      ("floor_roughness", 0.07); ("yaw", -18.0);
      ("env_intensity", -1.0);
      ("fill_power", 0.0); ("logo_nudge", 0.004) ]

let fmt x =
  let s = Printf.sprintf "%.6f" x in
  let rec trim s =
    if s.[String.length s - 1] = '0' then
      trim (String.sub s 0 (String.length s - 1)) else s in
  let s = trim s in
  if s.[String.length s - 1] = '.' then s ^ "0" else s

let split c s =
  let rec loop i acc =
    match String.index_from_opt s i c with
    | None -> List.rev (String.sub s i (String.length s - i) :: acc)
    | Some j -> loop (j + 1) (String.sub s i (j - i) :: acc)
  in loop 0 []

let parse_rgb s =
  match List.map float_of_string (split ',' s) with
  | [ r; g; b ] -> (r, g, b)
  | _ -> fail "bad rgb %s" s

let rgb_str (r, g, b) =
  Printf.sprintf "%s,%s,%s" (fmt r) (fmt g) (fmt b)

let scale_rgb gain (r, g, b) = (r *. gain, g *. gain, b *. gain)

let starts prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

(* Lower one Extract project line; None = drop. Boned part
   names collected for transform= bake lines. *)
let boned = ref []

let lower_line line =
  if starts "#" line || line = "" then None
  else if starts "rig=" line then Some "rig=none"
  else if starts "bone=" line
          || starts "clip=" line || starts "clipdecl=" line
          || starts "clippose=" line || starts "texture=" line
  then None
  else if starts "exposure=" line then
    Some ("exposure=" ^ fmt (knob "exposure" 0.25))
  else if starts "fog=" line then
    let v = float_of_string (String.sub line 4 (String.length line - 4)) in
    Some ("fog=" ^ fmt (v *. knob "fog_gain" 1.0))
  else if starts "background=" line then
    (match split ':' (String.sub line 11 (String.length line - 11)) with
     | [ rgb; strength ] ->
       Some ("background="
             ^ rgb_str (scale_rgb (knob "bg_color_gain" 1.0)
                          (parse_rgb rgb)) ^ ":"
             ^ fmt (float_of_string strength *. knob "bg_gain" 1.0))
     | _ -> fail "bad background line %s" line)
  else if starts "light=area:" line then
    (match split ':' line with
     | [ kind; at; look; rgb; power; size ] ->
       (match List.map float_of_string (split ',' size) with
        | [ w; h ] ->
          let side = sqrt (w *. h) in
          Some (String.concat ":"
                  [ kind; at; look; rgb;
                    fmt (float_of_string power
                         *. knob "light_gain" 1.0);
                    fmt side ^ "," ^ fmt side ])
        | _ -> fail "bad area size %s" line)
     | _ -> fail "bad area light line %s" line)
  else if starts "part=" line then
    (match split ':' line with
     | [ name; file; preset; rgb ] ->
       let name = String.sub name 5 (String.length name - 5) in
       let rgb = parse_rgb rgb in
       let rgb =
         if name = "body" then
           scale_rgb (knob "body_gain" 1.0) (0.969, 0.533, 0.220)
         else if starts "softbox" name then
           scale_rgb (knob "panel_gain" 1.0) rgb
         else if starts "logo" name || starts "sparkle" name then
           scale_rgb (knob "logo_gain" 1.0) rgb
         else if name = "floor" then
           scale_rgb (knob "floor_gain" 1.0) rgb
         else rgb in
       Some (Printf.sprintf "part=%s:%s:%s:%s" name file preset
               (rgb_str rgb))
     | [ name; file; preset; rgb; bone ] ->
       if bone <> "cube" then fail "unknown bone %s" line;
       let name = String.sub name 5 (String.length name - 5) in
       boned := name :: !boned;
       let rgb = parse_rgb rgb in
       let rgb =
         if name = "body" then
           scale_rgb (knob "body_gain" 1.0) (0.969, 0.533, 0.220)
         else if starts "logo" name || starts "sparkle" name then
           scale_rgb (knob "logo_gain" 1.0) rgb
         else rgb in
       Some (Printf.sprintf "part=%s:%s:%s:%s" name file preset
               (rgb_str rgb))
     | _ -> fail "bad part line %s" line)
  else if starts "mat=" line then
    (match split ';' line with
     | head :: channels ->
       let name = String.sub head 4 (String.length head - 4) in
       let keep = List.filter_map (fun ch ->
         match split '=' ch with
         | [ "clearcoat"; _ ] | [ "emissive"; _ ]
         | [ "emission"; _ ] -> None
         | [ "metallic"; _ ] when name = "floor" ->
           Some ("metallic=" ^ fmt (knob "floor_metallic" 0.9))
         | [ "roughness"; _ ] when name = "floor" ->
           Some ("roughness=" ^ fmt (knob "floor_roughness" 0.06))
         | [ ("metallic" | "roughness" | "useSkybox"); _ ] -> Some ch
         | _ -> fail "unhandled mat channel %s in %s" ch line)
         channels in
       (match keep with
        | [] -> None
        | _ -> Some (String.concat ";" (head :: keep)))
     | [] -> fail "bad mat line %s" line)
  else Some line

(* ---- PPM stats (P6, maxval 255) ---- *)
let read_ppm path =
  let ic = open_in_bin path in
  let data = really_input_string ic (in_channel_length ic) in
  close_in ic;
  let pos = ref 0 in
  let token () =
    while !pos < String.length data
          && (data.[!pos] = ' ' || data.[!pos] = '\n'
              || data.[!pos] = '\r' || data.[!pos] = '\t'
              || data.[!pos] = '#') do
      if data.[!pos] = '#' then
        while !pos < String.length data && data.[!pos] <> '\n' do
          incr pos done
      else incr pos
    done;
    let start = !pos in
    while !pos < String.length data
          && not (List.mem data.[!pos] [ ' '; '\n'; '\r'; '\t' ]) do
      incr pos
    done;
    String.sub data start (!pos - start) in
  if token () <> "P6" then fail "%s is not P6 PPM" path;
  let w = int_of_string (token ()) in
  let h = int_of_string (token ()) in
  if int_of_string (token ()) <> 255 then fail "%s maxval" path;
  incr pos; (* single whitespace after maxval *)
  if String.length data - !pos < w * h * 3 then
    fail "%s truncated" path;
  (w, h, data, !pos)

type stats = {
  mean : float; p50 : float; p90 : float;
  dark16 : float; bright200 : float;
  wall_l : float; wall_r : float; floor_band : float;
  orange_mean : float; orange_frac : float;
  orange_rgb : float * float * float;
  teal_mean : float; teal_frac : float;
}

let stats_of (w, h, data, off) =
  let lum = Array.make (w * h) 0.0 in
  let sum = ref 0.0 and dark = ref 0 and bright = ref 0 in
  let band_sum = Array.make 4 0.0 and band_n = Array.make 4 0 in
  let orange_sum = ref 0.0 and orange_n = ref 0 in
  let orange_r = ref 0.0 and orange_g = ref 0.0
  and orange_b = ref 0.0 in
  let teal_sum = ref 0.0 and teal_n = ref 0 in
  for y = 0 to h - 1 do
    for x = 0 to w - 1 do
      let i = off + (y * w + x) * 3 in
      let r = float_of_int (Char.code data.[i]) in
      let g = float_of_int (Char.code data.[i + 1]) in
      let b = float_of_int (Char.code data.[i + 2]) in
      let yv = 0.2126 *. r +. 0.7152 *. g +. 0.0722 *. b in
      lum.(y * w + x) <- yv;
      sum := !sum +. yv;
      if yv < 16.0 then incr dark;
      if yv > 200.0 then incr bright;
      let band =
        if y < h / 4 then (if x < w / 3 then 0 else if x > 2 * w / 3 then 1 else -1)
        else if y > 7 * h / 10 then 2 else -1 in
      if band >= 0 then begin
        band_sum.(band) <- band_sum.(band) +. yv;
        band_n.(band) <- band_n.(band) + 1
      end;
      if r > 150.0 && g > 60.0 && g < 210.0 && b < 130.0 then begin
        orange_sum := !orange_sum +. yv; incr orange_n;
        orange_r := !orange_r +. r;
        orange_g := !orange_g +. g;
        orange_b := !orange_b +. b
      end;
      if g > 90.0 && b > 90.0 && r < g -. 20.0 then begin
        teal_sum := !teal_sum +. yv; incr teal_n
      end
    done
  done;
  let sorted = Array.copy lum in
  Array.sort compare sorted;
  let n = float_of_int (w * h) in
  let pct p = sorted.(min (w * h - 1) (int_of_float (p *. n))) in
  let band i =
    if band_n.(i) = 0 then 0.0
    else band_sum.(i) /. float_of_int band_n.(i) in
  { mean = !sum /. n; p50 = pct 0.5; p90 = pct 0.9;
    dark16 = float_of_int !dark /. n;
    bright200 = float_of_int !bright /. n;
    wall_l = band 0; wall_r = band 1; floor_band = band 2;
    orange_mean = (if !orange_n = 0 then 0.0
                   else !orange_sum /. float_of_int !orange_n);
    orange_frac = float_of_int !orange_n /. n;
    orange_rgb =
      (let d = float_of_int (max 1 !orange_n) in
       (!orange_r /. d, !orange_g /. d, !orange_b /. d));
    teal_mean = (if !teal_n = 0 then 0.0
                 else !teal_sum /. float_of_int !teal_n);
    teal_frac = float_of_int !teal_n /. n }

let print_stats label s =
  Printf.printf
    "%s mean=%.2f p50=%.1f p90=%.1f dark<16=%.3f bright>200=%.3f \
     wallL=%.2f wallR=%.2f floor=%.2f orange=%.1f/%.3f \
     rgb=(%.0f,%.0f,%.0f) teal=%.1f/%.3f\n%!"
    label s.mean s.p50 s.p90 s.dark16 s.bright200 s.wall_l
    s.wall_r s.floor_band s.orange_mean s.orange_frac
    (let (r, _, _) = s.orange_rgb in r)
    (let (_, g, _) = s.orange_rgb in g)
    (let (_, _, b) = s.orange_rgb in b)
    s.teal_mean s.teal_frac

let () =
  let out_dir = ref "build/fast/playcanvas_welcome" in
  let skip_build = ref false in
  let args = Array.to_list Sys.argv |> List.tl in
  let rec parse = function
    | [] -> ()
    | "--out" :: d :: rest -> out_dir := d; parse rest
    | "--skip-build" :: rest -> skip_build := true; parse rest
    | "--knob" :: kv :: rest ->
      (match split '=' kv with
       | [ k; v ] -> Hashtbl.replace knobs k (float_of_string v)
       | _ -> fail "bad --knob %s" kv);
      parse rest
    | other :: _ -> fail "unknown argument %s" other
  in parse args;
  if not (file_exists "examples/playcanvas_welcome/main.rt") then
    fail "run from repo root";
  if not !skip_build then begin
    run [ "ocaml"; "tools/build.ml"; "hb_cli"; "build/hb_cli" ];
    run [ "ocaml"; "tools/gpu_build.ml" ];
    run [ "ocaml"; "examples_rattle/build_example.ml";
          "playcanvas_welcome"; "--hb-cli"; "build/hb_cli" ]
  end;
  let staged = "build/examples_rattle/playcanvas_welcome" in
  let extracted = staged ^ "/playcanvas_welcome.humanoc" in
  if not (file_exists extracted) then
    fail "no Extract project %s (build first)" extracted;
  mkdir_p !out_dir;
  boned := [];
  let lowered =
    List.filter_map lower_line (read_lines extracted) in
  (* logo a/b chevron prisms share a coplanar front face
     where they overlap; bob traced resolves it, fast depth
     ties (reversed-order readback differed in 5-6 bytes).
     Nudge each b mark 2mm along its outward normal (yaw
     applied, package translation is post-rotation). *)
  let yaw_rad = knob "yaw" (-18.0) *. acos (-1.0) /. 180.0 in
  let nudge name =
    let normal =
      match name with
      | "logo_rb" -> Some (1.0, 0.0, 0.0)
      | "logo_lb" -> Some (-1.0, 0.0, 0.0)
      | "logo_bb" -> Some (0.0, 1.0, 0.0)
      | "logo_tb" -> Some (0.0, 0.0, 1.0)
      (* cheek ellipsoids intersect the body skin; the
         intersection ring depth-ties in fast (dropping
         cheeks made reversed order byte-identical) *)
      | "cheek_l" | "cheek_r" | "eye_l" | "eye_r"
      | "sparkle_l" | "sparkle_r" -> Some (0.0, -1.0, 0.0)
      | _ -> None in
    match normal with
    | None -> ""
    | Some (x, y, z) ->
      let d = knob "logo_nudge" 0.004 in
      let rx = x *. cos yaw_rad -. y *. sin yaw_rad in
      let ry = x *. sin yaw_rad +. y *. cos yaw_rad in
      Printf.sprintf ";pos=%s,%s,%s" (fmt (d *. rx))
        (fmt (d *. ry)) (fmt (d *. z)) in
  let bake =
    List.rev !boned
    |> List.map (fun name ->
         Printf.sprintf "transform=%s;rot=0,0,%s%s" name
           (fmt (knob "yaw" (-18.0))) (nudge name)) in
  let header =
    [ "# playcanvas_welcome FAST static pack: main.rt ECS \
       Extract lowered by fast.ml (clip yaw baked frame 0, \
       gradient->mean albedo, emissive->albedo, area square, \
       floor/exposure calibrated vs bob traced; FAST.md). \
       Diagnostic only, bob traced sole acceptance." ] in
  (* env-atlas IBL compensation: traced scene fills with a
     front area light, but fast area->point atten + facing
     leaves floor/wall unlit (shader header registers area
     ~4x underlit); a dim teal sun from the left softbox
     direction stands in for the env atlas in fast only. *)
  let fill =
    let p = knob "fill_power" 0.0 in
    if p <= 0.0 then []
    else [ Printf.sprintf "light=sun:0.75,-0.56,-0.36:0.75,1,0.95:%s"
             (fmt p) ] in
  let fast_project = !out_dir ^ "/fast.humanoc" in
  write_text fast_project
    (String.concat "\n" (header @ lowered @ fill @ bake) ^ "\n");
  (* GLBs beside the package *)
  Array.iter (fun f ->
    if Filename.check_suffix f ".glb" then
      copy_file (staged ^ "/" ^ f) (!out_dir ^ "/" ^ f))
    (Sys.readdir staged);
  let scene = !out_dir ^ "/scene.json" in
  let abs_out =
    if Filename.is_relative !out_dir
    then Filename.concat (Sys.getcwd ()) !out_dir else !out_dir in
  run_stdin ~cwd:!out_dir ~input:"fast.humanoc"
    [ Filename.concat (Sys.getcwd ()) "build/hb_cli";
      "gpu-scene-export"; "--out"; abs_out ^ "/scene.json";
      "--size"; "854x480" ];
  let fast_ppm = !out_dir ^ "/fast.ppm" in
  let env_override =
    let v = knob "env_intensity" (-1.0) in
    if v < 0.0 then [] else [ "--env-intensity"; fmt v ] in
  run ([ "build/hb_gpu_probe"; "--scene-package"; scene ]
       @ env_override
       @ [ "--size"; "854x480"; "--out"; fast_ppm ]);
  (* bob traced preview -> PPM for the same ruler *)
  let bob_ppm = !out_dir ^ "/bob_traced.ppm" in
  run [ "ffmpeg"; "-v"; "error"; "-y"; "-i";
        "preview/png/playcanvas_welcome.png"; bob_ppm ];
  let bob = stats_of (read_ppm bob_ppm) in
  let fast = stats_of (read_ppm fast_ppm) in
  print_stats "bob traced spp4 :" bob;
  print_stats "fast gpu-scene  :" fast;
  Printf.printf
    "delta fast-bob  : mean=%+.2f p50=%+.1f p90=%+.1f \
     wallL=%+.2f wallR=%+.2f floor=%+.2f orange=%+.1f \
     teal=%+.1f\n%!"
    (fast.mean -. bob.mean) (fast.p50 -. bob.p50)
    (fast.p90 -. bob.p90) (fast.wall_l -. bob.wall_l)
    (fast.wall_r -. bob.wall_r)
    (fast.floor_band -. bob.floor_band)
    (fast.orange_mean -. bob.orange_mean)
    (fast.teal_mean -. bob.teal_mean);
  Printf.printf
    "welcome_fast ok: package %s frame %s (diagnostic only, \
     bob traced sole acceptance, fast never preview/ledger)\n%!"
    scene fast_ppm
