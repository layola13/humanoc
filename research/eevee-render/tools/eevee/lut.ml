(* SPDX-FileCopyrightText: 2027 EEVEE Rattle port contributors
   SPDX-License-Identifier: GPL-2.0-or-later
   Run with OCaml 4.14.1 and str.cma. No floating point conversion occurs. *)
let sha = "0b1a7e06ba6e68b1676ff6a9835ed1923fa5b18a"
let read p = let c = open_in_bin p in let s = really_input_string c (in_channel_length c) in close_in c; s
let write p s = let c = open_out_bin p in output_string c s; close_out c
let () =
  let source = read Sys.argv.(1) in
  let declaration = Str.regexp "const float \\([a-zA-Z0-9_]+\\)\\(\\[[^=]+\\) = {" in
  let number = Str.regexp "[-+]?[0-9]+\\(\\.[0-9]*\\)?\\([eE][-+]?[0-9]+\\)?f?" in
  let manifest = Buffer.create 2048 in
  Buffer.add_string manifest ("source\titem\tSHA\tvalues\n");
  let rec items pos =
    match (try Some (Str.search_forward declaration source pos) with Not_found -> None) with
    | None -> ()
    | Some start ->
      let name = Str.matched_group 1 source in
      let dims = Str.matched_group 2 source in
      let body_start = Str.match_end () in
      let finish = Str.search_forward (Str.regexp_string "};") source body_start in
      let body = String.sub source body_start (finish - body_start) in
      let rec numbers pos acc =
        match (try Some (Str.search_forward number body pos) with Not_found -> None) with
        | None -> List.rev acc
        | Some _ -> let token = Str.matched_string body in let next = Str.match_end () in
          let token = if token.[String.length token - 1] = 'f' then String.sub token 0 (String.length token - 1) else token in
          numbers next (token :: acc)
      in
      let values = numbers 0 [] in
      let dimension_re = Str.regexp "\\[\\([^]]+\\)\\]" in
      let rec dimensions pos acc =
        match (try Some (Str.search_forward dimension_re dims pos) with Not_found -> None) with
        | None -> List.rev acc
        | Some _ -> let d = Str.matched_group 1 dims in let next = Str.match_end () in
          dimensions next ((if d = "UTIL_SHEEN_TEX_SIZE" then 32 else int_of_string d) :: acc)
      in
      let sizes = dimensions 0 [] in
      let count = List.fold_left ( * ) 1 sizes in
      if count <> List.length values then failwith (name ^ ": dimension/value mismatch");
      let header = "// SPDX-FileCopyrightText: 2023 Blender Authors\n// SPDX-License-Identifier: GPL-2.0-or-later\n// eevee_lut.cc " ^ name ^ " @ " ^ sha ^ "\n// Original dimensions: " ^ dims ^ "; flattened row-major, exact decimal tokens.\n" in
      let text = header ^ "pub const " ^ String.uppercase_ascii name ^ ": [f32; " ^ string_of_int count ^ "] = [\n" ^ String.concat ",\n" values ^ "\n];\n" in
      let output = Sys.argv.(2) ^ "/" ^ name ^ ".rt" in
      write output text;
      (* Roundtrip compare serialized tokens; do not accept an abbreviated table. *)
      let result = read output in
      let payload_start = Str.search_forward (Str.regexp_string "= [\n") result 0 + 4 in
      let payload_end = Str.search_forward (Str.regexp_string "\n];") result payload_start in
      let recovered = Str.split (Str.regexp ",\n") (String.sub result payload_start (payload_end - payload_start)) in
      if recovered <> values then failwith (name ^ ": roundtrip mismatch");
      Buffer.add_string manifest ("source/blender/draw/engines/eevee/eevee_lut.cc\t" ^ name ^ "\t" ^ sha ^ "\t" ^ string_of_int count ^ "\n");
      Printf.printf "%s: %d exact values verified\n" name count;
      items (finish + 2)
  in items 0;
  write (Sys.argv.(2) ^ "/lut-map.tsv") (Buffer.contents manifest)
