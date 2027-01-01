(* hb_eevee_post CPU exec demo driver (OCaml 4.14.1):
   compile standalone with rattle --unproved against the
   precompiled std (tools/rattle_std.ml, user rule
   2026-12-31), run the synthetic-scene exec demo
   (DOF gather/scatter, TAA reprojection/clamp, GTAO-style
   AO) writing PPMs + pixel statistics.
   Usage from repo root:
     ocaml -I tools crates/hb_eevee_post/exec.ml [out_dir]
   Default out_dir build/eevee-post-exec (gitignored). *)
#use "rattle_std.ml";;
let getenv_or k d = try Sys.getenv k with Not_found -> d
let home = getenv_or "HOME" ""
let rattle = getenv_or "RATTLE" (home ^ "/workspace/rattle/rattle")
let lib = getenv_or "RATTLE_SRC" (home ^ "/workspace/rattle-src/rattle")
          ^ "/library"
let () =
  let out_dir =
    if Array.length Sys.argv > 1 then Sys.argv.(1)
    else "build/eevee-post-exec"
  in
  let out_bin = Filename.temp_file "hb_eevee_post_exec" "" in
  let args =
    [ rattle; "build"; "--crate-name"; "hb_eevee_post_probe";
      "--output"; out_bin; "--unproved";
      "--library-crates"; Rattle_std.library_crates ]
    @ Rattle_std.specs ~rattle ~lib
    @ [ "hb_eevee_post_probe=crates/hb_eevee_post/src/main.rt,core,std" ]
  in
  Printf.printf "+ %s\n%!" (String.concat " " args);
  let code =
    Sys.command (String.concat " " (List.map Filename.quote args))
  in
  if code <> 0 then exit code;
  let code =
    Sys.command
      (Filename.quote out_bin ^ " exec " ^ Filename.quote out_dir)
  in
  if code <> 0 then exit code;
  Printf.printf "exec ok: hb_eevee_post CPU exec demo -> %s\n" out_dir
