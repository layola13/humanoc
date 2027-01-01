(* Build + run the hb_eevee_deferred mini deferred executor.
   OCaml 4.14.1 glue; Rattle --unproved; std precompiled .rti
   reuse via tools/rattle_std.ml (user rule 2026-12-31).
   Run from repo root:
     ocaml -I tools crates/hb_eevee_deferred/build_exec.ml [out_dir]
   Compiles src/main.rt -> build/eevee_deferred_exec, runs its
   selftest, then `exec <out_dir>` (default build) writing
   eevee_deferred{,_albedo,_normal,_depth}.ppm there.
   bob traced stays sole acceptance; these PPMs are CPU
   reference evidence only, never preview/ledger. *)
#use "rattle_std.ml";;
let getenv_or k d = try Sys.getenv k with Not_found -> d
let home = getenv_or "HOME" ""
let rattle = getenv_or "RATTLE" (home ^ "/workspace/rattle/rattle")
let src = getenv_or "RATTLE_SRC" (home ^ "/workspace/rattle-src/rattle")
let lib = src ^ "/library"

let run args =
  Printf.printf "+ %s\n%!" (String.concat " " args);
  let code = Sys.command (String.concat " " (List.map Filename.quote args)) in
  if code <> 0 then begin
    prerr_endline (Printf.sprintf "build_exec: failed (exit %d)" code);
    exit code
  end

let () =
  let out_dir =
    match List.tl (Array.to_list Sys.argv) with
    | [] -> "build"
    | [ d ] -> d
    | _ ->
        prerr_endline "usage: ocaml crates/hb_eevee_deferred/build_exec.ml [out_dir]";
        exit 2
  in
  let stdlib_specs = Rattle_std.specs ~rattle ~lib in
  ignore (Sys.command "mkdir -p build");
  run
    ([ rattle; "build"; "--crate-name"; "hb_eevee_deferred_exec";
       "--output"; "build/eevee_deferred_exec"; "--unproved";
       "--library-crates"; "core,os,global,access,alloc,heap,std" ]
     @ stdlib_specs
     @ [ "hb_eevee_deferred_exec=crates/hb_eevee_deferred/src/main.rt,core,std" ]);
  run [ "build/eevee_deferred_exec" ];
  run [ "build/eevee_deferred_exec"; "exec"; out_dir ]
