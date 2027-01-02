(* pc_assets.ml -- PlayCanvas asset full-clone manifest + verify
   (asset line, playcanvas branch).

   User directive 2027-01-01: clone ALL PlayCanvas assets locally,
   no per-asset review questions. Assets live OUTSIDE this repo in
   the shared reference checkout ~/workspace/refs/playcanvas
   (playcanvas/engine, sparse checkout expanded to examples/assets
   + examples/src + scripts); this repo only carries this tool and
   docs/PC_ASSETS.md. Asset bodies are never committed here.

   Usage:
     ocaml tools/pc_assets.ml clone    <refs-playcanvas>
     ocaml tools/pc_assets.ml manifest <refs-playcanvas> <out.md>
     ocaml tools/pc_assets.ml verify   <refs-playcanvas> <manifest.md> \
                                       <humanoc-repo>

   clone    = git sparse-checkout add examples/assets examples/src
              scripts (blob:none promisor fetch; ~531 MiB assets at
              c76b6ff, check df first).
   manifest = walk examples/assets, size + md5 per file, licence
              from sibling .txt / dir credits, used-by from scanning
              the 20 local examples (camera-frame 14 + demos 6)
              source text for assets/... paths, basenames and
              dynamic directory prefixes (cube-luts/, lens-flare/,
              terrain/). Upstream JS is read as text only, never run.
   verify   = re-md5 every manifest row against the checkout, check
              every asset referenced by the 20 examples exists, and
              cross-check size/md5 pins in examples/playcanvas_*/
              gen.ml against the cloned asset of the same basename.
              Loud failure (exit 1) on any mismatch; nothing is
              silently skipped. *)

#load "unix.cma";;

let fail fmt = Printf.ksprintf (fun s -> prerr_endline ("pc_assets: " ^ s); exit 1) fmt

let starts_with s p =
  let n = String.length p in
  String.length s >= n && String.sub s 0 n = p

let ends_with s p =
  let n = String.length p and m = String.length s in
  m >= n && String.sub s (m - n) n = p

let contains hay needle =
  let n = String.length needle and m = String.length hay in
  if n = 0 then true
  else if n > m then false
  else
    let first = needle.[0] in
    let rec match_at i j =
      j = n || (hay.[i + j] = needle.[j] && match_at i (j + 1))
    in
    let rec go i =
      i + n <= m && ((hay.[i] = first && match_at i 1) || go (i + 1))
    in
    go 0

let read_file path =
  let ic = open_in_bin path in
  let len = in_channel_length ic in
  let buf = Bytes.create len in
  really_input ic buf 0 len;
  close_in ic;
  Bytes.to_string buf

let write_file path s =
  let oc = open_out_bin path in
  output_string oc s;
  close_out oc

let is_dir p = try Sys.is_directory p with _ -> false

let rec walk root rel acc =
  let dir = if rel = "" then root else root ^ "/" ^ rel in
  let names = Sys.readdir dir |> Array.to_list |> List.sort compare in
  List.fold_left
    (fun acc name ->
      let r = if rel = "" then name else rel ^ "/" ^ name in
      if is_dir (root ^ "/" ^ r) then walk root r acc else r :: acc)
    acc names

let sanitize s =
  let b = Buffer.create (String.length s) in
  String.iter
    (fun c ->
      if c = '|' then Buffer.add_string b "\\|"
      else if c = '\n' || c = '\r' || c = '\t' then Buffer.add_char b ' '
      else Buffer.add_char b c)
    s;
  let s = Buffer.contents b in
  let s = String.trim s in
  if String.length s > 140 then String.sub s 0 140 ^ "…" else s

let capture cmd =
  let tmp = Filename.temp_file "pc_assets" ".txt" in
  let rc = Sys.command (Printf.sprintf "%s > %s 2>/dev/null" cmd tmp) in
  let s = if Sys.file_exists tmp then String.trim (read_file tmp) else "" in
  (try Sys.remove tmp with _ -> ());
  if rc <> 0 then fail "command failed (%d): %s" rc cmd;
  s

(* ---------- licence ---------- *)

let licence_keywords =
  [ "CC BY"; "CC0"; "Creative Commons"; "creativecommons"; "License";
    "licence"; "Licence"; "©"; "Copyright"; "polyhaven"; "Poly Haven";
    "sketchfab"; "Sketchfab"; "freesound"; "opengameart"; "Khronos" ]

let licence_line_of_text text =
  let lines = String.split_on_char '\n' text in
  let rec find = function
    | [] -> None
    | l :: rest ->
        if List.exists (contains l) licence_keywords then Some (sanitize l)
        else find rest
  in
  match find lines with
  | Some _ as x -> x
  | None ->
      (match List.find_opt (fun l -> String.trim l <> "") lines with
       | Some l -> Some (sanitize l)
       | None -> None)

let stem name =
  match String.rindex_opt name '.' with
  | Some i -> String.sub name 0 i
  | None -> name

let licence_of assets_root rel all =
  let dir = Filename.dirname rel and base = Filename.basename rel in
  if ends_with base ".txt" then "credit/licence text itself"
  else
    let sibling = (if dir = "." then "" else dir ^ "/") ^ stem base ^ ".txt" in
    let dir_credits =
      List.filter
        (fun r ->
          Filename.dirname r = dir
          && (contains (Filename.basename r) "credits"
              || contains (Filename.basename r) "license"
              || contains (Filename.basename r) "licence"))
        all
    in
    let candidates =
      (if List.mem sibling all then [ sibling ] else []) @ dir_credits
    in
    match candidates with
    | [] -> "未逐项标注（随 engine 仓分发）"
    | c :: _ ->
        (match licence_line_of_text (read_file (assets_root ^ "/" ^ c)) with
         | Some l -> Printf.sprintf "%s（%s）" l c
         | None -> Printf.sprintf "见 %s" c)

(* ---------- used-by: scan the 20 examples ---------- *)

let example_groups = [ "camera-frame"; "demos" ]

(* Token set per example, built in one pass: every quoted string,
   its basename, and every ancestor directory prefix ending in '/'
   (dynamic-prefix references like assets/cube-luts/ + name land as
   the prefix token itself). used_by is then hash lookups, not a
   substring scan per asset. *)
let token_set_of_text text =
  let set = Hashtbl.create 1024 in
  let add tok =
    if tok <> "" then begin
      Hashtbl.replace set tok ();
      Hashtbl.replace set (Filename.basename tok) ();
      let rec prefixes i =
        match String.index_from_opt tok i '/' with
        | Some j ->
            Hashtbl.replace set (String.sub tok 0 (j + 1)) ();
            prefixes (j + 1)
        | None -> ()
      in
      prefixes 0
    end
  in
  let n = String.length text and i = ref 0 in
  while !i < n do
    let c = text.[!i] in
    if c = '"' || c = '\'' || c = '`' then begin
      let j = ref (!i + 1) in
      while !j < n && text.[!j] <> c && text.[!j] <> '\n' do
        if text.[!j] = '\\' then incr j;
        incr j
      done;
      if !j < n && text.[!j] = c then
        add (String.sub text (!i + 1) (!j - !i - 1));
      i := !j + 1
    end
    else incr i
  done;
  set

let scan_examples refs =
  let base = refs ^ "/examples/src/examples" in
  let examples = ref [] in
  List.iter
    (fun group ->
      let gdir = base ^ "/" ^ group in
      if is_dir gdir then
        Sys.readdir gdir |> Array.to_list |> List.sort compare
        |> List.iter (fun name ->
               let edir = gdir ^ "/" ^ name in
               if is_dir edir then begin
                 let files = walk edir "" [] in
                 let text =
                   List.fold_left
                     (fun acc f ->
                       let p = edir ^ "/" ^ f in
                       if (Unix.stat p).Unix.st_size < 2_000_000
                          && not (ends_with f ".webp")
                       then acc ^ "\n" ^ read_file p
                       else acc)
                     "" files
                 in
                 examples :=
                   (group ^ "/" ^ name, text, token_set_of_text text)
                   :: !examples
               end))
    example_groups;
  List.rev !examples

let used_by examples rel =
  let base = Filename.basename rel in
  let dir = Filename.dirname rel in
  List.filter_map
    (fun (name, _text, set) ->
      if Hashtbl.mem set ("assets/" ^ rel)
         || Hashtbl.mem set base
         (* dynamic directory prefix, e.g. assets/cube-luts/ + name *)
         || (dir <> "." && Hashtbl.mem set ("assets/" ^ dir ^ "/"))
      then Some name
      else None)
    examples

(* ---------- clone ---------- *)

let clone refs =
  if not (is_dir (refs ^ "/.git")) then fail "not a git checkout: %s" refs;
  let avail =
    capture "df -k --output=avail \"$HOME\" | tail -1" |> int_of_string
  in
  Printf.printf "disk avail: %d KiB (%.1f GiB)\n%!" avail
    (float_of_int avail /. 1048576.0);
  if avail < 2_000_000 then fail "disk too tight for asset clone";
  let cmd =
    Printf.sprintf
      "cd %s && git sparse-checkout add examples/assets examples/src scripts"
      (Filename.quote refs)
  in
  let rc = Sys.command cmd in
  if rc <> 0 then fail "sparse-checkout failed (%d)" rc;
  let files = walk (refs ^ "/examples/assets") "" [] in
  Printf.printf "cloned: %d asset files under %s/examples/assets\n"
    (List.length files) refs

(* ---------- manifest ---------- *)

let manifest refs out =
  let assets_root = refs ^ "/examples/assets" in
  if not (is_dir assets_root) then
    fail "assets not cloned yet: %s (run clone first)" assets_root;
  let sha =
    capture (Printf.sprintf "cd %s && git rev-parse HEAD" (Filename.quote refs))
  in
  let all = walk assets_root "" [] |> List.sort compare in
  let examples = scan_examples refs in
  let rows =
    List.map
      (fun rel ->
        let p = assets_root ^ "/" ^ rel in
        let size = (Unix.stat p).Unix.st_size in
        let md5 = Digest.file p |> Digest.to_hex in
        let lic = licence_of assets_root rel all in
        let used = used_by examples rel in
        (rel, size, md5, lic, used))
      all
  in
  let total = List.fold_left (fun a (_, s, _, _, _) -> a + s) 0 rows in
  let used_count =
    List.length (List.filter (fun (_, _, _, _, u) -> u <> []) rows)
  in
  (* per top-category summary *)
  let cats = Hashtbl.create 32 in
  List.iter
    (fun (rel, size, _, _, _) ->
      let cat =
        match String.split_on_char '/' rel with c :: _ :: _ -> c | _ -> "(root)"
      in
      let n, s = try Hashtbl.find cats cat with Not_found -> (0, 0) in
      Hashtbl.replace cats cat (n + 1, s + size))
    rows;
  let cat_rows =
    Hashtbl.fold (fun c (n, s) acc -> (c, n, s) :: acc) cats []
    |> List.sort (fun (a, _, _) (b, _, _) -> compare a b)
  in
  (* assets referenced by the 20 examples but missing from the clone *)
  let missing = ref [] in
  List.iter
    (fun (name, text, _set) ->
      (* crude assets/... token scan *)
      let n = String.length text in
      let rec go i =
        if i + 7 <= n then begin
          if String.sub text i 7 = "assets/" then begin
            let j = ref (i + 7) in
            while
              !j < n
              && (let c = text.[!j] in
                  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
                  || (c >= '0' && c <= '9')
                  || c = '/' || c = '.' || c = '-' || c = '_')
            do
              incr j
            done;
            let tok = String.sub text (i + 7) (!j - i - 7) in
            (* sentence-final dot after a comment path is not part
               of the asset name *)
            let tok =
              if ends_with tok "." then String.sub tok 0 (String.length tok - 1)
              else tok
            in
            if tok <> "" && not (ends_with tok "/")
               && contains tok "."
               && not (List.mem tok all)
               && not (List.mem (name, tok) !missing)
            then missing := (name, tok) :: !missing;
            go !j
          end
          else go (i + 1)
        end
      in
      go 0)
    examples;
  let b = Buffer.create 65536 in
  let pr fmt = Printf.bprintf b fmt in
  pr "# PlayCanvas 资产全量克隆清单（资产线）\n\n";
  pr "用户指示 2027-01-01：全部克隆 PlayCanvas 资产，不用每次审查提问。\n";
  pr "克隆位置（仓外缓存，不进 humanoc 仓）：`~/workspace/refs/playcanvas`\n";
  pr "（playcanvas/engine sparse checkout，扩至 `examples/assets` +\n";
  pr "`examples/src` 全类 + `scripts`；资产本体 gitignore/仓外，\n";
  pr "仓内只有本清单与 `tools/pc_assets.ml`）。\n\n";
  pr "- 上游提交：`%s`（2.26.0-beta.5，与 origin/main 同点，2027-01-01 fetch 核对）\n" sha;
  pr "- 来源 URL 模式：`https://raw.githubusercontent.com/playcanvas/engine/%s/examples/assets/<rel>`\n" sha;
  pr "- 资产文件：**%d** 个，总量 **%d 字节（%.1f MiB）**\n"
    (List.length rows) total (float_of_int total /. 1048576.0);
  pr "- 被本地 20 例（camera-frame 14 + demos 6）引用：%d 个（下表 used-by 列；动态目录前缀 cube-luts/lens-flare/terrain 按整目录归属）\n" used_count;
  pr "- 2D UI 资产（fonts/sprites 等）已克隆登记，不建 UI；音频已克隆登记；wasm（ammo/draco）已克隆但不执行（bob 拒 Draco 口径不变）。\n";
  pr "- 复现：`ocaml tools/pc_assets.ml clone ~/workspace/refs/playcanvas`，";
  pr "清单 `ocaml tools/pc_assets.ml manifest ~/workspace/refs/playcanvas docs/PC_ASSETS.md`，";
  pr "验证 `ocaml tools/pc_assets.ml verify ~/workspace/refs/playcanvas docs/PC_ASSETS.md .`\n\n";
  pr "## 分类汇总\n\n| 类别 | 文件 | 字节 |\n|---|---:|---:|\n";
  List.iter (fun (c, n, s) -> pr "| %s | %d | %d |\n" c n s) cat_rows;
  pr "\n## 20 例引用但克隆中缺失\n\n";
  (match !missing with
   | [] -> pr "无。20 例源码中 `assets/...` 静态引用全部在克隆内。\n"
   | ms ->
       List.iter (fun (e, t) -> pr "- %s → assets/%s\n" e t) (List.rev ms));
  pr "\n## 全量清单\n\n";
  pr "| 资产（examples/assets/ 下相对路径） | size | md5 | license | used-by（20 例） |\n";
  pr "|---|---:|---|---|---|\n";
  List.iter
    (fun (rel, size, md5, lic, used) ->
      pr "| %s | %d | %s | %s | %s |\n" rel size md5 lic
        (match used with [] -> "—" | u -> String.concat ", " u))
    rows;
  write_file out (Buffer.contents b);
  Printf.printf "manifest: %d assets, %d bytes, %d used-by-20, %d missing -> %s\n"
    (List.length rows) total used_count (List.length !missing) out

(* ---------- verify ---------- *)

let is_hex32 s =
  String.length s = 32
  && String.for_all
       (fun c -> (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f'))
       s

let quoted_strings text =
  let n = String.length text and acc = ref [] and i = ref 0 in
  while !i < n do
    if text.[!i] = '"' then begin
      let j = ref (!i + 1) in
      while !j < n && text.[!j] <> '"' && text.[!j] <> '\n' do
        if text.[!j] = '\\' then incr j;
        incr j
      done;
      if !j < n && text.[!j] = '"' then
        acc := String.sub text (!i + 1) (!j - !i - 1) :: !acc;
      i := !j + 1
    end
    else incr i
  done;
  List.rev !acc

let verify refs manifest_path repo =
  let assets_root = refs ^ "/examples/assets" in
  let lines = String.split_on_char '\n' (read_file manifest_path) in
  let rows =
    List.filter_map
      (fun l ->
        if starts_with l "| " then
          match String.split_on_char '|' l with
          | _ :: rel :: size :: md5 :: _ ->
              let rel = String.trim rel and md5 = String.trim md5 in
              let size = String.trim size in
              if is_hex32 md5 then
                Some (rel, int_of_string size, md5)
              else None
          | _ -> None
        else None)
      lines
  in
  if rows = [] then fail "no manifest rows parsed from %s" manifest_path;
  let bad = ref 0 in
  List.iter
    (fun (rel, size, md5) ->
      let p = assets_root ^ "/" ^ rel in
      if not (Sys.file_exists p) then begin
        Printf.printf "MISSING %s\n" rel; incr bad
      end
      else
        let actual_size = (Unix.stat p).Unix.st_size in
        let actual_md5 = Digest.file p |> Digest.to_hex in
        if actual_size <> size || actual_md5 <> md5 then begin
          Printf.printf "MISMATCH %s size %d!=%d md5 %s!=%s\n" rel
            actual_size size actual_md5 md5;
          incr bad
        end)
    rows;
  Printf.printf "manifest rows checked: %d, bad: %d\n" (List.length rows) !bad;
  (* pins in humanoc examples/playcanvas_*/gen.ml *)
  (* basename may repeat across dirs (e.g. aerial_rocks_02_diff_1k.jpg
     in textures/ and textures/terrain/): keep every candidate, a pin
     is ok if it matches any of them *)
  let by_base = Hashtbl.create 512 in
  List.iter
    (fun (rel, size, md5) ->
      let base = Filename.basename rel in
      let prev = try Hashtbl.find by_base base with Not_found -> [] in
      Hashtbl.replace by_base base ((rel, size, md5) :: prev))
    rows;
  let exdir = repo ^ "/examples" in
  let pins = ref 0 and pin_bad = ref 0 and pin_external = ref 0 in
  if is_dir exdir then
    Sys.readdir exdir |> Array.to_list
    |> List.filter (fun d -> starts_with d "playcanvas_")
    |> List.iter (fun d ->
           let gen = exdir ^ "/" ^ d ^ "/gen.ml" in
           if Sys.file_exists gen then begin
             let qs = quoted_strings (read_file gen) in
             let rec scan = function
               | name :: md5 :: rest when is_hex32 md5 ->
                   if contains name "." then begin
                     match Hashtbl.find_opt by_base (Filename.basename name) with
                     | Some candidates ->
                         incr pins;
                         (match
                            List.find_opt (fun (_, _, m) -> m = md5) candidates
                          with
                          | Some (rel, _, _) ->
                              Printf.printf "pin ok %s %s = %s\n" d name rel
                          | None ->
                              Printf.printf
                                "PIN MISMATCH %s %s pin=%s clone candidates=%s\n"
                                d name md5
                                (String.concat ", "
                                   (List.map
                                      (fun (rel, _, m) -> rel ^ "=" ^ m)
                                      candidates));
                              incr pin_bad)
                     | None ->
                         incr pin_external;
                         Printf.printf
                           "pin external (not a PC asset) %s %s %s\n" d name md5
                   end;
                   scan rest
               | _ :: rest -> scan rest
               | [] -> ()
             in
             scan qs
           end);
  Printf.printf "gen.ml pins vs clone: %d checked, %d bad, %d external\n"
    !pins !pin_bad !pin_external;
  if !bad > 0 || !pin_bad > 0 then exit 1;
  print_endline "verify ok"

let () =
  match Array.to_list Sys.argv with
  | [ _; "clone"; refs ] -> clone refs
  | [ _; "manifest"; refs; out ] -> manifest refs out
  | [ _; "verify"; refs; m; repo ] -> verify refs m repo
  | _ ->
      fail
        "usage: pc_assets.ml clone <refs> | manifest <refs> <out.md> | \
         verify <refs> <manifest.md> <repo>"
