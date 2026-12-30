#load "unix.cma";;
(* Regenerate preview gallery data from the actual tree.
   Source of truth: examples/*/ directories (sorted) and
   preview/png/<name>.png presence. Writes:
   - preview/examples_list.txt  (all example dirs, one per line)
   - preview/gallery.html       (template __DATA__ filled)
   - preview/index.html         (stats line + <ul id="list"> spliced)
   Status: png present -> img/ok; no png -> fail (missing preview,
   reason recorded in preview/README.md, never a placeholder image).
   Run from repo root: ocaml tools/preview/gen_gallery.ml *)

let read_file path =
  let ic = open_in_bin path in
  let s = really_input_string ic (in_channel_length ic) in
  close_in ic; s

let write_file path s =
  let oc = open_out_bin path in
  output_string oc s; close_out oc

let replace_once s needle repl =
  let n = String.length needle and m = String.length s in
  let rec find i =
    if i + n > m then failwith ("gen_gallery: needle not found: " ^ needle)
    else if String.sub s i n = needle then i else find (i + 1) in
  let i = find 0 in
  String.sub s 0 i ^ repl ^ String.sub s (i + n) (m - i - n)

let stamp () =
  let t = Unix.gmtime (Unix.time ()) in
  Printf.sprintf "%04d-%02d-%02d %02d:%02d UTC"
    (t.Unix.tm_year + 1900) (t.Unix.tm_mon + 1) t.Unix.tm_mday
    t.Unix.tm_hour t.Unix.tm_min

let () =
  let names =
    Sys.readdir "examples" |> Array.to_list
    |> List.filter (fun n -> Sys.is_directory ("examples/" ^ n))
    |> List.sort compare in
  let has_png n = Sys.file_exists ("preview/png/" ^ n ^ ".png") in
  let img = List.length (List.filter has_png names) in
  let total = List.length names in
  let fail = total - img in
  write_file "preview/examples_list.txt"
    (String.concat "\n" names ^ "\n");
  (* gallery.html DATA, grouped by first name segment *)
  let groups = Hashtbl.create 64 in
  List.iter (fun n ->
    let cat = match String.index_opt n '_' with
      | Some i -> String.sub n 0 i | None -> n in
    let prev = try Hashtbl.find groups cat with Not_found -> [] in
    Hashtbl.replace groups cat (n :: prev)) names;
  let cats = Hashtbl.fold (fun k _ acc -> k :: acc) groups []
             |> List.sort compare in
  let item_json n =
    if has_png n then
      Printf.sprintf "{\"name\": \"%s\", \"status\": \"img\", \"png\": true}" n
    else
      Printf.sprintf "{\"name\": \"%s\", \"status\": \"fail\", \"png\": false}" n in
  let groups_json =
    cats |> List.map (fun cat ->
      let items = Hashtbl.find groups cat |> List.rev in
      Printf.sprintf "[\"%s\", [%s]]" cat
        (String.concat ", " (List.map item_json items)))
    |> String.concat ", " in
  let data = Printf.sprintf
    "{\"groups\": [%s], \"img\": %d, \"glb\": 0, \"fail\": %d, \
     \"total\": %d, \"stamp\": \"%s\"}"
    groups_json img fail total (stamp ()) in
  let tpl = read_file "tools/preview/gallery_template.html" in
  write_file "preview/gallery.html" (replace_once tpl "__DATA__" data);
  (* index.html: splice stats + list, keep viewer shell untouched *)
  let idx = read_file "preview/index.html" in
  let li n =
    let cat = match String.index_opt n '_' with
      | Some i -> String.sub n 0 i | None -> n in
    if has_png n then
      Printf.sprintf
        "<li data-cat=\"%s\" data-status=\"ok\" data-name=\"%s\">\
         <a href=\"png/%s.png\">%s</a><span class=\"b ok\">png</span></li>"
        cat n n n
    else
      Printf.sprintf
        "<li data-cat=\"%s\" data-status=\"fail\" data-name=\"%s\">\
         %s<span class=\"b fail\">no png</span></li>"
        cat n n in
  let items = String.concat "\n" (List.map li names) ^ "\n" in
  let ul_open = "<ul id=\"list\">\n" in
  let i = let n = String.length ul_open in
    let rec find j =
      if String.sub idx j n = ul_open then j + n else find (j + 1) in
    find 0 in
  let j = let needle = "</ul>" in
    let n = String.length needle in
    let rec find k =
      if String.sub idx k n = needle then k else find (k + 1) in
    find i in
  let idx = String.sub idx 0 i ^ items
            ^ String.sub idx j (String.length idx - j) in
  (* stats line: replace the whole <div class="stats">...</div> *)
  let s_open = "<div class=\"stats\">" in
  let si = let n = String.length s_open in
    let rec find k =
      if String.sub idx k n = s_open then k else find (k + 1) in
    find 0 in
  let sj = let needle = "</div>" in
    let n = String.length needle in
    let rec find k =
      if String.sub idx k n = needle then k + n else find (k + 1) in
    find si in
  let stats = Printf.sprintf
    "<div class=\"stats\"><b>%d</b> png &middot; <b>%d</b> missing \
     &middot; %d total &middot; %s</div>"
    img fail total (stamp ()) in
  let idx = String.sub idx 0 si ^ stats
            ^ String.sub idx sj (String.length idx - sj) in
  write_file "preview/index.html" idx;
  Printf.printf "gen_gallery: %d png, %d missing / %d examples\n%!"
    img fail total
