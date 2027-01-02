(* hb_pc_extras probe driver (OCaml 4.14.1): compile standalone
   with rattle --unproved against the precompiled std
   (tools/rattle_std.ml, user rule 2026-12-31), run selftest.
   Usage from repo root: ocaml -I tools crates/hb_pc_extras/probe.ml *)
#use "rattle_std.ml";;
let getenv_or k d = try Sys.getenv k with Not_found -> d
let home = getenv_or "HOME" ""
let rattle = getenv_or "RATTLE" (home ^ "/workspace/rattle/rattle")
let lib = getenv_or "RATTLE_SRC" (home ^ "/workspace/rattle-src/rattle")
          ^ "/library"
let () =
  let out_bin = Filename.temp_file "hb_pc_extras_probe" "" in
  let args =
    [ rattle; "build"; "--crate-name"; "hb_pc_extras_probe";
      "--output"; out_bin; "--unproved";
      "--library-crates"; Rattle_std.library_crates ]
    @ Rattle_std.specs ~rattle ~lib
    @ [ "hb_pc_extras_probe=crates/hb_pc_extras/src/main.rt,core,std" ]
  in
  Printf.printf "+ %s\n%!" (String.concat " " args);
  let code =
    Sys.command (String.concat " " (List.map Filename.quote args))
  in
  if code <> 0 then exit code;
  let code = Sys.command (Filename.quote out_bin) in
  if code <> 0 then exit code;
  print_endline "probe ok: hb_pc_extras selftest passed"
