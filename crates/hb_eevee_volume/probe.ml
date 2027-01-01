(* hb_eevee_volume probe driver (OCaml 4.14.1).
   Compiles the Rattle crate standalone with --unproved
   against the precompiled std (.rti roots via
   tools/rattle_std.ml, user rule 2026-12-31), runs
   selftest + probe lines, asserts numbers against analytic
   oracles computed here independently. Usage from repo root:
     ocaml -I tools crates/hb_eevee_volume/probe.ml
   Env: RATTLE, RATTLE_SRC as in tools/build.ml. *)
#use "rattle_std.ml";;

let getenv_or k d = try Sys.getenv k with Not_found -> d
let home = getenv_or "HOME" ""
let rattle = getenv_or "RATTLE" (home ^ "/workspace/rattle/rattle")
let src = getenv_or "RATTLE_SRC" (home ^ "/workspace/rattle-src/rattle")
let lib = src ^ "/library"
let crate = "crates/hb_eevee_volume"

let failures = ref 0
let check name ok detail =
  Printf.printf "%s %s %s\n%!" (if ok then "ok  " else "FAIL") name detail;
  if not ok then incr failures

let near a b tol = abs_float (a -. b) <= tol

let read_file path =
  let ic = open_in path in
  let n = in_channel_length ic in
  let s = really_input_string ic n in
  close_in ic; s

let count_lines path =
  let s = read_file path in
  let n = ref 0 in
  String.iter (fun c -> if c = '\n' then incr n) s;
  !n

let () =
  let out_bin = Filename.temp_file "hb_eevee_volume_probe" "" in
  let out_txt = Filename.temp_file "hb_eevee_volume_probe" ".txt" in
  let stdlib_specs = Rattle_std.specs ~rattle ~lib in
  let args =
    [ rattle; "build"; "--crate-name"; "hb_eevee_volume_probe";
      "--output"; out_bin; "--unproved";
      "--library-crates"; Rattle_std.library_crates ]
    @ stdlib_specs
    @ [ "hb_eevee_volume_probe=" ^ crate ^ "/src/main.rt,core,std" ]
  in
  Printf.printf "+ %s\n%!" (String.concat " " args);
  let code =
    Sys.command (String.concat " " (List.map Filename.quote args))
  in
  if code <> 0 then begin
    prerr_endline "probe: rattle compile failed";
    exit code
  end;
  let code =
    Sys.command
      (Filename.quote out_bin ^ " > " ^ Filename.quote out_txt)
  in
  let output = read_file out_txt in
  print_string output;
  if code <> 0 then begin
    prerr_endline "probe: selftest/probe binary failed";
    exit code
  end;
  let value key =
    let needle = key ^ "=" in
    let lh = String.length output and ln = String.length needle in
    let rec find i =
      if i + ln > lh then failwith ("missing probe key " ^ key)
      else if String.sub output i ln = needle then i + ln
      else find (i + 1)
    in
    let start = find 0 in
    let stop = ref start in
    while
      !stop < lh
      && (let c = output.[!stop] in
          (c >= '0' && c <= '9') || c = '.' || c = '-' || c = 'e')
    do
      incr stop
    done;
    float_of_string (String.sub output start (!stop - start))
  in
  (* Grid: ceil(854/8)=107, ceil(480/8)=60, z=64 *)
  check "tex 107x60x64"
    (value "tex_x" = 107. && value "tex_y" = 60. && value "tex_z" = 64.)
    "";
  check "froxel_count = 107*60*64"
    (value "froxel_count" = float_of_int (107 * 60 * 64)) "";
  check "plan_bytes > 0" (value "plan_bytes" > 0.)
    (Printf.sprintf "%.0f bytes" (value "plan_bytes"));
  (* Depth mapping endpoints exact *)
  check "view_z t0 = -0.1" (near (value "view_z_t0") (-0.1) 1e-3)
    (Printf.sprintf "got %.6f" (value "view_z_t0"));
  check "view_z t1 = -100" (near (value "view_z_t1") (-100.) 0.05)
    (Printf.sprintf "got %.6f" (value "view_z_t1"));
  check "view_z mid between, nearer than linear mid -50.05"
    (value "view_z_mid" < -0.1 && value "view_z_mid" > -50.05)
    (Printf.sprintf "got %.4f" (value "view_z_mid"));
  check "slice thickness grows (exponential distribution)"
    (value "thickness_last" > value "thickness_first" *. 2.)
    (Printf.sprintf "first %.6f last %.4f"
       (value "thickness_first") (value "thickness_last"));
  (* Uniform integration vs closed form, D = 99.9, sigma .06 *)
  let t_want = exp (-0.06 *. 99.9) in
  let l_want = 0.5 *. (1. -. t_want) in
  check "uniform T = exp(-sigma*D)"
    (near (value "uniform_t") t_want 1e-3)
    (Printf.sprintf "got %.6f want %.6f" (value "uniform_t") t_want);
  check "uniform L = 0.5*(1-T)"
    (near (value "uniform_l") l_want 1e-3)
    (Printf.sprintf "got %.6f want %.6f" (value "uniform_l") l_want);
  check "occupancy span 64" (value "occupancy_span64" = 64.) "";
  (* House rules inside the new crate *)
  let files =
    [ "src/lib.rt"; "src/main.rt"; "src/grid.rt"; "src/depth.rt";
      "src/properties.rt"; "src/occupancy.rt"; "src/integration.rt";
      "src/module.rt"; "src/probe.rt"; "src/selftest.rt"; "probe.ml" ]
  in
  List.iter
    (fun f ->
      let n = count_lines (crate ^ "/" ^ f) in
      check ("<=1000 lines " ^ f) (n <= 1000) (Printf.sprintf "%d" n))
    files;
  if !failures > 0 then begin
    Printf.printf "probe FAILED: %d failures\n" !failures;
    exit 1
  end;
  print_endline "probe ok: all numeric checks passed"
