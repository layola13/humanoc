(* hb_eevee_core probe driver (OCaml 4.14.1): compile standalone
   with rattle --unproved against the precompiled std
   (tools/rattle_std.ml, user rule 2026-12-31), run selftest,
   then execute a full frame on the CPU-reference executor and
   verify the PPM artefact under build/ (never preview/; bob
   traced remains the sole acceptance truth).
   Usage from repo root: ocaml -I tools crates/hb_eevee_core/probe.ml *)
#use "rattle_std.ml";;
let getenv_or k d = try Sys.getenv k with Not_found -> d
let home = getenv_or "HOME" ""
let rattle = getenv_or "RATTLE" (home ^ "/workspace/rattle/rattle")
let lib = getenv_or "RATTLE_SRC" (home ^ "/workspace/rattle-src/rattle")
          ^ "/library"
let run args =
  Printf.printf "+ %s\n%!" (String.concat " " args);
  let code =
    Sys.command (String.concat " " (List.map Filename.quote args))
  in
  if code <> 0 then exit code

(* Verify the PPM on disk: P6 header, exact byte size,
   non-constant pixels with a sane mean. *)
let verify_ppm path w h =
  let ic = open_in_bin path in
  let len = in_channel_length ic in
  let data = Bytes.create len in
  really_input ic data 0 len;
  close_in ic;
  let header = Printf.sprintf "P6\n%d %d\n255\n" w h in
  let hlen = String.length header in
  if len <> hlen + w * h * 3 then
    failwith (Printf.sprintf "ppm size %d, expected %d"
                len (hlen + w * h * 3));
  if Bytes.sub_string data 0 hlen <> header then
    failwith "ppm header mismatch";
  let seen = Array.make 256 false in
  let sum = ref 0 in
  for i = hlen to len - 1 do
    let b = Char.code (Bytes.get data i) in
    seen.(b) <- true;
    sum := !sum + b
  done;
  let distinct =
    Array.fold_left (fun n s -> if s then n + 1 else n) 0 seen
  in
  let mean = float_of_int !sum /. float_of_int (w * h * 3) /. 255.0 in
  Printf.printf
    "probe ppm verified: %s %dx%d bytes %d distinct_byte_values %d \
     mean %.4f\n%!"
    path w h len distinct mean;
  if distinct < 64 then failwith "ppm nearly constant";
  if mean <= 0.05 || mean >= 0.95 then failwith "ppm mean out of range"

let () =
  let out_bin = Filename.temp_file "hb_eevee_core_probe" "" in
  let args =
    [ rattle; "build"; "--crate-name"; "hb_eevee_core_probe";
      "--output"; out_bin; "--unproved";
      "--library-crates"; Rattle_std.library_crates ]
    @ Rattle_std.specs ~rattle ~lib
    @ [ "hb_eevee_core_probe=crates/hb_eevee_core/src/main.rt,core,std" ]
  in
  run args;
  run [ out_bin ];
  let ppm = "build/eevee_core_probe.ppm" in
  run [ out_bin; "render"; ppm; "320"; "240"; "64"; "0.0" ];
  verify_ppm ppm 320 240;
  print_endline
    "probe ok: hb_eevee_core selftest + executor frame passed \
     (CPU reference; GPU BLOCKED, bob traced sole acceptance)"
