(* Build + run one Rattle flagship example end to end.
   Helper language: OCaml 4.14.1 (AGENTS.md); Rattle std has no
   subprocess API, so this script is pure process/file glue and
   every semantic decision stays in Rattle (hb_example_host
   Extract, hb_plugins_bob parse/pipe_writer, hb_cli verify).

   Usage (from repo root):
     ocaml examples_rattle/build_example.ml <name> [--render] [--selftest]
       [--size WxH] [--frames N] [--fps F] [--bob PATH]
       [--hb-cli PATH] [--out DIR] [--no-fast] [--spp N]
   --no-fast/--spp are for examples whose registered render is
   the full path tracer (depth_of_field: --fast draws no lens
   blur and verify fail-closes); default stays --fast.
   The committed project is examples/<name>/<name>.humanoc when
   present, else the sole *.humanoc in the directory (the ecs_*
   examples drop the ecs_ prefix: ecs_callbacks/callbacks.humanoc);
   zero or several candidates fail loudly. gen.ml runs with
   $HB_CLI set to the resolved hb_cli (absolute), so geometry
   glue (tools/geometry.ml) spawns the same binary the render
   verify uses, never a stale ../../build/hb_cli guess.
   Video parameters are validated here, before any compile, and
   passed through to tools/humanoc.ml render, which spawns bob
   eval with --size/--frames/--fps and verify-checks its output.
   Defaults: 854x480, 150 frames, 30 fps (480p 5 s). Giving any
   of --size/--frames/--fps implies --render. The unified entry
   `ocaml tools/humanoc.ml example <name> ...` compiles the Bevy
   framework (hb_cli) and bob first, then delegates here.
   <name> is an examples/<name>/ directory holding main.rt +
   gen.ml + <name>.humanoc (flagships: 3d_scene, cornell,
   bloom_3d). Steps, each fail-loud with the child's output:
     1. rattle build --unproved the example crate (deps hb_ecs,
        hb_app, hb_plugins_bob, hb_example_host; the two
        PlayCanvas demos playcanvas_welcome / playcanvas_car /
        playcanvas_volumetric_fog_shafts /
        playcanvas_anti_aliasing / playcanvas_taa /
        playcanvas_volumetric_fog /
        playcanvas_volumetric_fog_local_lights / playcanvas_ink_outline /
        playcanvas_auto_exposure / playcanvas_lens_flare /
        playcanvas_custom_compose_shader /
        playcanvas_depth_of_field / playcanvas_hdr /
        playcanvas_post_processing /
        playcanvas_ocean_assault / playcanvas_dynamic_sky /
        playcanvas_ambient_occlusion additionally link
        the seven hb_pc_* crates, same specs
        as tools/build.ml, so their main.rt can truly call the
        PlayCanvas framework/material/asset/post/renderer
        surface -- docs/PC_DEMOS.md G0) to
        build/examples_rattle/<name>/<name>
     2. run it: HumanApp Startup spawns ECS entities, Extract
        system writes build/examples_rattle/<name>/<name>.humanoc
        and mount.pipe
     3. equivalence: extracted non-comment lines must equal the
        committed examples/<name>/<name>.humanoc non-comment lines
        in order (migration proof; comment headers differ by
        design). Comparison is verbatim except numeric field
        tokens, which compare by exact decimal value, so the
        extractor's 0.84 / 1 match a committed 0.840 / 1.000
        while a real value change (0.841) still fails; digits
        inside identifiers (sky_band_00, bevy-skybox/1) are not
        numeric tokens and stay verbatim.
     4. (cd examples/<name> && ocaml gen.ml) regenerates GLB parts;
        copy them beside the extracted project (generated meshes
        stay in build/ and the gitignored example dir, never
        committed)
     5. --render: ocaml tools/humanoc.ml render the EXTRACTED
        project (not the committed one) with the validated
        --size/--frames/--fps video parameters to <name>.gif;
        the driver's verify ok line is the bob evidence.
        --selftest runs the host negative probes.
   Env: RATTLE / RATTLE_SRC as in tools/build.ml. The Rattle
   std is the shared precompiled cache (tools/rattle_std.ml),
   never recompiled per example. *)
#directory "tools";;
#use "rattle_std.ml";;

let getenv_or k d = try Sys.getenv k with Not_found -> d
let home = getenv_or "HOME" ""
let rattle = getenv_or "RATTLE" (home ^ "/workspace/rattle/rattle")
let src = getenv_or "RATTLE_SRC" (home ^ "/workspace/rattle-src/rattle")
let lib = src ^ "/library"

let fail fmt =
  Printf.ksprintf
    (fun msg -> prerr_endline ("build_example: " ^ msg); exit 1)
    fmt

let run argv =
  Printf.printf "+ %s\n%!" (String.concat " " argv);
  let code = Sys.command (String.concat " " (List.map Filename.quote argv)) in
  if code <> 0 then fail "command failed (%d): %s" code (String.concat " " argv)

let run_in dir argv =
  Printf.printf "+ (cd %s && %s)\n%!" dir (String.concat " " argv);
  let cmd =
    "cd " ^ Filename.quote dir ^ " && "
    ^ String.concat " " (List.map Filename.quote argv)
  in
  let code = Sys.command cmd in
  if code <> 0 then fail "command failed (%d) in %s" code dir

(* run_in with extra environment assignments (HB_CLI for gen.ml). *)
let run_in_env dir env argv =
  Printf.printf "+ (cd %s && %s %s)\n%!" dir
    (String.concat " "
       (List.map (fun (k, v) -> k ^ "=" ^ v) env))
    (String.concat " " argv);
  let cmd =
    "cd " ^ Filename.quote dir ^ " && "
    ^ String.concat " "
        (List.map
           (fun (k, v) -> k ^ "=" ^ Filename.quote v)
           env)
    ^ " " ^ String.concat " " (List.map Filename.quote argv)
  in
  let code = Sys.command cmd in
  if code <> 0 then fail "command failed (%d) in %s" code dir

let absolute path =
  if Filename.is_relative path then
    Filename.concat (Sys.getcwd ()) path
  else path

let read_lines path =
  let ic = open_in path in
  let rec loop acc =
    match input_line ic with
    | line -> loop (line :: acc)
    | exception End_of_file -> close_in ic; List.rev acc
  in
  loop []

let semantic_lines path =
  read_lines path
  |> List.map String.trim
  |> List.filter (fun l -> l <> "" && l.[0] <> '#')

(* Equivalence comparison: a line is split into verbatim text
   segments and numeric field tokens. A numeric token is a
   decimal literal ([+-]?digits[.digits] / [+-]?.digits, with
   optional exponent) standing as a whole field: preceded by
   start-of-line or one of =:,;([ and followed by end-of-line
   or one of ,:;)] -- the .humanoc field separators. Anything
   else (digits glued to identifier characters, '/', '-',
   '.', e.g. sky_band_00, patch_c0_r00.glb, bevy-skybox/1,
   1.2.3) is verbatim text, never normalized, so renaming a
   part or bumping a version still fails equivalence.
   Numeric tokens compare by exact decimal value, computed on
   the digit string (no float rounding: distinct values never
   merge): 0.840 = 0.84, 1.000 = 1, -0 = 0, 1e2 = 100, while
   0.841 <> 0.84. Canonical form is sign + significant digits
   (leading/trailing zeros stripped) + decimal exponent. *)
type segment = Text of string | Num of string

let is_digit c = c >= '0' && c <= '9'

let canonical_number tok =
  let n = String.length tok in
  let neg, start =
    if n > 0 && tok.[0] = '-' then (true, 1)
    else if n > 0 && tok.[0] = '+' then (false, 1)
    else (false, 0)
  in
  let epos = ref n in
  for i = start to n - 1 do
    if (tok.[i] = 'e' || tok.[i] = 'E') && !epos = n then epos := i
  done;
  let mantissa = String.sub tok start (!epos - start) in
  let exp10 =
    if !epos = n then 0
    else int_of_string (String.sub tok (!epos + 1) (n - !epos - 1))
  in
  let int_part, frac_part =
    match String.index_opt mantissa '.' with
    | Some d ->
        ( String.sub mantissa 0 d,
          String.sub mantissa (d + 1) (String.length mantissa - d - 1) )
    | None -> (mantissa, "")
  in
  let digits = int_part ^ frac_part in
  let exp10 = exp10 - String.length frac_part in
  let lo = ref 0 and hi = ref (String.length digits) in
  while !lo < !hi && digits.[!lo] = '0' do incr lo done;
  if !lo = !hi then "0"
  else begin
    while digits.[!hi - 1] = '0' do decr hi done;
    let exp10 = exp10 + (String.length digits - !hi) in
    (if neg then "-" else "")
    ^ String.sub digits !lo (!hi - !lo)
    ^ "e" ^ string_of_int exp10
  end

(* If a numeric field token starts at [i], return its end index
   (exclusive). The caller guarantees the preceding character
   is a field separator (or start-of-line); here the token
   itself and its following character are validated. An
   exponent with more than 9 digits is left verbatim rather
   than overflowing int_of_string. *)
let numeric_token_end line i =
  let n = String.length line in
  let j = ref i in
  if !j < n && (line.[!j] = '+' || line.[!j] = '-') then incr j;
  let int_digits = ref 0 in
  while !j < n && is_digit line.[!j] do incr j; incr int_digits done;
  let frac_digits = ref 0 in
  if !j < n && line.[!j] = '.' then begin
    let k = ref (!j + 1) in
    while !k < n && is_digit line.[!k] do incr k; incr frac_digits done;
    (* "5." is a number; a bare "." or "5.glb" is not. *)
    if !frac_digits > 0 || !int_digits > 0 then j := !k
  end;
  if !int_digits = 0 && !frac_digits = 0 then None
  else begin
    if !j < n && (line.[!j] = 'e' || line.[!j] = 'E') then begin
      let k = ref (!j + 1) in
      if !k < n && (line.[!k] = '+' || line.[!k] = '-') then incr k;
      let exp_digits = ref 0 in
      while !k < n && is_digit line.[!k] do
        incr k; incr exp_digits
      done;
      if !exp_digits > 0 && !exp_digits <= 9 then j := !k
    end;
    let followed_ok =
      !j = n
      || (match line.[!j] with
          | ',' | ':' | ';' | ')' | ']' | ' ' | '\t' -> true
          | _ -> false)
    in
    if followed_ok then Some !j else None
  end

let segmentize line =
  let n = String.length line in
  let text = Buffer.create n in
  let segments = ref [] in
  let flush () =
    if Buffer.length text > 0 then begin
      segments := Text (Buffer.contents text) :: !segments;
      Buffer.clear text
    end
  in
  let rec loop i =
    if i < n then begin
      let preceded_ok =
        i = 0
        || (match line.[i - 1] with
            | '=' | ':' | ',' | ';' | '(' | '[' | ' ' | '\t' -> true
            | _ -> false)
      in
      match
        if preceded_ok then numeric_token_end line i else None
      with
      | Some j ->
          flush ();
          segments :=
            Num (canonical_number (String.sub line i (j - i)))
            :: !segments;
          loop j
      | None ->
          Buffer.add_char text line.[i];
          loop (i + 1)
    end
  in
  loop 0;
  flush ();
  List.rev !segments

let line_equiv a b = a = b || segmentize a = segmentize b

let copy_file src dst =
  let ic = open_in_bin src and oc = open_out_bin dst in
  let chunk = Bytes.create 8192 in
  let rec loop () =
    let n = input ic chunk 0 (Bytes.length chunk) in
    if n > 0 then begin output oc chunk 0 n; loop () end
  in
  loop (); close_in ic; close_out oc

(* Video parameter validation mirrors tools/humanoc.ml render
   (same bob limits), but runs before compiling anything so a
   bad size/frame count fails loud and fast, never mid-render.
   An example render is a video: --frames must be > 1. *)
let parse_bounded what lo hi v =
  let n =
    try int_of_string v
    with _ -> fail "%s must be a positive integer: %s" what v
  in
  if n < lo || n > hi then
    fail "%s out of bob limits (%d..%d): %s" what lo hi v;
  n

let parse_size v =
  match String.split_on_char 'x' v with
  | [ w; h ] ->
      let w = parse_bounded "--size" 1 100000 w in
      let h = parse_bounded "--size" 1 100000 h in
      if w * h > 8192 * 4096 then
        fail "--size out of bob limits (total <= 8192x4096): %s" v;
      (w, h)
  | _ -> fail "--size must be WxH: %s" v

let () =
  let args = Array.to_list Sys.argv |> List.tl in
  let render = ref false in
  let selftest = ref false in
  let size = ref (854, 480) in
  let frames = ref 150 in
  let fps = ref 30 in
  let bob = ref None in
  let hb_cli = ref None in
  let out = ref None in
  let fast = ref true in
  let spp = ref None in
  let name = ref None in
  let set_once what slot v =
    match !slot with
    | Some _ -> fail "duplicate flag: %s" what
    | None -> slot := Some v
  in
  let rec parse = function
    | [] -> ()
    | "--render" :: rest -> render := true; parse rest
    | "--selftest" :: rest -> selftest := true; parse rest
    | "--size" :: v :: rest -> size := parse_size v; render := true; parse rest
    | "--frames" :: v :: rest ->
        frames := parse_bounded "--frames" 2 10000 v;
        render := true; parse rest
    | "--fps" :: v :: rest ->
        fps := parse_bounded "--fps" 1 1000 v; render := true; parse rest
    | "--bob" :: v :: rest -> set_once "--bob" bob v; parse rest
    | "--hb-cli" :: v :: rest -> set_once "--hb-cli" hb_cli v; parse rest
    | "--out" :: v :: rest -> set_once "--out" out v; parse rest
    | "--no-fast" :: rest -> fast := false; render := true; parse rest
    | "--spp" :: v :: rest ->
        spp := Some (parse_bounded "--spp" 1 65536 v);
        fast := false; render := true; parse rest
    | [ ("--size" | "--frames" | "--fps" | "--bob" | "--hb-cli"
         | "--out" | "--spp") as f ] ->
        fail "flag needs a value: %s" f
    | arg :: rest ->
        if String.length arg > 0 && arg.[0] = '-' then
          fail "unknown flag: %s" arg;
        set_once "example name" name arg; parse rest
  in
  parse args;
  let render = !render and selftest = !selftest in
  let name =
    match !name with
    | Some n -> n
    | None ->
        fail "usage: ocaml examples_rattle/build_example.ml <name>               [--render] [--selftest] [--size WxH] [--frames N]               [--fps F] [--bob PATH] [--hb-cli PATH] [--out DIR]"
  in
  (* Plain directory name only: no path traversal into the chain. *)
  let ok_char c =
    (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9')
    || c = '_' || c = '-'
  in
  if name = "" || not (String.for_all ok_char name) then
    fail "example name must be a plain [a-z0-9_-] name: %s" name;
  let example_dir = Filename.concat "examples" name in
  let main_rt = Filename.concat example_dir "main.rt" in
  if not (Sys.file_exists main_rt) then
    fail "%s not found (run from repo root; flagship examples only)" main_rt;
  (* Committed project: <name>.humanoc, else the sole *.humanoc
     in the directory (ecs_callbacks/callbacks.humanoc shape). *)
  let committed =
    let named = Filename.concat example_dir (name ^ ".humanoc") in
    if Sys.file_exists named then named
    else
      let candidates =
        Sys.readdir example_dir |> Array.to_list
        |> List.filter (fun f -> Filename.check_suffix f ".humanoc")
        |> List.sort String.compare
      in
      match candidates with
      | [ only ] -> Filename.concat example_dir only
      | [] -> fail "no .humanoc project in %s" example_dir
      | many ->
          fail "several .humanoc projects in %s (%s); name one %s.humanoc"
            example_dir (String.concat ", " many) name
  in
  let out_dir = Filename.concat "build/examples_rattle" name in
  run [ "mkdir"; "-p"; out_dir ];
  let binary = Filename.concat out_dir name in
  (* crate names must be identifiers: 3d_scene -> ex_3d_scene *)
  let crate = "ex_" ^ name in
  (* 1. Rattle build, proofs skipped, serial = low concurrency.
     PlayCanvas demos only: link the seven hb_pc_* crates
     (specs mirror tools/build.ml; hb_pc_framework alone rides
     hb_ecs/hb_app, the rest are core/std). Other examples keep
     the lean graph so the 290-example render matrix does not
     recompile the PlayCanvas surface per example. *)
  let pc_example =
    name = "playcanvas_welcome" || name = "playcanvas_car"
    || name = "playcanvas_volumetric_fog_shafts"
    || name = "playcanvas_anti_aliasing"
    || name = "playcanvas_taa"
    || name = "playcanvas_volumetric_fog"
    || name = "playcanvas_volumetric_fog_local_lights"
    || name = "playcanvas_ink_outline"
    || name = "playcanvas_auto_exposure"
    || name = "playcanvas_lens_flare"
    || name = "playcanvas_custom_compose_shader"
    || name = "playcanvas_depth_of_field"
    || name = "playcanvas_hdr"
    || name = "playcanvas_post_processing"
    || name = "playcanvas_ocean_assault"
    || name = "playcanvas_dynamic_sky"
    || name = "playcanvas_ambient_occlusion"
  in
  let pc_specs =
    if pc_example then
      [ "hb_pc_core=crates/hb_pc_core/src/lib.rt,core,std";
        "hb_pc_spirv=crates/hb_pc_spirv/src/lib.rt,core,std";
        "hb_pc_graphics=crates/hb_pc_graphics/src/lib.rt,core,std,hb_pc_spirv";
        "hb_pc_material=crates/hb_pc_material/src/lib.rt,core,std";
        "hb_pc_renderer=crates/hb_pc_renderer/src/lib.rt,core,std";
        "hb_pc_framework=crates/hb_pc_framework/src/lib.rt,core,std,hb_ecs,hb_app";
        "hb_pc_asset=crates/hb_pc_asset/src/lib.rt,core,std";
        "hb_pc_post=crates/hb_pc_post/src/lib.rt,core,std" ]
    else []
  in
  let pc_deps =
    if pc_example then
      ",hb_pc_core,hb_pc_graphics,hb_pc_material,hb_pc_renderer,\
       hb_pc_framework,hb_pc_asset,hb_pc_post,hb_pc_spirv"
    else ""
  in
  run
    ([ rattle; "build"; "--crate-name"; crate; "--output"; binary;
       "--unproved";
       "--library-crates"; Rattle_std.library_crates ]
    @ Rattle_std.specs ~rattle ~lib
    @ [
       "hb_ecs=crates/hb_ecs/src/lib.rt,core,std";
       "hb_app=crates/hb_app/src/lib.rt,core,std,hb_ecs";
       "hb_plugins_bob=crates/hb_plugins_bob/src/lib.rt,core,std";
       "hb_example_host=examples_rattle/hb_example_host/src/lib.rt,core,std,hb_ecs,hb_app,hb_plugins_bob" ]
    @ pc_specs
    @ [ crate ^ "=" ^ main_rt
        ^ ",core,std,hb_ecs,hb_app,hb_example_host" ^ pc_deps ]);
  if selftest then run [ binary; "--selftest" ];
  (* 2. Run the example: Startup spawn -> Extract system. *)
  let extracted = Filename.concat out_dir (name ^ ".humanoc") in
  let pipe = Filename.concat out_dir "mount.pipe" in
  run [ binary; "--out"; extracted; "--pipe"; pipe ];
  (* 3. Equivalence against the committed project (verbatim
     except numeric field tokens, by exact decimal value). *)
  let want = semantic_lines committed in
  let got = semantic_lines extracted in
  let equivalent =
    List.length want = List.length got
    && List.for_all2 line_equiv want got
  in
  if not equivalent then begin
    let rec diff i a b =
      match a, b with
      | [], [] -> ()
      | x :: _, [] -> Printf.eprintf "  line %d: committed only: %s\n" i x
      | [], y :: _ -> Printf.eprintf "  line %d: extracted only: %s\n" i y
      | x :: xs, y :: ys ->
          if not (line_equiv x y) then
            Printf.eprintf "  line %d:\n    committed: %s\n    extracted: %s\n" i x y;
          diff (i + 1) xs ys
    in
    diff 1 want got;
    fail "extracted project differs from %s (see above)" committed
  end;
  Printf.printf
    "equivalence ok: %s extracted == committed %s (%d semantic lines)\n%!"
    name committed (List.length got);
  (* 4. Regenerate GLB parts and stage them beside the extract.
     gen.ml geometry glue spawns $HB_CLI (tools/geometry.ml):
     hand it the same hb_cli the render verify will use --
     the explicit --hb-cli, else build/hb_cli when present. *)
  let gen_env =
    match !hb_cli with
    | Some p -> [ ("HB_CLI", absolute p) ]
    | None ->
        if Sys.file_exists "build/hb_cli" then
          [ ("HB_CLI", absolute "build/hb_cli") ]
        else []
  in
  run_in_env example_dir gen_env [ "ocaml"; "gen.ml" ];
  let staged = ref 0 in
  let staged_assets = ref 0 in
  (* Stage recursively, preserving relative paths: asset= lines
     may name subdirectory files (pan_orbit_camera_* stage
     textures/AppC7_baseColor.jpeg, the PlaneEngine baseColor
     sidecar; top-level-only staging left it behind and the
     render died "asset source file not found", Action
     run 213 four pan_orbit fails, line8 batch6). *)
  let rec stage_dir rel =
    Array.iter
      (fun f ->
        let rel_f = if rel = "" then f else Filename.concat rel f in
        let src = Filename.concat example_dir rel_f in
        if Sys.is_directory src then stage_dir rel_f
        else if
          Filename.check_suffix f ".glb" || Filename.check_suffix f ".gltf"
          || Filename.check_suffix f ".bin"
        then begin
          (* Loose glTF parts (preset=gltf) stage with their .bin
             buffer; texture pictures stage below as assets. *)
          let dst = Filename.concat out_dir rel_f in
          ignore (Sys.command ("mkdir -p " ^ Filename.quote (Filename.dirname dst)));
          copy_file src dst;
          incr staged
        end
        else if
          Filename.check_suffix f ".png" || Filename.check_suffix f ".hdr"
          || Filename.check_suffix f ".jpeg"
          || Filename.check_suffix f ".jpg"
        then begin
          (* texture= picture assets (gen.ml-generated or pinned-
             fetched, never committed) stage beside the extract
             like GLB parts, or the render's #hb-asset manifest
             cannot find them. bob reads JPEG pictures (CMYK
             excepted, bob/docs/FAQ.md); .ktx2 has no bob surface
             and is deliberately not staged (blocked, registered
             in docs/ASSET_AUDIT.md). *)
          let dst = Filename.concat out_dir rel_f in
          ignore (Sys.command ("mkdir -p " ^ Filename.quote (Filename.dirname dst)));
          copy_file src dst;
          incr staged_assets
        end)
      (Sys.readdir (Filename.concat example_dir rel))
  in
  stage_dir "";
  Printf.printf "staged %d GLB parts + %d texture assets beside %s\n%!"
    !staged !staged_assets extracted;
  (* 5. Real bob render of the extracted project, 480p 5 s. *)
  if render then begin
    let render_dir =
      match !out with
      | Some d -> d
      | None -> Filename.concat "build/examples_rattle_render" name
    in
    let w, h = !size in
    Printf.printf
      "video params: --size %dx%d --frames %d --fps %d (%.2fs) -> bob eval\n%!"
      w h !frames !fps
      (float_of_int !frames /. float_of_int !fps);
    run
      ([ "ocaml"; "tools/humanoc.ml"; "render";
         "--project"; extracted;
         "--out"; render_dir ]
       @ (if !fast then [ "--fast" ] else [])
       @ (match !spp with
          | Some n -> [ "--spp"; string_of_int n ]
          | None -> [])
       @ [ "--size"; Printf.sprintf "%dx%d" w h;
           "--frames"; string_of_int !frames;
           "--fps"; string_of_int !fps;
           "--render"; name ^ ".gif" ]
       @ (match !bob with Some p -> [ "--bob"; p ] | None -> [])
       @ (match !hb_cli with Some p -> [ "--hb-cli"; p ] | None -> []));
    Printf.printf "render ok: %s/%s.gif (bob verify line above)\n%!"
      render_dir name
  end
