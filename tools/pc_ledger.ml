(* pc_ledger.ml -- PlayCanvas upstream inventory for docs/PC_LEDGER.md
   and docs/PC_EXAMPLES.md (line8, playcanvas branch).

   Read-only text census: walks a checkout tree, counts files / lines /
   export surface per module, and lists demo dependency identifiers.
   It never executes, imports or builds upstream code; upstream files
   are opened as plain text only.

   Usage:
     ocaml tools/pc_ledger.ml src      <playcanvas>/src
     ocaml tools/pc_ledger.ml examples <playcanvas>/examples/src/examples
     ocaml tools/pc_ledger.ml files    <dir>          (per-file lines)

   Module granularity for `src`: first two path components
   (e.g. scene/shader-lib, framework/components); files directly in a
   top directory group as <top>/(root), files at the src root as
   (root).  Binary files (webp/png/jpg/glb/...) count as files with
   0 lines and are listed separately, never line-counted.
   Export surface = lines whose first non-space token is `export`,
   plus `class <Name>` declarations; both are census approximations
   of API surface, labelled as such in the ledger, not exact counts. *)

let binary_exts =
  [ ".webp"; ".png"; ".jpg"; ".jpeg"; ".gif"; ".glb"; ".gltf"; ".bin";
    ".wasm"; ".mp3"; ".ogg"; ".wav"; ".ttf"; ".woff"; ".woff2"; ".ico" ]

let ext_of name =
  match String.rindex_opt name '.' with
  | None -> "(none)"
  | Some i -> String.sub name i (String.length name - i)

let is_binary name = List.mem (ext_of name) binary_exts

let starts_with s p =
  let n = String.length p in
  String.length s >= n && String.sub s 0 n = p

let trim_left s =
  let n = String.length s in
  let i = ref 0 in
  while !i < n && (s.[!i] = ' ' || s.[!i] = '\t') do incr i done;
  String.sub s !i (n - !i)

let contains s sub =
  let n = String.length s and m = String.length sub in
  let rec go i =
    if i + m > n then false
    else if String.sub s i m = sub then true
    else go (i + 1)
  in
  m = 0 || go 0

(* Recursive walk, sorted, symlinks not followed. *)
let rec walk root rel acc =
  let dir = if rel = "" then root else Filename.concat root rel in
  let entries = Sys.readdir dir |> Array.to_list |> List.sort compare in
  List.fold_left
    (fun acc name ->
      let r = if rel = "" then name else rel ^ "/" ^ name in
      let p = Filename.concat root r in
      if Sys.is_directory p then walk root r acc else r :: acc)
    acc entries

let read_lines path =
  let ic = open_in_bin path in
  let lines = ref [] in
  (try
     while true do
       lines := input_line ic :: !lines
     done
   with End_of_file -> ());
  close_in ic;
  List.rev !lines

type stat = {
  mutable files : int;
  mutable lines : int;
  mutable exports : int;
  mutable classes : int;
  mutable binary : int;
}

let new_stat () = { files = 0; lines = 0; exports = 0; classes = 0; binary = 0 }

let add_file st root rel =
  st.files <- st.files + 1;
  if is_binary rel then st.binary <- st.binary + 1
  else
    let ls = read_lines (Filename.concat root rel) in
    st.lines <- st.lines + List.length ls;
    List.iter
      (fun l ->
        let t = trim_left l in
        if starts_with t "export " || starts_with t "export{" then
          st.exports <- st.exports + 1;
        if starts_with t "class " || contains t " class " then
          st.classes <- st.classes + 1)
      ls

let module_of rel =
  match String.split_on_char '/' rel with
  | [ _file ] -> "(root)"
  | [ top; _file ] -> top ^ "/(root)"
  | top :: second :: _ -> top ^ "/" ^ second
  | [] -> "(root)"

let top_of rel =
  match String.split_on_char '/' rel with
  | [ _ ] -> "(root)"
  | top :: _ -> top
  | [] -> "(root)"

let bump tbl key root rel =
  let st =
    match Hashtbl.find_opt tbl key with
    | Some st -> st
    | None ->
        let st = new_stat () in
        Hashtbl.add tbl key st;
        st
  in
  add_file st root rel

let sorted_keys tbl =
  Hashtbl.fold (fun k _ acc -> k :: acc) tbl [] |> List.sort compare

let print_table title tbl =
  Printf.printf "\n## %s\n\n" title;
  Printf.printf "| module | files | lines | export-lines | class-decls | binary |\n";
  Printf.printf "|---|---:|---:|---:|---:|---:|\n";
  let tot = new_stat () in
  List.iter
    (fun k ->
      let st = Hashtbl.find tbl k in
      tot.files <- tot.files + st.files;
      tot.lines <- tot.lines + st.lines;
      tot.exports <- tot.exports + st.exports;
      tot.classes <- tot.classes + st.classes;
      tot.binary <- tot.binary + st.binary;
      Printf.printf "| %s | %d | %d | %d | %d | %d |\n" k st.files st.lines
        st.exports st.classes st.binary)
    (sorted_keys tbl);
  Printf.printf "| **total** | **%d** | **%d** | **%d** | **%d** | **%d** |\n"
    tot.files tot.lines tot.exports tot.classes tot.binary

let census_src root =
  let files = walk root "" [] |> List.sort compare in
  let by_top = Hashtbl.create 16 in
  let by_mod = Hashtbl.create 128 in
  let by_ext = Hashtbl.create 16 in
  List.iter
    (fun rel ->
      bump by_top (top_of rel) root rel;
      bump by_mod (module_of rel) root rel;
      bump by_ext (ext_of rel) root rel)
    files;
  Printf.printf "# pc_ledger src census: %s (%d files)\n" root
    (List.length files);
  print_table "by top directory" by_top;
  print_table "by module (two path components)" by_mod;
  print_table "by extension" by_ext

(* Demo dependency surface: identifiers imported from 'playcanvas',
   relative module imports, and asset-ish string literals.  Plain
   substring census over example sources; labelled approximate. *)
let demo_deps root rel =
  if is_binary rel then ([], [], [])
  else
    let ls = read_lines (Filename.concat root rel) in
    let text = String.concat "\n" ls in
    let pc = ref [] and rels = ref [] and assets = ref [] in
    (* multi-line import blocks: accumulate until the `from ...` line *)
    let pending = ref [] in
    List.iter
      (fun l ->
        let t = trim_left l in
        if starts_with t "import" || !pending <> [] then begin
          pending := t :: !pending;
          if contains l "from '" || contains l "from \"" then begin
            let block = String.concat " " (List.rev !pending) in
            pending := [];
            if contains block "'playcanvas'" || contains block "\"playcanvas\""
            then pc := block :: !pc
            else rels := block :: !rels
          end
        end;
        if contains l "addComponent(" then assets := trim_left l :: !assets;
        List.iter
          (fun ext ->
            if contains l ext then assets := trim_left l :: !assets)
          [ ".glb"; ".gltf"; ".png"; ".jpg"; ".webp"; ".hdr"; ".mp3";
            ".ogg"; ".json"; ".css" ])
      ls;
    ignore text;
    (List.rev !pc, List.rev !rels, List.rev !assets)

let census_examples root =
  let files = walk root "" [] |> List.sort compare in
  (* group: <category>/<demo> *)
  let demos = Hashtbl.create 64 in
  List.iter
    (fun rel ->
      match String.split_on_char '/' rel with
      | cat :: demo :: _ -> bump demos (cat ^ "/" ^ demo) root rel
      | _ -> bump demos "(root)" root rel)
    files;
  Printf.printf "# pc_ledger examples census: %s (%d files)\n" root
    (List.length files);
  print_table "by demo (<category>/<demo>)" demos;
  Printf.printf "\n## demo dependency lines (import / asset literals)\n";
  List.iter
    (fun rel ->
      let pc, rels, assets = demo_deps root rel in
      if pc <> [] || rels <> [] || assets <> [] then begin
        Printf.printf "\n### %s\n" rel;
        List.iter (Printf.printf "- pc-import: `%s`\n") pc;
        List.iter (Printf.printf "- rel-import: `%s`\n") rels;
        List.iter (Printf.printf "- asset: `%s`\n") assets
      end)
    files

let census_files root =
  let files = walk root "" [] |> List.sort compare in
  List.iter
    (fun rel ->
      let st = new_stat () in
      add_file st root rel;
      Printf.printf "%s\t%d\t%d\n" rel st.files st.lines)
    files

let () =
  match Array.to_list Sys.argv with
  | [ _; "src"; root ] -> census_src root
  | [ _; "examples"; root ] -> census_examples root
  | [ _; "files"; root ] -> census_files root
  | _ ->
      prerr_endline
        "usage: pc_ledger.ml (src|examples|files) <dir>  (read-only census)";
      exit 2
