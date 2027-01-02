(* Precompiled Rattle standard library, shared by every build
   driver (tools/build.ml, tools/gpu_build.ml,
   examples_rattle/build_example.ml). Helper language:
   OCaml 4.14.1 (AGENTS.md).

   User rule (2026-12-31): the Rattle std is precompiled
   independently and called as-is; do not recompile it on
   every build. `rattle build` accepts an already-built
   crate by pointing its ROOT at the .rti beside its other
   files (.rtc codegen interface, .rtb bodies, .rtg generic
   exports, .rts dev object -- the layout bazel/rules.bzl
   _compile produces; build links the .rts beside the .rti).
   Measured on this machine: hello crate 1.69s with std
   source vs 0.05s against the precompiled std.

   Cache: build/rattle-std/ (override $RATTLE_STD_CACHE),
   keyed by a content fingerprint of the compiler binary
   plus every .rt source of the seven library crates.
   Stamp mismatch or a missing artifact re-precompiles into
   a pid-unique sibling directory and renames into place,
   stamp last, so concurrent lines never read a half-built
   cache (same inputs, same artifacts; last rename wins).
   $RATTLE_STD_PRECOMPILE=0 forces the old source specs
   (debugging / negative probe), loudly. *)
#load "unix.cma";;

module Rattle_std = struct
  (* name, deps (dependencies first) -- the library graph
     every driver used to spell out as source specs. *)
  let crates = [
    ("core", []);
    ("os", ["core"]);
    ("global", ["core"]);
    ("access", ["core"; "os"]);
    ("alloc", ["core"; "global"]);
    ("heap", ["core"; "access"; "os"]);
    ("std", ["core"; "access"; "alloc"; "global"; "heap"; "os"]);
  ]

  let library_crates =
    String.concat "," (List.map fst crates)

  let getenv_or k d = try Sys.getenv k with Not_found -> d

  let cache_dir () =
    getenv_or "RATTLE_STD_CACHE" "build/rattle-std"

  let artifact name ext = cache_dir () ^ "/" ^ name ^ ext

  let fail fmt =
    Printf.ksprintf
      (fun msg -> prerr_endline ("rattle_std: " ^ msg); exit 2)
      fmt

  let run args =
    Printf.printf "+ %s\n%!" (String.concat " " args);
    let code =
      Sys.command (String.concat " " (List.map Filename.quote args))
    in
    if code <> 0 then
      fail "command failed (exit %d): %s" code
        (String.concat " " args)

  (* Transitive deps, dependencies first, for export lists. *)
  let rec transitive name =
    let deps =
      match List.find_opt (fun (n, _) -> n = name) crates with
      | Some (_, deps) -> deps
      | None -> fail "unknown library crate %s" name
    in
    let below = List.concat_map (fun d -> transitive d @ [d]) deps in
    List.fold_left
      (fun acc d -> if List.mem d acc then acc else acc @ [d])
      [] below

  let rec collect_rt dir acc =
    let entries =
      try Sys.readdir dir |> Array.to_list |> List.sort String.compare
      with _ -> []
    in
    List.fold_left
      (fun acc e ->
         let p = dir ^ "/" ^ e in
         if (try Sys.is_directory p with _ -> false) then
           collect_rt p acc
         else if Filename.check_suffix e ".rt" then p :: acc
         else acc)
      acc entries

  (* Content fingerprint: compiler binary + every library
     .rt source. Any change re-precompiles; nothing is
     trusted on mtime alone. *)
  let fingerprint ~rattle ~lib =
    let files =
      rattle
      :: List.concat_map
           (fun (name, _) -> collect_rt (lib ^ "/" ^ name ^ "/src") [])
           crates
    in
    let ctx = Digest.string "" in
    let acc =
      List.fold_left
        (fun acc f ->
           Digest.string (acc ^ f ^ Digest.to_hex (Digest.file f)))
        (Digest.to_hex ctx) files
    in
    acc

  let artifacts_present dir =
    List.for_all
      (fun (name, _) ->
         List.for_all
           (fun ext -> Sys.file_exists (dir ^ "/" ^ name ^ ext))
           [".rti"; ".rtc"; ".rtb"; ".rtg"; ".rts"])
      crates

  let read_stamp dir =
    try
      let ic = open_in (dir ^ "/stamp.txt") in
      let s = input_line ic in
      close_in ic; Some s
    with _ -> None

  let precompile ~rattle ~lib ~dir =
    ignore (Sys.command ("mkdir -p " ^ Filename.quote dir));
    List.iter
      (fun (name, deps) ->
         let root = lib ^ "/" ^ name ^ "/src/lib.rt" in
         let dep_args =
           List.concat_map
             (fun d -> [ "--interface"; dir ^ "/" ^ d ^ ".rti";
                         "--codegen-interface"; dir ^ "/" ^ d ^ ".rtc" ])
             deps
         in
         let step s extra =
           run ([ rattle; s; "--crate-name"; name;
                  "--library-crates"; library_crates ] @ extra)
         in
         step "interface"
           ([ "--output"; dir ^ "/" ^ name ^ ".rti";
              "--codegen-output"; dir ^ "/" ^ name ^ ".rtc" ]
            @ dep_args @ [ root ]);
         step "bodies"
           ([ "--output"; dir ^ "/" ^ name ^ ".rtb";
              "--export-output"; dir ^ "/" ^ name ^ ".rtg" ]
            @ dep_args @ [ root ]);
         step "object"
           ([ "--output"; dir ^ "/" ^ name ^ ".rts";
              dir ^ "/" ^ name ^ ".rtb" ]
            @ List.map (fun d -> dir ^ "/" ^ d ^ ".rtg")
                (transitive name)))
      crates

  (* Ensure the cache matches the current compiler + std
     sources; returns the cache directory. *)
  let ensure ~rattle ~lib =
    if not (Sys.file_exists rattle) then
      fail "rattle not found at %s (set $RATTLE)" rattle;
    let dir = cache_dir () in
    let fp = fingerprint ~rattle ~lib in
    if artifacts_present dir && read_stamp dir = Some fp then begin
      Printf.printf "rattle_std: precompiled std cached (%s)\n%!" dir;
      dir
    end else begin
      Printf.printf
        "rattle_std: precompiling std once -> %s\n%!" dir;
      let tmp =
        Printf.sprintf "%s.tmp-%d" dir (Unix.getpid ())
      in
      precompile ~rattle ~lib ~dir:tmp;
      ignore (Sys.command ("mkdir -p " ^ Filename.quote dir));
      List.iter
        (fun (name, _) ->
           List.iter
             (fun ext ->
                Sys.rename (tmp ^ "/" ^ name ^ ext)
                  (dir ^ "/" ^ name ^ ext))
             [".rti"; ".rtc"; ".rtb"; ".rtg"; ".rts"])
        crates;
      let oc = open_out (dir ^ "/stamp.txt") in
      output_string oc (fp ^ "\n");
      close_out oc;
      ignore (Sys.command ("rmdir " ^ Filename.quote tmp));
      dir
    end

  (* NAME=ROOT[,DEPS] specs for `rattle build`: precompiled
     .rti roots, or std sources when precompilation is
     explicitly disabled. *)
  let specs ~rattle ~lib =
    if getenv_or "RATTLE_STD_PRECOMPILE" "1" = "0" then begin
      prerr_endline
        "rattle_std: RATTLE_STD_PRECOMPILE=0, compiling std \
         from source (slow path)";
      List.map
        (fun (name, deps) ->
           name ^ "=" ^ lib ^ "/" ^ name ^ "/src/lib.rt"
           ^ (match deps with
              | [] -> "" | _ -> "," ^ String.concat "," deps))
        crates
    end else
      let dir = ensure ~rattle ~lib in
      List.map
        (fun (name, deps) ->
           name ^ "=" ^ dir ^ "/" ^ name ^ ".rti"
           ^ (match deps with
              | [] -> "" | _ -> "," ^ String.concat "," deps))
        crates
end
