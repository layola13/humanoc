(* playcanvas_hdr pc-render driver (OCaml glue).
   Run from the repo root:
     ocaml -I tools \
       examples/playcanvas_hdr/pc_render/build_pc_render.ml \
       <out_dir>
   Steps, each timed and reported:
     1. extract   extract_scene.ml: baked GLBs -> scene.bin
     2. compile   tools/gpu_build.ml (hb_pc_spirv /
                  hb_pc_graphics / hb_gpu, cached) + this
                  example's pc_render_hdr crate (Rattle
                  --unproved, precompiled std .rti, imports/
                  image/link chain like gpu_build)
     3. run       pc_render_hdr on SwiftShader (ICD pinned
                  when present), phase markers timestamped
                  as they arrive: scene-loaded / assembled /
                  lowered / linked / device-up / uploaded /
                  submitted / drawn / done. Lowering time =
                  assembled->lowered, draw time =
                  submitted->drawn (queue submit + fence wait,
                  includes texture upload copies recorded in
                  the same command buffer).
     4. png       PPM -> hdr_pc_render.png (stored-deflate
                  PNG writer) + side-by-side composite with
                  the bob preview (left pc-render, right
                  bob traced preview, decoded via ffmpeg;
                  comparison only, bob stays acceptance).
   Outputs in <out_dir>: hdr_pc_render.png,
   hdr_pc_vs_bob.png, timing.txt. Generated files never
   enter the repo. *)
#load "unix.cma";;
#use "rattle_std.ml";;

let fail fmt =
  Printf.ksprintf
    (fun m -> prerr_endline ("build_pc_render: " ^ m); exit 2)
    fmt

let getenv_or k d = try Sys.getenv k with Not_found -> d
let home = getenv_or "HOME" ""
let rattle = getenv_or "RATTLE" (home ^ "/workspace/rattle/rattle")
let src = getenv_or "RATTLE_SRC" (home ^ "/workspace/rattle-src/rattle")
let lib = src ^ "/library"
let cc = getenv_or "CC" "cc"

let now () = Unix.gettimeofday ()
let timings : (string * float) list ref = ref []
let timed name f =
  let t0 = now () in
  let r = f () in
  let dt = now () -. t0 in
  timings := (name, dt) :: !timings;
  Printf.printf "timing %s %.3fs\n%!" name dt;
  r

let run args =
  Printf.printf "+ %s\n%!" (String.concat " " args);
  let code =
    Sys.command (String.concat " " (List.map Filename.quote args)) in
  if code <> 0 then
    fail "command failed (exit %d): %s" code
      (String.concat " " args)

let read_bin p =
  let ic = open_in_bin p in
  let d = really_input_string ic (in_channel_length ic) in
  close_in ic; d

(* ---- PNG writer (RGB8, stored deflate) ---- *)
let crc_table =
  Array.init 256 (fun n ->
    let c = ref n in
    for _ = 1 to 8 do
      c := if !c land 1 <> 0 then 0xEDB88320 lxor (!c lsr 1)
           else !c lsr 1
    done; !c)
let crc32 s =
  let c = ref 0xFFFFFFFF in
  String.iter (fun ch ->
    c := crc_table.((!c lxor Char.code ch) land 0xFF)
         lxor (!c lsr 8)) s;
  !c lxor 0xFFFFFFFF
let adler32 s =
  let a = ref 1 and b = ref 0 in
  String.iter (fun ch ->
    a := (!a + Char.code ch) mod 65521;
    b := (!b + !a) mod 65521) s;
  (!b lsl 16) lor !a
let be32 n =
  String.init 4 (fun i -> Char.chr ((n lsr (24 - 8 * i)) land 0xFF))
let write_png path w h rgb =
  if String.length rgb <> w * h * 3 then
    fail "write_png %s: %d bytes for %dx%d" path
      (String.length rgb) w h;
  let raw = Buffer.create (h * (1 + 3 * w)) in
  for y = 0 to h - 1 do
    Buffer.add_char raw '\000';
    Buffer.add_substring raw rgb (y * 3 * w) (3 * w)
  done;
  let raw = Buffer.contents raw in
  let z = Buffer.create (String.length raw + 64) in
  Buffer.add_string z "\x78\x01";
  let n = String.length raw in
  let rec blocks i =
    let len = min 65535 (n - i) in
    Buffer.add_char z (if i + len >= n then '\001' else '\000');
    Buffer.add_char z (Char.chr (len land 0xFF));
    Buffer.add_char z (Char.chr ((len lsr 8) land 0xFF));
    let nlen = len lxor 0xFFFF in
    Buffer.add_char z (Char.chr (nlen land 0xFF));
    Buffer.add_char z (Char.chr ((nlen lsr 8) land 0xFF));
    Buffer.add_substring z raw i len;
    if i + len < n then blocks (i + len) in
  blocks 0;
  Buffer.add_string z (be32 (adler32 raw));
  let oc = open_out_bin path in
  let chunk typ data =
    output_string oc (be32 (String.length data));
    output_string oc typ;
    output_string oc data;
    output_string oc (be32 (crc32 (typ ^ data))) in
  output_string oc "\x89PNG\r\n\x1a\n";
  chunk "IHDR"
    (be32 w ^ be32 h ^ "\x08\x02\x00\x00\x00");
  chunk "IDAT" (Buffer.contents z);
  chunk "IEND" "";
  close_out oc

let parse_ppm path =
  let d = read_bin path in
  (* P6\n854 480\n255\n *)
  let nl1 = String.index d '\n' in
  if String.sub d 0 nl1 <> "P6" then fail "%s not P6 PPM" path;
  let nl2 = String.index_from d (nl1 + 1) '\n' in
  let dims =
    String.split_on_char ' '
      (String.sub d (nl1 + 1) (nl2 - nl1 - 1)) in
  let (w, h) =
    match dims with
    | [a; b] -> (int_of_string a, int_of_string b)
    | _ -> fail "%s bad PPM dims" path in
  let nl3 = String.index_from d (nl2 + 1) '\n' in
  (w, h, String.sub d (nl3 + 1) (String.length d - nl3 - 1))

let () =
  let out_dir =
    match List.tl (Array.to_list Sys.argv) with
    | [d] -> d
    | _ -> fail "usage: build_pc_render.ml <out_dir>" in
  run ["mkdir"; "-p"; out_dir];
  run ["mkdir"; "-p"; "build/pc-render-hdr"];
  let scene_bin = "build/pc-render-hdr/scene.bin" in
  timed "extract" (fun () ->
    run ["ocaml";
         "examples/playcanvas_hdr/pc_render/extract_scene.ml";
         "examples/playcanvas_hdr"; scene_bin]);
  timed "compile_deps_gpu_build" (fun () ->
    run ["ocaml"; "-I"; "tools"; "tools/gpu_build.ml"]);
  (* pc_render_hdr crate against gpu-obj artifacts. *)
  let obj = "build/pc-render-hdr" in
  let library_crates = "core,os,global,access,alloc,heap,std" in
  let artifact name ext =
    if List.mem name
         ["core"; "os"; "global"; "access"; "alloc"; "heap"; "std"]
    then Rattle_std.artifact name ext
    else "build/gpu-obj/" ^ name ^ ext in
  let deps =
    ["core"; "std"; "hb_pc_spirv"; "hb_pc_graphics"; "hb_gpu"] in
  let dep_args =
    List.concat_map
      (fun d -> ["--interface"; artifact d ".rti";
                 "--codegen-interface"; artifact d ".rtc"])
      deps in
  let root =
    "examples/playcanvas_hdr/pc_render/pc_render_main.rt" in
  let name = "pc_render_hdr" in
  timed "compile_pc_render" (fun () ->
    ignore (Rattle_std.ensure ~rattle ~lib);
    let step s extra =
      run ([rattle; s; "--crate-name"; name;
            "--library-crates"; library_crates] @ extra) in
    step "interface"
      (["--output"; obj ^ "/" ^ name ^ ".rti";
        "--codegen-output"; obj ^ "/" ^ name ^ ".rtc"]
       @ dep_args @ [root]);
    step "bodies"
      (["--output"; obj ^ "/" ^ name ^ ".rtb";
        "--export-output"; obj ^ "/" ^ name ^ ".rtg"]
       @ dep_args @ [root]);
    let transitive =
      ["core"; "os"; "global"; "access"; "alloc"; "heap"; "std";
       "hb_pc_spirv"; "hb_pc_graphics"; "hb_gpu"] in
    step "object"
      (["--output"; obj ^ "/" ^ name ^ ".rts";
        obj ^ "/" ^ name ^ ".rtb"]
       @ List.map (fun d -> artifact d ".rtg") transitive);
    let objects =
      List.map (fun d -> artifact d ".rts") transitive
      @ [obj ^ "/" ^ name ^ ".rts"] in
    run ([rattle; "imports"; "--crate-name"; name;
          "--library-crates"; library_crates;
          "--output"; obj ^ "/" ^ name ^ ".imports.o"] @ objects);
    let vulkan_flag =
      match Sys.getenv_opt "VULKAN_LIB" with
      | Some v -> v
      | None ->
        if List.exists Sys.file_exists
             ["/usr/lib/x86_64-linux-gnu/libvulkan.so";
              "/usr/lib/libvulkan.so";
              "/usr/local/lib/libvulkan.so"]
        then "-lvulkan" else "-l:libvulkan.so.1" in
    run [cc; obj ^ "/" ^ name ^ ".imports.o"; "-o";
         obj ^ "/" ^ name ^ ".image"; vulkan_flag;
         "-lpthread"; "-ldl"; "-lm"];
    run ([rattle; "link"; "--crate-name"; name;
          "--library-crates"; library_crates;
          "--output"; obj ^ "/" ^ name; "--unproved";
          "--image"; obj ^ "/" ^ name ^ ".image"] @ objects));
  (* Run with phase timestamping. *)
  let ppm = obj ^ "/hdr_pc_render.ppm" in
  let icd = "/opt/meta-chromium/vk_swiftshader_icd.json" in
  let env =
    if Sys.file_exists icd
    then [|"VK_ICD_FILENAMES=" ^ icd|]
    else [||] in
  let phases : (string * float) list ref = ref [] in
  timed "run_total" (fun () ->
    let (out_r, out_w) = Unix.pipe () in
    let pid =
      Unix.create_process_env (obj ^ "/" ^ name)
        [|name; scene_bin; ppm; "--dump"|]
        (Array.append (Unix.environment ()) env)
        Unix.stdin out_w out_w in
    Unix.close out_w;
    let ic = Unix.in_channel_of_descr out_r in
    (try
       while true do
         let line = input_line ic in
         Printf.printf "%s\n%!" line;
         if String.length line > 6
            && String.sub line 0 6 = "phase " then begin
           let rest =
             String.sub line 6 (String.length line - 6) in
           let phase =
             match String.split_on_char ' ' rest with
             | p :: _ -> p | [] -> rest in
           phases := (phase, now ()) :: !phases
         end
       done
     with End_of_file -> ());
    close_in ic;
    match Unix.waitpid [] pid with
    | (_, Unix.WEXITED 0) -> ()
    | (_, Unix.WEXITED c) -> fail "pc_render_hdr exit %d" c
    | _ -> fail "pc_render_hdr killed by signal");
  let phase_time p =
    try Some (List.assoc p !phases) with Not_found -> None in
  let phase_dt a b =
    match phase_time a, phase_time b with
    | Some ta, Some tb -> Some (tb -. ta)
    | _ -> None in
  let record name dt =
    match dt with
    | Some v ->
      timings := (name, v) :: !timings;
      Printf.printf "timing %s %.3fs\n%!" name v
    | None -> Printf.printf "timing %s MISSING phase\n%!" name in
  record "lowering_assembled_to_lowered"
    (phase_dt "assembled" "lowered");
  record "link_lowered_to_linked"
    (match phase_time "lowered", phase_time "linked" with
     | Some a, Some b -> Some (b -. a) | _ -> None);
  record "upload_linked_to_uploaded"
    (match phase_time "linked", phase_time "uploaded" with
     | Some a, Some b -> Some (b -. a) | _ -> None);
  record "draw_submitted_to_drawn"
    (match phase_time "submitted", phase_time "drawn" with
     | Some a, Some b -> Some (b -. a) | _ -> None);
  (* PNG + bob composite. *)
  timed "png_and_composite" (fun () ->
    let (w, h, rgb) = parse_ppm ppm in
    if w <> 854 || h <> 480 then
      fail "pc-render frame %dx%d, want 854x480" w h;
    write_png (out_dir ^ "/hdr_pc_render.png") w h rgb;
    let bob_raw = obj ^ "/bob_preview.raw" in
    run ["ffmpeg"; "-v"; "error"; "-y"; "-i";
         "preview/png/playcanvas_hdr.png";
         "-f"; "rawvideo"; "-pix_fmt"; "rgb24"; bob_raw];
    let bob = read_bin bob_raw in
    if String.length bob <> w * h * 3 then
      fail "bob preview raw %d bytes, want %dx%dx3"
        (String.length bob) w h;
    let sep = 8 in
    let cw = w * 2 + sep in
    let comp = Bytes.make (cw * h * 3) '\x40' in
    for y = 0 to h - 1 do
      Bytes.blit_string rgb (y * w * 3) comp (y * cw * 3) (w * 3);
      Bytes.blit_string bob (y * w * 3) comp
        (y * cw * 3 + (w + sep) * 3) (w * 3)
    done;
    write_png (out_dir ^ "/hdr_pc_vs_bob.png") cw h
      (Bytes.to_string comp));
  let oc = open_out (out_dir ^ "/timing.txt") in
  List.iter (fun (name, dt) ->
    Printf.fprintf oc "%s %.3f\n" name dt)
    (List.rev !timings);
  close_out oc;
  Printf.printf "build_pc_render ok -> %s\n%!" out_dir
