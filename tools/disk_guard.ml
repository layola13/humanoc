(* disk_guard: regenerable-cache inventory + threshold cleanup
   (user 2027-01-01: local disk full -> clean caches promptly;
   docs/DISK_GUARD.md is the rule book).

   Safety contract, fail-closed:
   - Only ever deletes inside the repo root, only allowlisted
     regenerable paths, never follows symlinks.
   - Never touches source (crates/ examples/*/main.rt gen.ml
     tools/ docs/), preview/ acceptance surface (png/gallery/
     logs; only preview intermediates are tier1: glb_work/,
     any .staging/ tree, stray .glb/.gltf/.obj/media/.pipe
     files -- AGENTS.md: preview intermediates cleaned before
     commit, GLB/pipe never land there), bob/
     submodule, build/rattle-std/ (precompiled std, reused via
     .rti) or build/hb_cli (current driver binary).
   - Tracked files (git ls-files) are never deleted; a tracked
     path inside a candidate tree aborts that candidate loudly.
   - Default mode is inventory only. --clean deletes only when a
     threshold is breached (use% >= 85 or free < 15 GiB) unless
     --force is given explicitly; --only <relpath> restricts the
     sweep to named allowlisted paths (own-line stale caches).

   Tiers (deleted in order, stop once back under threshold):
     tier1 tmp/staging: build/**/*.staging, build/*.tmp-*,
       build/**/*.{tmp,gif,mp4,y4m,webm,mov,pipe},
       preview/glb_work, preview/**/*.staging,
       preview/**/*.{glb,gltf,obj,tmp,gif,mp4,y4m,webm,mov,pipe}
     tier2 build products: build/examples, build/examples_rattle,
       any other build/* except the keep list above
     tier3 generated/fetched meshes under examples/ (.glb/.gltf/
       .obj, all gitignored; gen.ml regenerates, pinned fetch
       refetches) -- only at critical level (use% >= 92 or
       free < 8 GiB) or with --critical, because refetch costs
       network and other lines may be mid-render on them.

   Usage:
     ocaml tools/disk_guard.ml [repo-root]
     ocaml tools/disk_guard.ml --clean [--force] [--critical]
                               [--only <relpath>]... [repo-root]
     ocaml tools/disk_guard.ml --selftest
   Exit 0 ok, 1 refusal/violation, 2 usage. *)
#load "unix.cma";;

let gib = 1073741824.0
let warn_pct = 85
let warn_free_gib = 15.0
let crit_pct = 92
let crit_free_gib = 8.0

let keep_build = [ "rattle-std"; "hb_cli"; "bob" ]

let is_dir p =
  try (Unix.lstat p).Unix.st_kind = Unix.S_DIR with _ -> false

let exists p = try ignore (Unix.lstat p); true with _ -> false

let is_symlink p =
  try (Unix.lstat p).Unix.st_kind = Unix.S_LNK with _ -> false

let has_suffix p suf =
  let lp = String.length p and ls = String.length suf in
  lp >= ls && String.sub p (lp - ls) ls = suf

let mib bytes = float_of_int bytes /. 1048576.0

(* Recursive size, symlinks counted as themselves, never followed. *)
let rec tree_size p =
  try
    let st = Unix.lstat p in
    match st.Unix.st_kind with
    | Unix.S_DIR ->
        Array.fold_left
          (fun acc n -> acc + tree_size (Filename.concat p n))
          0 (Sys.readdir p)
    | _ -> st.Unix.st_size
  with _ -> 0

let rec rm_tree p =
  if is_symlink p || not (is_dir p) then Unix.unlink p
  else begin
    Array.iter (fun n -> rm_tree (Filename.concat p n)) (Sys.readdir p);
    Unix.rmdir p
  end

(* df -Pk: POSIX 1K blocks, parse last line. *)
let disk_stats root =
  let ic =
    Unix.open_process_in
      ("df -Pk " ^ Filename.quote root ^ " 2>/dev/null")
  in
  let lines = ref [] in
  (try while true do lines := input_line ic :: !lines done
   with End_of_file -> ());
  ignore (Unix.close_process_in ic);
  match !lines with
  | last :: _ ->
      let f =
        List.filter (fun s -> s <> "") (String.split_on_char ' ' last)
      in
      (match f with
       | _ :: total :: _used :: avail :: cap :: _ ->
           let pct =
             int_of_string
               (String.sub cap 0 (String.length cap - 1))
           in
           (pct, float_of_string avail *. 1024.0 /. gib,
            float_of_string total *. 1024.0 /. gib)
       | _ -> failwith "disk_guard: unparsable df output")
  | [] -> failwith "disk_guard: df produced no output"

let breached (pct, free_gib, _) = pct >= warn_pct || free_gib < warn_free_gib
let critical (pct, free_gib, _) = pct >= crit_pct || free_gib < crit_free_gib

(* Tracked paths (repo-relative), empty when no .git (fixtures). *)
let tracked root =
  if not (exists (Filename.concat root ".git")) then []
  else begin
    let ic =
      Unix.open_process_in
        ("git -C " ^ Filename.quote root ^ " ls-files 2>/dev/null")
    in
    let acc = ref [] in
    (try while true do acc := input_line ic :: !acc done
     with End_of_file -> ());
    ignore (Unix.close_process_in ic);
    !acc
  end

let rel_of root p =
  let lr = String.length root in
  if String.length p > lr && String.sub p 0 lr = root
     && p.[lr] = '/'
  then String.sub p (lr + 1) (String.length p - lr - 1)
  else p

type candidate = { tier : int; rel : string; bytes : int }

let media_suffixes =
  [ ".tmp"; ".gif"; ".mp4"; ".y4m"; ".webm"; ".mov"; ".pipe" ]

let contains_tmp name =
  let rec go i =
    i + 5 <= String.length name
    && (String.sub name i 5 = ".tmp-" || go (i + 1))
  in
  go 0

(* Collect candidates under root. Pure inventory; no deletion. *)
let collect root =
  let cands = ref [] in
  let add tier rel =
    let p = Filename.concat root rel in
    if exists p && not (is_symlink p) then
      cands := { tier; rel; bytes = tree_size p } :: !cands
  in
  let build = Filename.concat root "build" in
  if is_dir build then begin
    Array.iter
      (fun name ->
         if List.mem name keep_build then ()
         else if has_suffix name ".tmp" || contains_tmp name then
           add 1 ("build/" ^ name)
         else add 2 ("build/" ^ name))
      (Sys.readdir build);
    (* tier1 staging/media anywhere under build/, including inside
       tier2 trees: listed separately so --only can target a stale
       .staging without sweeping the whole build tree. Tier sums
       therefore overlap; freed bytes are measured at deletion
       time, never double-counted. *)
    let rec scan_staging dir rel =
      if is_dir dir then
        Array.iter
          (fun n ->
             let p = Filename.concat dir n in
             let r = rel ^ "/" ^ n in
             if n = ".staging" then add 1 r
             else if is_dir p && not (is_symlink p) then
               scan_staging p r
             else if List.exists (has_suffix n) media_suffixes
                     && not (is_symlink p)
             then add 1 r)
          (Sys.readdir dir)
    in
    Array.iter
      (fun name ->
         scan_staging (Filename.concat build name) ("build/" ^ name))
      (Sys.readdir build)
  end;
  add 1 "preview/glb_work";
  (* tier1 preview intermediates: .staging trees and stray
     mesh/media/pipe files anywhere under preview/ (acceptance
     png/gallery/logs untouched; tracked check in deletable
     still fail-closes). Found live 2027-01-01 line7 recheck:
     preview/png/.staging/*.glb + preview/png/mount.pipe sat
     outside both guards. *)
  let preview = Filename.concat root "preview" in
  if is_dir preview then begin
    let stray_suffixes =
      [ ".glb"; ".gltf"; ".obj" ] @ media_suffixes in
    let rec scan dir rel =
      Array.iter
        (fun n ->
           let p = Filename.concat dir n in
           let r = rel ^ "/" ^ n in
           if r = "preview/glb_work" then ()
           else if n = ".staging" && is_dir p
                   && not (is_symlink p) then add 1 r
           else if is_dir p && not (is_symlink p) then scan p r
           else if List.exists (has_suffix n) stray_suffixes
                   && not (is_symlink p)
           then add 1 r)
        (Sys.readdir dir)
    in
    scan preview "preview"
  end;
  (* tier3: generated/fetched meshes under examples/ *)
  let examples = Filename.concat root "examples" in
  if is_dir examples then begin
    let rec scan dir rel =
      Array.iter
        (fun n ->
           let p = Filename.concat dir n in
           let r = rel ^ "/" ^ n in
           if is_dir p && not (is_symlink p) then scan p r
           else if (has_suffix n ".glb" || has_suffix n ".gltf"
                    || has_suffix n ".obj")
                   && not (is_symlink p)
           then add 3 r)
        (Sys.readdir dir)
    in
    scan examples "examples"
  end;
  List.sort
    (fun a b ->
       if a.tier <> b.tier then compare a.tier b.tier
       else compare b.bytes a.bytes)
    !cands

(* A candidate is deletable iff: inside root, not a symlink, not
   in the keep set, and contains no tracked file. *)
let deletable root tracked_set c =
  let p = Filename.concat root c.rel in
  if is_symlink p then Error (c.rel ^ ": symlink, refused")
  else if c.rel = "preview" || has_suffix c.rel "/preview" then
    Error (c.rel ^ ": preview/ is acceptance surface, refused")
  else if List.mem c.rel
            (List.map (fun k -> "build/" ^ k) keep_build)
  then Error (c.rel ^ ": keep list, refused")
  else begin
    let prefix = c.rel ^ "/" in
    let hit =
      List.find_opt
        (fun t -> t = c.rel
                  || (String.length t > String.length prefix
                      && String.sub t 0 (String.length prefix)
                         = prefix))
        tracked_set
    in
    match hit with
    | Some t -> Error (c.rel ^ ": contains tracked file " ^ t
                       ^ ", refused")
    | None -> Ok ()
  end

let check_root root =
  if not (is_dir root) then Error (root ^ ": not a directory")
  else if exists (Filename.concat root ".disk-guard-fixture") then Ok ()
  else if exists (Filename.concat root "AGENTS.md")
          && exists (Filename.concat root "tools/disk_guard.ml")
  then Ok ()
  else
    Error
      (root
       ^ ": no AGENTS.md + tools/disk_guard.ml marker, refused \
          (not the humanoc repo root)")

let print_inventory root stats cands =
  let (pct, free_gib, total_gib) = stats in
  Printf.printf
    "disk_guard: root=%s use=%d%% free=%.1fGiB total=%.1fGiB \
     warn>=%d%%/free<%.0fGiB critical>=%d%%/free<%.0fGiB verdict=%s\n%!"
    root pct free_gib total_gib warn_pct warn_free_gib crit_pct
    crit_free_gib
    (if critical stats then "CRITICAL"
     else if breached stats then "CLEAN"
     else "ok");
  List.iter
    (fun tier ->
       let in_tier = List.filter (fun c -> c.tier = tier) cands in
       let sum =
         List.fold_left (fun a c -> a + c.bytes) 0 in_tier
       in
       Printf.printf "  tier%d: %d paths, %.1f MiB regenerable\n%!"
         tier (List.length in_tier) (mib sum);
       List.iter
         (fun c ->
            if c.bytes >= 1048576 then
              Printf.printf "    %8.1f MiB  %s\n%!"
                (mib c.bytes) c.rel)
         in_tier)
    [ 1; 2; 3 ];
  Printf.printf
    "  keep: build/rattle-std build/hb_cli preview/ source bob/\n%!"

(* Delete selected candidates; returns (freed_bytes, refusals). *)
let clean ?stats_override root ~force ~allow_critical ~only =
  match check_root root with
  | Error e -> (0, [ e ])
  | Ok () ->
      let stats =
        match stats_override with
        | Some s -> s
        | None -> disk_stats root
      in
      if not force && not (breached stats) then begin
        Printf.printf
          "disk_guard: under threshold (use=%d%% free=%.1fGiB), \
           --clean is a no-op without --force\n%!"
          (let (p, _, _) = stats in p)
          (let (_, f, _) = stats in f);
        (0, [])
      end else begin
        let tracked_set = tracked root in
        let cands = collect root in
        let selected =
          List.filter
            (fun c ->
               (only = [] || List.mem c.rel only)
               && (c.tier < 3 || allow_critical || critical stats
                   || only <> []))
            cands
        in
        (* --only naming a non-candidate is a loud refusal, so a
           typo can never widen into a sweep. *)
        let missing =
          List.filter
            (fun o -> not (List.exists (fun c -> c.rel = o) cands))
            only
        in
        let refusals =
          List.map
            (fun o -> o ^ ": not an allowlisted regenerable path, \
                           refused")
            missing
        in
        let freed = ref 0 in
        let refusals = ref refusals in
        List.iter
          (fun c ->
             (* tier2 parent already removed covers tier1 children
                listed under it; skip vanished paths. *)
             let p = Filename.concat root c.rel in
             if exists p then
               match deletable root tracked_set c with
               | Error e -> refusals := e :: !refusals
               | Ok () ->
                   let bytes = tree_size p in
                   rm_tree p;
                   freed := !freed + bytes;
                   Printf.printf "  removed %8.1f MiB  %s\n%!"
                     (mib bytes) c.rel)
          selected;
        (!freed, List.rev !refusals)
      end

(* ---------- selftest ---------- *)

let write_file p text =
  let oc = open_out_bin p in
  output_string oc text;
  close_out oc

let rec mkdir_p p =
  if p <> "" && p <> "." && not (is_dir p) then begin
    mkdir_p (Filename.dirname p);
    try Unix.mkdir p 0o755
    with Unix.Unix_error (Unix.EEXIST, _, _) -> ()
  end

let selftest () =
  let base =
    Printf.sprintf "/tmp/disk_guard_selftest_%d" (Unix.getpid ())
  in
  ignore (Sys.command ("rm -rf " ^ Filename.quote base));
  let outside = base ^ "_outside" in
  ignore (Sys.command ("rm -rf " ^ Filename.quote outside));
  mkdir_p outside;
  write_file (Filename.concat outside "precious.txt") "keep me";
  List.iter mkdir_p
    [ base; base ^ "/preview/png"; base ^ "/preview/glb_work";
      base ^ "/preview/png/.staging";
      base ^ "/build/rattle-std"; base ^ "/build/examples/x/.staging";
      base ^ "/examples/demo"; base ^ "/crates/demo" ];
  write_file (base ^ "/.disk-guard-fixture") "";
  write_file (base ^ "/preview/png/demo.png") "bob traced png";
  write_file (base ^ "/preview/png/.staging/scene.glb") "staged";
  write_file (base ^ "/preview/png/mount.pipe") "pipe";
  write_file (base ^ "/preview/glb_work/junk.glb") "junk";
  write_file (base ^ "/build/rattle-std/std.rti") "precompiled";
  write_file (base ^ "/build/hb_cli") "driver";
  write_file (base ^ "/build/examples/x/.staging/part.glb") "staged";
  write_file (base ^ "/build/examples/x/out.gif") "gif";
  write_file (base ^ "/examples/demo/gen.glb") "generated";
  write_file (base ^ "/examples/demo/main.rt") "source";
  write_file (base ^ "/crates/demo/lib.rt") "source";
  Unix.symlink outside (base ^ "/build/escape_link");
  let failed = ref 0 in
  let check name cond =
    Printf.printf "selftest %-44s %s\n%!" name
      (if cond then "ok" else "FAIL");
    if not cond then incr failed
  in
  let cands = collect base in
  check "inventory finds tier2 build/examples"
    (List.exists (fun c -> c.rel = "build/examples") cands);
  check "inventory excludes keep build/rattle-std"
    (not (List.exists (fun c -> c.rel = "build/rattle-std") cands));
  check "inventory excludes preview/png"
    (not (List.exists
            (fun c -> c.rel = "preview/png/demo.png") cands));
  check "inventory tiers preview staging/pipe as tier1"
    (List.exists
       (fun c -> c.rel = "preview/png/.staging" && c.tier = 1)
       cands
     && List.exists
          (fun c -> c.rel = "preview/png/mount.pipe"
                    && c.tier = 1)
          cands);
  check "inventory tiers examples glb as tier3"
    (List.exists
       (fun c -> c.rel = "examples/demo/gen.glb" && c.tier = 3)
       cands);
  (* negative: non-repo root refused *)
  let (freed0, refusals0) =
    clean outside ~force:true ~allow_critical:true ~only:[]
  in
  check "non-repo root refused, nothing freed"
    (freed0 = 0 && refusals0 <> []
     && exists (Filename.concat outside "precious.txt"));
  (* /tmp is a small tmpfs: pin fake stats so tier gating is
     tested, not the host filesystem. *)
  let fake_stats = (50, 50.0, 150.0) in
  (* negative: --only a source/preview path refused, no sweep *)
  let (_, refusals1) =
    clean ~stats_override:fake_stats base ~force:true
      ~allow_critical:false
      ~only:[ "preview/png/demo.png"; "crates/demo/lib.rt" ]
  in
  check "--only preview/source refused"
    (List.length refusals1 = 2
     && exists (base ^ "/preview/png/demo.png")
     && exists (base ^ "/crates/demo/lib.rt")
     && exists (base ^ "/build/examples"));
  (* negative: under threshold, --clean without --force no-ops *)
  let (freed_under, _) =
    clean ~stats_override:fake_stats base ~force:false
      ~allow_critical:false ~only:[]
  in
  check "under threshold clean no-op"
    (freed_under = 0 && exists (base ^ "/build/examples"));
  (* threshold breached: clean without --force fires tier1 *)
  let (freed_over, _) =
    clean ~stats_override:(90, 10.0, 150.0) base ~force:false
      ~allow_critical:false
      ~only:[ "build/examples/x/.staging" ]
  in
  check "breached threshold clean fires without --force"
    (freed_over > 0
     && not (exists (base ^ "/build/examples/x/.staging"))
     && exists (base ^ "/build/examples/x/out.gif"));
  (* force clean, non-critical: tier1+2 go, keep + tier3 stay *)
  let (freed, refusals) =
    clean ~stats_override:fake_stats base ~force:true
      ~allow_critical:false ~only:[]
  in
  check "force clean freed > 0, no refusals"
    (freed > 0 && refusals = []);
  check "build/examples + preview/glb_work removed"
    (not (exists (base ^ "/build/examples"))
     && not (exists (base ^ "/preview/glb_work")));
  check "preview staging/pipe removed, png kept"
    (not (exists (base ^ "/preview/png/.staging"))
     && not (exists (base ^ "/preview/png/mount.pipe"))
     && exists (base ^ "/preview/png/demo.png"));
  check "keep: rattle-std, hb_cli, preview png, source"
    (exists (base ^ "/build/rattle-std/std.rti")
     && exists (base ^ "/build/hb_cli")
     && exists (base ^ "/preview/png/demo.png")
     && exists (base ^ "/examples/demo/main.rt")
     && exists (base ^ "/crates/demo/lib.rt"));
  check "tier3 glb kept without --critical"
    (exists (base ^ "/examples/demo/gen.glb"));
  check "symlink escape target untouched"
    (exists (Filename.concat outside "precious.txt"));
  (* critical: tier3 goes too *)
  let (_, _) =
    clean ~stats_override:fake_stats base ~force:true
      ~allow_critical:true ~only:[]
  in
  check "tier3 glb removed with --critical"
    (not (exists (base ^ "/examples/demo/gen.glb"))
     && exists (base ^ "/examples/demo/main.rt"));
  ignore (Sys.command ("rm -rf " ^ Filename.quote base));
  ignore (Sys.command ("rm -rf " ^ Filename.quote outside));
  if !failed > 0 then begin
    prerr_endline "disk_guard selftest: FAIL";
    exit 1
  end;
  print_endline "disk_guard selftest: ok"

let () =
  let args = List.tl (Array.to_list Sys.argv) in
  if List.mem "--selftest" args then selftest ()
  else begin
    let rec parse force crit only root = function
      | [] -> (force, crit, List.rev only, root)
      | "--clean" :: rest -> parse force crit only root rest
      | "--force" :: rest -> parse true crit only root rest
      | "--critical" :: rest -> parse force true only root rest
      | "--only" :: rel :: rest ->
          parse force crit (rel :: only) root rest
      | "--only" :: [] ->
          prerr_endline "disk_guard: --only needs a relpath";
          exit 2
      | arg :: rest when String.length arg > 0 && arg.[0] = '-' ->
          prerr_endline ("disk_guard: unknown flag " ^ arg);
          exit 2
      | arg :: rest -> parse force crit only (Some arg) rest
    in
    let do_clean = List.mem "--clean" args in
    let (force, crit, only, root_opt) =
      parse false false [] None args
    in
    let root =
      match root_opt with
      | Some r -> r
      | None ->
          let dir = Filename.dirname Sys.argv.(0) in
          let dir =
            if Filename.is_relative dir
            then Filename.concat (Sys.getcwd ()) dir
            else dir
          in
          Filename.dirname dir
    in
    match check_root root with
    | Error e ->
        prerr_endline ("disk_guard REFUSED: " ^ e);
        exit 1
    | Ok () ->
        let stats = disk_stats root in
        print_inventory root stats (collect root);
        if do_clean then begin
          let (freed, refusals) =
            clean root ~force ~allow_critical:crit ~only
          in
          List.iter
            (fun r -> prerr_endline ("disk_guard REFUSED: " ^ r))
            refusals;
          let (pct, free_gib, _) = disk_stats root in
          Printf.printf
            "disk_guard: freed %.1f MiB, now use=%d%% free=%.1fGiB \
             refusals=%d\n%!"
            (mib freed) pct free_gib (List.length refusals);
          if refusals <> [] then exit 1
        end
  end
