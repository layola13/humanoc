(* gpu-scene package driver (OCaml glue, spawned by
   tools/humanoc.ml example/render --gpu-scene-out).
   Usage: ocaml tools/gpu_scene_driver.ml --hb-cli PATH
     --project FILE.humanoc --out FILE.json --size WxH [--gen]
   --gen runs the project dir's gen.ml first (render form;
   example form passes the Extract output with GLBs staged).
   Then hb_cli gpu-scene-export runs with cwd = project dir,
   project text on stdin; it writes the humanoc-gpu-scene/2
   package + part GLBs beside it, consumer-gate validated on
   write and read-back. Nothing is rendered; bob is never
   spawned as a fallback. Unknown flags/bad paths fail loudly
   (exit 2), child failures propagate. *)
#load "unix.cma";;

let fail code fmt =
  Printf.ksprintf
    (fun msg -> prerr_endline ("gpu_scene_driver: " ^ msg); exit code)
    fmt

let file_exists p = try Sys.file_exists p with _ -> false

let read_file p =
  let ic = open_in_bin p in
  let buf = Buffer.create 4096 in
  (try while true do Buffer.add_channel buf ic 4096 done
   with End_of_file -> ());
  close_in ic;
  Buffer.contents buf

let write_file p text =
  let oc = open_out_bin p in
  output_string oc text;
  close_out oc

(* Run argv in cwd, stdin from a temp file, inherit stdout/stderr.
   No shell: fork + exec with an argv array. *)
let run cwd stdin_text argv =
  let tmp = Filename.temp_file "gpu-scene" ".in" in
  write_file tmp stdin_text;
  flush stdout; flush stderr;
  let pid = Unix.fork () in
  if pid = 0 then begin
    (try
       Unix.chdir cwd;
       let fd = Unix.openfile tmp [ Unix.O_RDONLY ] 0 in
       Unix.dup2 fd Unix.stdin;
       let args = Array.of_list argv in
       let prog = List.hd argv in
       if String.contains prog '/' then Unix.execv prog args
       else Unix.execvp prog args
     with Unix.Unix_error (err, _, _) ->
       prerr_endline ("gpu_scene_driver: cannot exec "
                      ^ List.hd argv ^ ": " ^ Unix.error_message err));
    Unix._exit 127
  end;
  let _, status = Unix.waitpid [] pid in
  (try Sys.remove tmp with _ -> ());
  match status with
  | Unix.WEXITED n -> n
  | Unix.WSIGNALED s -> 128 + s
  | Unix.WSTOPPED s -> 128 + s

let () =
  let hb_cli = ref None in
  let project = ref None in
  let out_path = ref None in
  let size = ref None in
  let gen = ref false in
  let set_once what slot v =
    match !slot with
    | Some _ -> fail 2 "duplicate flag: %s" what
    | None -> slot := Some v in
  let rec parse = function
    | [] -> ()
    | "--hb-cli" :: v :: rest -> set_once "--hb-cli" hb_cli v; parse rest
    | "--project" :: v :: rest -> set_once "--project" project v; parse rest
    | "--out" :: v :: rest -> set_once "--out" out_path v; parse rest
    | "--size" :: v :: rest -> set_once "--size" size v; parse rest
    | "--gen" :: rest ->
        if !gen then fail 2 "duplicate flag: --gen";
        gen := true; parse rest
    | [ ("--hb-cli" | "--project" | "--out" | "--size") as f ] ->
        fail 2 "flag needs a value: %s" f
    | arg :: _ -> fail 2 "unknown argument: %s" arg
  in
  parse (List.tl (Array.to_list Sys.argv));
  let need what = function
    | Some v -> v
    | None -> fail 2 "missing %s" what in
  let hb_cli = need "--hb-cli" !hb_cli in
  let project = need "--project" !project in
  let out_path = need "--out" !out_path in
  let size = need "--size" !size in
  (match String.split_on_char 'x' size with
   | [ w; h ] ->
       let ok s =
         s <> "" && String.for_all (fun c -> c >= '0' && c <= '9') s
         && int_of_string s > 0 in
       if not (ok w && ok h) then fail 2 "--size must be WxH: %s" size
   | _ -> fail 2 "--size must be WxH: %s" size);
  if not (Filename.check_suffix project ".humanoc") then
    fail 2 "--project must name a .humanoc file: %s" project;
  if not (Filename.check_suffix out_path ".json") then
    fail 2 "--out must name a .json file: %s" out_path;
  if List.mem "preview" (String.split_on_char '/' out_path) then
    fail 2 "--out must not land in preview/: %s" out_path;
  if String.contains hb_cli '/' && not (file_exists hb_cli) then
    fail 1 "hb_cli not found: %s" hb_cli;
  let project_abs =
    if Filename.is_relative project then
      Filename.concat (Sys.getcwd ()) project
    else project in
  let project_dir = Filename.dirname project_abs in
  if !gen then begin
    let gen_ml = Filename.concat project_dir "gen.ml" in
    if file_exists gen_ml then begin
      Printf.printf "+ (cd %s && ocaml gen.ml)\n%!" project_dir;
      let code = run project_dir "" [ "ocaml"; "gen.ml" ] in
      if code <> 0 then fail code "ocaml gen.ml failed (exit %d)" code
    end
  end;
  if not (file_exists project_abs) then
    fail 1 "project file not found: %s" project_abs;
  let abs_out =
    if Filename.is_relative out_path then
      Filename.concat (Sys.getcwd ()) out_path
    else out_path in
  Printf.printf "+ %s gpu-scene-export --out %s --size %s (cwd %s)\n%!"
    hb_cli abs_out size project_dir;
  let code =
    run project_dir (read_file project_abs)
      [ hb_cli; "gpu-scene-export"; "--out"; abs_out; "--size"; size ] in
  if code <> 0 then
    fail code "hb_cli gpu-scene-export failed (exit %d)" code;
  if not (file_exists abs_out) then
    fail 1 "gpu-scene-export reported ok but wrote no %s" abs_out;
  Printf.printf
    "gpu-scene-out ok: %s (nothing rendered, no bob fallback)\n%!" abs_out
