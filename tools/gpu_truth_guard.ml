(* gpu_truth_guard: executable anti-dual-truth guard for the GPU
   realtime preview backend (AGENTS.md GPU section, GPU_EVAL
   section 2.3, docs/GPU_SPIKE.md).

   Dual acceptance evidence (user 2027-01-01): bob traced
   preview AND PlayCanvas-render (pc-render) images are both
   registered acceptance evidence, compared side by side.
   pc-render images live under build/pc-render/ with a
   provenance sidecar (device named, SwiftShader labelled a
   CPU Vulkan implementation, not a real GPU); they must
   never impersonate the bob surface: GPU/pc-render frames
   must never enter preview/, the gallery, the similarity
   ledger or bob verify. This guard checks the parts that
   can be checked mechanically:

   1. preview/ holds no GPU-source image: no PPM/PGM/BMP/TGA
      (the hb_gpu probe emits PPM; bob previews are PNG), and no
      PNG whose tEXt/iTXt/zTXt text chunks carry a GPU provenance
      marker (hb_gpu / swiftshader / vulkan / gpu-clear / gpu
      frame). Example names like shader_gpu_* are bob renders and
      are NOT flagged: only provenance markers count.
   1b. preview/ holds no render intermediates either (AGENTS.md:
      GLB/gif/mp4/.pipe/.staging never land in preview/, cleaned
      before commit): no .glb/.gltf/.obj/.gif/.mp4/.y4m/.webm/
      .mov/.pipe file and nothing under a .staging/ tree.
      Found live 2027-01-01 line7 recheck (preview/png/.staging
      GLBs + mount.pipe outside both guards); disk_guard tier1
      is the cleanup path.
   2. The ledger/gallery surfaces (docs/SIMILARITY.md,
      preview/README.md, preview/gallery.html, preview/index.html,
      preview/examples_list.txt) carry no line crediting a GPU
      frame/render/preview as a source. Lines stating the
      prohibition itself (never / forbidden / ...) are exempt.
   3. tools/humanoc.ml still rejects `gpu --out` paths landing in
      preview/ and still defaults the probe PPM under build/.
   4. build/pc-render/ pc-render evidence, when present, carries
      its provenance sidecar (.txt naming pc-render evidence,
      the device, and the not-preview caliber); PPMs without a
      sidecar are unregistered frames and fire. Ledger lines
      crediting pc-render as parallel/alongside evidence are
      exempt; crediting it as the similarity/preview source
      still fires.

   Usage:
     ocaml tools/gpu_truth_guard.ml [repo-root]
     ocaml tools/gpu_truth_guard.ml --selftest
   Exit 0 = clean (counts printed), 1 = violations (each printed
   loudly), 2 = usage / missing surface. --selftest builds
   throwaway fixtures under /tmp and proves the negative probes
   fire (PPM in preview, GPU-marked PNG text chunk, GPU-credited
   ledger line) and the clean fixture passes. *)
#load "unix.cma";;

let violations = ref []
let violate fmt =
  Printf.ksprintf (fun m -> violations := m :: !violations) fmt

let lower = String.lowercase_ascii

let contains hay needle =
  let lh = String.length hay and ln = String.length needle in
  if ln = 0 then true
  else begin
    let found = ref false in
    let i = ref 0 in
    while not !found && !i + ln <= lh do
      if String.sub hay !i ln = needle then found := true else incr i
    done;
    !found
  end

let contains_ci hay needle = contains (lower hay) (lower needle)

(* Strong provenance markers only. Bare "gpu" is deliberately not
   a marker: shader_gpu_* examples and "GPU shader mechanism
   blocked" ledger notes are legitimate bob-side records. *)
let image_markers =
  [ "hb_gpu"; "swiftshader"; "vulkan"; "gpu-clear"; "gpu frame";
    "fastpl";
    "gpu\xe5\xb8\xa7"; "gpu \xe5\xb8\xa7" ]

let ledger_markers =
  image_markers
  @ [ "gpu\xe6\xb8\xb2\xe6\x9f\x93"; "gpu \xe6\xb8\xb2\xe6\x9f\x93";
      "gpu render"; "gpu\xe9\xa2\x84\xe8\xa7\x88";
      "gpu \xe9\xa2\x84\xe8\xa7\x88"; "gpu preview";
      "gpu\xe6\x9d\xa5\xe6\xba\x90"; "gpu \xe6\x9d\xa5\xe6\xba\x90" ]

(* A line stating the prohibition is not a credit. *)
let prohibition_markers =
  [ "\xe6\xb0\xb8\xe4\xb8\x8d"; "\xe7\xa6\x81\xe6\xad\xa2";
    "\xe4\xb8\x8d\xe5\xbe\x97"; "\xe4\xb8\x8d\xe8\xbf\x9b";
    "never"; "forbidden"; "must not" ]

(* A line registering pc-render as parallel evidence
   alongside bob (dual-evidence caliber) is not a
   preview/similarity credit. *)
let parallel_evidence_markers =
  [ "alongside"; "parallel evidence";
    "\xe5\xb9\xb6\xe5\x88\x97"; (* binglie *)
    "\xe5\xaf\xb9\xe7\x85\xa7" (* duizhao *) ]

let read_file p =
  let ic = open_in_bin p in
  let buf = Buffer.create 4096 in
  (try while true do Buffer.add_channel buf ic 8192 done
   with End_of_file -> ());
  close_in ic;
  Buffer.contents buf

let is_dir p = try Sys.is_directory p with _ -> false

let rec walk dir acc =
  if is_dir dir then
    Array.fold_left
      (fun acc name -> walk (Filename.concat dir name) acc)
      acc (Sys.readdir dir)
  else dir :: acc

let has_suffix_ci p suffix =
  contains_ci (Filename.basename p) suffix
  && String.length p >= String.length suffix
  && lower (String.sub p (String.length p - String.length suffix)
              (String.length suffix)) = lower suffix

(* PNG chunk walk: signature, then length/type/data/crc records.
   Text chunks are scanned raw; a zTXt keyword sits before the
   compressed payload, so keyword-level provenance is still seen.
   Compressed payload text is not decoded (no zlib in the stdlib
   script surface) -- registered residual in docs/GPU_SPIKE.md. *)
let check_png path =
  let data = read_file path in
  let n = String.length data in
  let sig_ok =
    n >= 8
    && String.sub data 0 8 = "\x89PNG\r\n\x1a\n"
  in
  if not sig_ok then violate "%s: not a PNG (bad signature)" path
  else begin
    let pos = ref 8 in
    let stop = ref false in
    while not !stop && !pos + 8 <= n do
      let len =
        (Char.code data.[!pos] lsl 24)
        lor (Char.code data.[!pos + 1] lsl 16)
        lor (Char.code data.[!pos + 2] lsl 8)
        lor Char.code data.[!pos + 3]
      in
      let typ = String.sub data (!pos + 4) 4 in
      if len < 0 || !pos + 12 + len > n then begin
        violate "%s: truncated PNG chunk %s" path typ;
        stop := true
      end else begin
        if typ = "tEXt" || typ = "iTXt" || typ = "zTXt" then begin
          let text = String.sub data (!pos + 8) len in
          List.iter
            (fun m ->
               if contains_ci text m then
                 violate
                   "%s: PNG %s chunk carries GPU provenance marker %S \
                    (GPU frame in preview/ = dual truth)"
                   path typ m)
            image_markers
        end;
        if typ = "IEND" then stop := true;
        pos := !pos + 12 + len
      end
    done
  end

let check_preview root =
  let preview = Filename.concat root "preview" in
  if not (is_dir preview) then begin
    violate "%s: preview/ missing" preview;
    (0, 0)
  end else begin
    let files = walk preview [] in
    let pngs = ref 0 in
    let intermediate_suffixes =
      [ ".glb"; ".gltf"; ".obj"; ".gif"; ".mp4"; ".y4m";
        ".webm"; ".mov"; ".pipe" ] in
    List.iter
      (fun p ->
         if has_suffix_ci p ".ppm" || has_suffix_ci p ".pgm"
            || has_suffix_ci p ".bmp" || has_suffix_ci p ".tga"
         then
           violate
             "%s: non-PNG image in preview/ (hb_gpu probe emits PPM; \
              bob previews are PNG -- GPU artefact must not land here)"
             p
         else if contains p "/.staging/"
                 || List.exists (has_suffix_ci p)
                      intermediate_suffixes
         then
           violate
             "%s: render intermediate in preview/ (GLB/media/pipe/\
              .staging never land in preview/; clean via \
              disk_guard tier1 --only)"
             p
         else if has_suffix_ci p ".png" then begin
           incr pngs;
           check_png p
         end)
      files;
    (!pngs, List.length files)
  end

let check_ledger root =
  let surfaces =
    [ "docs/SIMILARITY.md"; "preview/README.md";
      "preview/gallery.html"; "preview/index.html";
      "preview/examples_list.txt" ]
  in
  let lines_checked = ref 0 in
  List.iter
    (fun rel ->
       let p = Filename.concat root rel in
       if not (Sys.file_exists p) then
         violate "%s: ledger/gallery surface missing" p
       else begin
         let text = read_file p in
         List.iteri
           (fun i line ->
              incr lines_checked;
              let exempt =
                List.exists (contains_ci line) prohibition_markers
                || (contains_ci line "pc-render"
                    && List.exists (contains_ci line)
                         parallel_evidence_markers)
              in
              if not exempt then
                List.iter
                  (fun m ->
                     if contains_ci line m then
                       violate
                         "%s:%d: ledger/gallery credits GPU source \
                          (marker %S): %s"
                         rel (i + 1) m line)
                  ledger_markers)
           (String.split_on_char '\n' text)
       end)
    surfaces;
  !lines_checked

let check_entry root =
  let p = Filename.concat root "tools/humanoc.ml" in
  if not (Sys.file_exists p) then
    violate "%s: driver missing, gpu entry guard unverifiable" p
  else begin
    let text = read_file p in
    if not (contains text "--out must not land in preview/") then
      violate
        "%s: gpu --out preview/ rejection missing (negative probe \
         `gpu --out preview/x.ppm` must fail loudly)"
        p;
    if not (contains text "reject_gpu_preview_out ~what:\"FASTPL\"") then
      violate
        "%s: --fastpl preview/ rejection missing (fastpl frames \
         are not acceptance evidence)"
        p;
    if not (contains text "build/gpu-clear.ppm") then
      violate "%s: gpu default PPM no longer under build/" p
  end

(* pc-render evidence surface: build/pc-render/*.ppm
   must carry a provenance sidecar .txt in the same
   directory naming the caliber. Absent directory is
   clean (evidence is generated, not committed). *)
let check_pc_render root =
  let dir = Filename.concat root "build/pc-render" in
  if not (is_dir dir) then 0
  else begin
    let files = walk dir [] in
    let ppms =
      List.filter (fun p -> has_suffix_ci p ".ppm") files
    in
    if ppms <> [] then begin
      let sidecars =
        List.filter (fun p -> has_suffix_ci p ".txt") files
      in
      let provenanced =
        List.exists
          (fun p ->
             let text = read_file p in
             contains_ci text "pc-render evidence"
             && contains_ci text "device:"
             && contains_ci text "not preview")
          sidecars
      in
      if not provenanced then
        violate
          "%s: %d pc-render PPM(s) without provenance sidecar \
           (.txt naming pc-render evidence, device, not-preview \
           caliber); unregistered frames fire"
          dir (List.length ppms)
    end;
    List.length ppms
  end

let run root =
  violations := [];
  let (pngs, files) = check_preview root in
  let lines = check_ledger root in
  check_entry root;
  let pc_render = check_pc_render root in
  (List.rev !violations, pngs, files, lines, pc_render)

(* ---------- selftest fixtures ---------- *)

let write_file p text =
  let oc = open_out_bin p in
  output_string oc text;
  close_out oc

let rec mkdir_p p =
  if p <> "" && p <> "." && not (is_dir p) then begin
    mkdir_p (Filename.dirname p);
    try Unix.mkdir p 0o755 with Unix.Unix_error (Unix.EEXIST, _, _) -> ()
  end

let png_chunk typ data =
  let len = String.length data in
  let hdr =
    String.init 4 (fun i -> Char.chr ((len lsr (24 - 8 * i)) land 0xff))
  in
  hdr ^ typ ^ data ^ "\x00\x00\x00\x00"

let fixture_png text_opt =
  "\x89PNG\r\n\x1a\n"
  ^ png_chunk "IHDR" (String.make 13 '\x00')
  ^ (match text_opt with
     | Some t -> png_chunk "tEXt" t
     | None -> "")
  ^ png_chunk "IEND" ""

let make_fixture base ~ppm ~marked_png ~ledger_line ~fastpl_reject
    ~intermediate ~pc_render =
  ignore (Sys.command ("rm -rf " ^ Filename.quote base));
  mkdir_p (Filename.concat base "preview/png");
  mkdir_p (Filename.concat base "docs");
  mkdir_p (Filename.concat base "tools");
  write_file (Filename.concat base "preview/png/fog.png")
    (fixture_png
       (if marked_png then Some "Source\x00hb_gpu"
        else Some "Source\x00bob traced"));
  if ppm then
    write_file (Filename.concat base "preview/png/gpu-clear.ppm")
      "P6\n1 1\n255\n\x00\x00\x00";
  if intermediate then begin
    mkdir_p (Filename.concat base "preview/png/.staging");
    write_file
      (Filename.concat base "preview/png/.staging/scene.glb")
      "staged"
  end;
  write_file (Filename.concat base "docs/SIMILARITY.md")
    ("| fog | 90 | bob |\n" ^ ledger_line ^ "\n");
  write_file (Filename.concat base "preview/README.md")
    "GPU \xe5\xb8\xa7\xe6\xb0\xb8\xe4\xb8\x8d\xe8\xbf\x9b preview\n";
  write_file (Filename.concat base "preview/gallery.html") "<html>\n";
  write_file (Filename.concat base "preview/index.html") "<html>\n";
  write_file (Filename.concat base "preview/examples_list.txt") "fog\n";
  write_file (Filename.concat base "tools/humanoc.ml")
    ("gpu --out must not land in preview/ build/gpu-clear.ppm\n"
     ^ if fastpl_reject then
         "reject_gpu_preview_out ~what:\"FASTPL\" out_dir\n"
       else "");
  if pc_render > 0 then begin
    mkdir_p (Filename.concat base "build/pc-render");
    write_file
      (Filename.concat base "build/pc-render/lit-draw-lit.ppm")
      "P6\n1 1\n255\n\x00\x00\x00";
    if pc_render = 1 then
      write_file
        (Filename.concat base "build/pc-render/lit-draw.txt")
        "pc-render evidence\ndevice: SwiftShader Device\n\
         caliber: alongside bob; not preview/\n"
  end

let selftest () =
  let base =
    Printf.sprintf "/tmp/gpu_truth_guard_selftest_%d" (Unix.getpid ())
  in
  let cases =
    [ ("clean fixture passes", false, false, "", true, false, 0, 0);
      ("PPM in preview fires", true, false, "", true, false, 0, 1);
      ("GPU-marked PNG text fires", false, true, "", true,
       false, 0, 1);
      ("GPU-credited ledger line fires", false, false,
       "| fog | 90 | swiftshader frame |", true, false, 0, 1);
      ("fastpl preview rejection missing fires", false, false,
       "", false, false, 0, 1);
      ("preview staging intermediate fires", false, false, "",
       true, true, 0, 1);
      ("pc-render with sidecar passes", false, false,
       "| fog | pc-render alongside bob |", true, false, 1, 0);
      ("pc-render without sidecar fires", false, false, "",
       true, false, 2, 1) ]
  in
  let failed = ref 0 in
  List.iter
    (fun (name, ppm, marked, ledger, fastpl_reject, intermediate,
          pc_render, expect) ->
       make_fixture base ~ppm ~marked_png:marked ~ledger_line:ledger
         ~fastpl_reject ~intermediate ~pc_render;
       let (v, _, _, _, _) = run base in
       let ok = List.length v = expect in
       Printf.printf "selftest %-32s violations=%d expect=%d %s\n%!"
         name (List.length v) expect (if ok then "ok" else "FAIL");
       List.iter (Printf.printf "  violation: %s\n%!") v;
       if not ok then incr failed)
    cases;
  ignore (Sys.command ("rm -rf " ^ Filename.quote base));
  if !failed > 0 then begin
    prerr_endline "gpu_truth_guard selftest: FAIL";
    exit 1
  end;
  print_endline "gpu_truth_guard selftest: ok (8/8)"

let () =
  let args = List.tl (Array.to_list Sys.argv) in
  match args with
  | [ "--selftest" ] -> selftest ()
  | [] | [ _ ] ->
      let root =
        match args with
        | [ r ] -> r
        | _ ->
            let dir = Filename.dirname Sys.argv.(0) in
            let dir =
              if Filename.is_relative dir
              then Filename.concat (Sys.getcwd ()) dir
              else dir
            in
            Filename.dirname dir
      in
      let (v, pngs, files, lines, pc_render) = run root in
      if v = [] then
        Printf.printf
          "gpu_truth_guard: ok root=%s preview_png=%d preview_files=%d \
           ledger_lines=%d pc_render_ppm=%d violations=0 \
           (bob traced + pc-render dual evidence, preview bob-only)\n%!"
          root pngs files lines pc_render
      else begin
        List.iter
          (fun m -> prerr_endline ("gpu_truth_guard VIOLATION: " ^ m))
          v;
        Printf.eprintf "gpu_truth_guard: FAIL violations=%d\n%!"
          (List.length v);
        exit 1
      end
  | _ ->
      prerr_endline
        "usage: ocaml tools/gpu_truth_guard.ml [repo-root|--selftest]";
      exit 2
