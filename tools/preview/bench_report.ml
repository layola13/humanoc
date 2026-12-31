(* Summarize tools/preview/bench_examples.sh rows.

   Usage: ocaml tools/preview/bench_report.ml [build/bench]

   Reads build/bench/<name>.tsv, one last row per example:
     name  status  spp  tris  bvh  trace  denoise  compile_ms  image_ms
   (fail rows carry "-" for the render stats). Prints per-example
   lines sorted worst image time first, then totals: counts by status,
   and the compile / image / trace sums with their mean. Helper
   language: OCaml 4.14.1 (AGENTS.md). *)
let dir = ref "build/bench"
let () =
  Arg.parse [] (fun d -> dir := d) "bench_report [build/bench]"

type row = {
  name : string; status : string;
  spp : string; tris : string;
  bvh : string; trace : string; denoise : string;
  compile_ms : int; image_ms : int;
}

let split_tab s =
  let rec go acc i =
    match String.index_from_opt s i '\t' with
    | None -> List.rev (String.sub s i (String.length s - i) :: acc)
    | Some j -> go (String.sub s i (j - i) :: acc) (j + 1)
  in
  go [] 0

let int_or_dash = function "-" | "" -> 0 | s -> int_of_string s

let parse_row name line =
  (* fail rows carry "-" render stats and one (build) or two
     (image) timing fields; compiled/image are always the last two. *)
  match List.rev (split_tab line) with
  | image_ms :: compile_ms :: denoise :: trace :: bvh :: tris :: spp :: status :: _ ->
    Some { name; status; spp; tris; bvh; trace; denoise;
           compile_ms = int_or_dash compile_ms; image_ms = int_or_dash image_ms }
  | _ -> None

let last_row name path =
  let ic = open_in path in
  let last = ref None in
  (try
     while true do
       match parse_row name (input_line ic) with
       | Some r -> last := Some r
       | None -> ()
     done
   with End_of_file -> ());
  close_in ic;
  !last

let read_dir d =
  let entries = Sys.readdir d in
  Array.sort compare entries;
  Array.fold_left (fun acc e ->
      if Filename.check_suffix e ".tsv" then
        let name = Filename.chop_suffix e ".tsv" in
        match last_row name (Filename.concat d e) with
        | Some r -> r :: acc
        | None -> acc
      else acc) [] entries

let sec ms = Printf.sprintf "%8.2fs" (float_of_int ms /. 1000.)

let () =
  if not (Sys.file_exists !dir) then begin
    Printf.eprintf "bench_report: %s does not exist\n" !dir; exit 2
  end;
  let rows = read_dir !dir in
  let by_image = List.sort (fun a b -> compare b.image_ms a.image_ms) rows in
  Printf.printf "%-40s %-11s %5s %8s %8s %8s %9s %9s\n"
    "example" "status" "spp" "tris" "trace" "denoise" "compile" "image";
  List.iter (fun r ->
      Printf.printf "%-40s %-11s %5s %8s %8s %8s %9s %9s\n"
        r.name r.status r.spp r.tris r.trace r.denoise
        (sec r.compile_ms) (sec r.image_ms)) by_image;
  let ok = List.filter (fun r -> r.status = "ok") rows in
  let fail = List.length rows - List.length ok in
  let sum f l = List.fold_left (fun a r -> a + f r) 0 l in
  let mean f l = if l = [] then 0 else sum f l / List.length l in
  Printf.printf "\n%d examples: %d ok, %d failed\n" (List.length rows) (List.length ok) fail;
  Printf.printf "compile %s total  mean %s\n" (sec (sum (fun r -> r.compile_ms) ok)) (sec (mean (fun r -> r.compile_ms) ok));
  Printf.printf "image   %s total  mean %s\n" (sec (sum (fun r -> r.image_ms) ok)) (sec (mean (fun r -> r.image_ms) ok));
  let sumf f l = List.fold_left (fun a r -> a +. f r) 0. l in
  let meanf f l = if l = [] then 0. else sumf f l /. float_of_int (List.length l) in
  let trace_ms r = match r.trace with "-" | "" -> 0. | s ->
    float_of_string (String.sub s 0 (String.length s - 2)) in
  Printf.printf "trace   %8.2fs total  mean %8.2fs (sum of bob trace= ms)\n"
    (sumf trace_ms ok /. 1000.) (meanf trace_ms ok /. 1000.)
