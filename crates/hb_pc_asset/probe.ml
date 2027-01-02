(* hb_pc_asset standalone selftest driver (OCaml 4.14.1).
   Compiles src/main.rt with rattle --unproved against the
   precompiled std (tools/build.ml std ensures the cache;
   user rule 2026-12-31: std precompiled once, called as
   .rti roots), runs it, and asserts the printed check
   count is present and non-trivial. Usage from repo root:
     ocaml crates/hb_pc_asset/probe.ml
   Env: RATTLE as in tools/build.ml. *)
let getenv_or k d = try Sys.getenv k with Not_found -> d
let home = getenv_or "HOME" ""
let rattle = getenv_or "RATTLE" (home ^ "/workspace/rattle/rattle")
let crate = "crates/hb_pc_asset"
let std_cache = getenv_or "RATTLE_STD_CACHE" "build/rattle-std"

let run args =
  Printf.printf "+ %s\n%!" (String.concat " " args);
  Sys.command (String.concat " " (List.map Filename.quote args))

let () =
  let code = run [ "ocaml"; "tools/build.ml"; "std" ] in
  if code <> 0 then begin
    prerr_endline "probe: precompiled std ensure failed";
    exit code
  end;
  let out_bin = Filename.temp_file "hb_pc_asset_selftest" "" in
  let out_txt = Filename.temp_file "hb_pc_asset_selftest" ".txt" in
  let stdlib_specs =
    [ "core=" ^ std_cache ^ "/core.rti";
      "os=" ^ std_cache ^ "/os.rti,core";
      "global=" ^ std_cache ^ "/global.rti,core";
      "access=" ^ std_cache ^ "/access.rti,core,os";
      "alloc=" ^ std_cache ^ "/alloc.rti,core,global";
      "heap=" ^ std_cache ^ "/heap.rti,core,access,os";
      "std=" ^ std_cache ^ "/std.rti,core,access,alloc,global,heap,os" ]
  in
  let args =
    [ rattle; "build"; "--crate-name"; "hb_pc_asset_selftest";
      "--output"; out_bin; "--unproved";
      "--library-crates"; "core,os,global,access,alloc,heap,std" ]
    @ stdlib_specs
    @ [ "hb_pc_asset_selftest=" ^ crate ^ "/src/main.rt,core,std" ]
  in
  let code = run args in
  if code <> 0 then begin
    prerr_endline "probe: rattle compile failed";
    exit code
  end;
  let code =
    Sys.command (Filename.quote out_bin ^ " > " ^ Filename.quote out_txt)
  in
  let ic = open_in out_txt in
  let output = really_input_string ic (in_channel_length ic) in
  close_in ic;
  print_string output;
  if code <> 0 then begin
    prerr_endline "probe: selftest binary failed";
    exit code
  end;
  (* Parse "selftest hb_pc_asset: <n>" and require a real
     probe count, not a stub. *)
  let prefix = "selftest hb_pc_asset: " in
  let lp = String.length prefix in
  let n =
    if String.length output > lp && String.sub output 0 lp = prefix then
      int_of_string_opt
        (String.trim (String.sub output lp (String.length output - lp)))
    else None
  in
  match n with
  | Some count when count >= 100 ->
      Printf.printf "probe ok: hb_pc_asset selftest %d checks\n%!" count
  | _ ->
      prerr_endline "probe: selftest count missing or below 100";
      exit 1
