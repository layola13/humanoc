(* use_skybox_patch.ml -- line3 useSkybox=false package
   face (2026-12-31): gate the global env IBL term per
   material in the two hand-assembled package fragments
   (package_shader PACKAGE_FRAGMENT_SPIRV and
   package_fog_shader PACKAGE_FOG_FRAGMENT_SPIRV), same
   hand-sync duty as the clearcoat/texture patches
   before it (no glslangValidator on this machine; the
   driver and the SwiftShader frames judge the words).

   The package now carries useSkybox per material
   (Extract face + exporter, additive key in
   humanoc-gpu-scene/2); scene_consume packs the
   stated-false flag into the material mode vec4 spare
   slot mode.w (1 only when useSkybox=false stated,
   0 = unstated/true = PlayCanvas default env-on, so
   pre-useSkybox uniforms keep env). This patch,
   identically in both fragments (anchors pattern-
   searched with old-shape asserts; any mismatch fails
   loudly, writes nothing):
   - after the env intensity select
     (mode > 0.5 ? env3.z : 0), extract mode.w from
     the material mode vec4 (id 98, pinned by the
     alphaMode/alphaCutoff extracts 103/104) and
     resolve, once per fragment:
       env_gate = 1 - mode.w
       intensity_gated = intensity * env_gate
   - every later use of the intensity id (the env
     term's per-channel multiplies: specular +
     clearcoat env lobe + diffuse ambient, all scaled
     by the one intensity) rewires to intensity_gated.
   useSkybox=false therefore kills the whole env term
   (ambient + specular + coat), exactly PlayCanvas
   useSceneEnv=false with no material env of its own;
   direct lights, emissive, background ambient and
   the planar reflection pass (separate composite,
   not env) are untouched, so a planar floor keeps
   its reflection and stops double-counting env
   specular beside it. Unstated/true materials have
   mode.w = 0, gate exactly 1, byte-identical shading.
   +15 words per fragment, bound +3 ids.

   Run from the repo root on the PREVIOUS committed
   words:  ocaml tools/use_skybox_patch.ml
   Re-running on patched words fails the asserts
   (restore the two shader files from git first).
   bob traced remains sole acceptance truth; the fast
   frame never enters preview/ledger/verify. *)

let fail fmt =
  Printf.ksprintf (fun s -> prerr_endline ("use_skybox_patch: " ^ s);
                            exit 1) fmt

let read_all p =
  let ic = open_in_bin p in
  let s = really_input_string ic (in_channel_length ic) in
  close_in ic; s

let write_all p s =
  let oc = open_out_bin p in
  output_string oc s; close_out oc

let split_array file marker =
  let s = read_all file in
  let find sub from =
    let n = String.length s and m = String.length sub in
    let rec go k =
      if k + m > n then fail "%s: marker not found: %s" file sub
      else if String.sub s k m = sub then k else go (k + 1) in
    go from in
  let i = find marker 0 in
  let open_b = find "= &[" i + 4 in
  let j = ref open_b in
  while not (s.[!j] = ']' && s.[!j + 1] = ';') do incr j done;
  let body = String.sub s open_b (!j - open_b) in
  let ws = ref [] in
  let k = ref 0 in
  while !k + 10 <= String.length body do
    if body.[!k] = '0' && body.[!k + 1] = 'x' then begin
      ws := Int32.of_string (String.sub body !k 10) :: !ws;
      k := !k + 10
    end else incr k
  done;
  (String.sub s 0 open_b,
   Array.of_list (List.rev !ws),
   String.sub s !j (String.length s - !j))

let render_words ws =
  let b = Buffer.create (Array.length ws * 14) in
  Array.iteri (fun i w ->
    if i mod 6 = 0 then Buffer.add_string b "\n    ";
    Buffer.add_string b (Printf.sprintf "0x%08lx, " w)) ws;
  Buffer.add_string b "\n";
  Buffer.contents b

(* Instruction list: (word_offset, opcode, operands). *)
let instructions ws =
  let acc = ref [] in
  let i = ref 5 in
  while !i < Array.length ws do
    let word = ws.(!i) in
    let len = Int32.to_int (Int32.shift_right_logical word 16) in
    let op = Int32.to_int (Int32.logand word 0xffffl) in
    if len = 0 then fail "zero-length instruction at word %d" !i;
    let ops = Array.sub ws (!i + 1) (len - 1) in
    acc := (!i, op, ops) :: !acc;
    i := !i + len
  done;
  List.rev !acc

let i32 = Int32.of_int

(* Opcodes used. *)
let op_access_chain = 65
let op_load = 61
let op_composite_extract = 81
let op_fsub = 131
let op_fmul = 133
let op_select = 169
let op_f_ord_gt = 186

let patch file marker =
  let (prefix, ws, suffix) = split_array file marker in
  let bound = Int32.to_int ws.(3) in
  let next = ref bound in
  let fresh () = let id = !next in incr next; i32 id in
  let ins = instructions ws in
  let find_one what pred =
    let hits = List.filter (fun (_, op, ops) -> pred op ops) ins in
    match hits with
    | [h] -> h
    | [] -> fail "%s: anchor not found: %s" file what
    | _ -> fail "%s: anchor not unique: %s" file what in
  (* Material mode vec4 id 98, pinned by its
     alphaMode (103, index 0) and alphaCutoff (104,
     index 1) extracts; mode.w (index 3) is the
     useSkybox stated-false flag and must not be
     extracted yet (re-run guard). *)
  let _ = find_one "alphaMode extract"
    (fun op ops -> op = op_composite_extract
                   && ops.(1) = 103l && ops.(2) = 98l
                   && ops.(3) = 0l) in
  let _ = find_one "alphaCutoff extract"
    (fun op ops -> op = op_composite_extract
                   && ops.(1) = 104l && ops.(2) = 98l
                   && ops.(3) = 1l) in
  let mode_w_hits = List.filter (fun (_, op, ops) ->
    op = op_composite_extract && ops.(2) = 98l
    && ops.(3) = 3l) ins in
  if mode_w_hits <> [] then
    fail "%s: mode.w already extracted (patched words?)" file;
  (* env3 access: member 5 (const 47) of uniform 29,
     then load, extract z (intensity) and w (mode),
     mode > 0.5 select. Walk the instruction list
     from the access chain and assert the shape. *)
  let (env3_at, _, env3_ops) = find_one "env3 access chain"
    (fun op ops -> op = op_access_chain && ops.(2) = 29l
                   && ops.(3) = 47l && Array.length ops = 4) in
  let env3_ptr = env3_ops.(1) in
  let after =
    let rec drop = function
      | [] -> fail "%s: env3 chain truncated" file
      | (at, _, _) :: rest when at = env3_at -> rest
      | _ :: rest -> drop rest in
    drop ins in
  let (load_i, extract_z, extract_w, gt_i, select_i) =
    match after with
    | a :: b :: c :: d :: e :: _ -> (a, b, c, d, e)
    | _ -> fail "%s: env3 chain truncated" file in
  let expect what (at, op, ops) want_op pred =
    if op <> want_op || not (pred ops) then
      fail "%s: env3 chain shape changed at %s (@%d op%d)"
        file what at op in
  expect "load" load_i op_load
    (fun ops -> ops.(0) = 7l && ops.(2) = env3_ptr);
  let env3_vec = (fun (_, _, ops) -> ops.(1)) load_i in
  expect "extract z" extract_z op_composite_extract
    (fun ops -> ops.(0) = 5l && ops.(2) = env3_vec
                && ops.(3) = 2l);
  let intensity_raw = (fun (_, _, ops) -> ops.(1)) extract_z in
  expect "extract w" extract_w op_composite_extract
    (fun ops -> ops.(0) = 5l && ops.(2) = env3_vec
                && ops.(3) = 3l);
  let env_mode = (fun (_, _, ops) -> ops.(1)) extract_w in
  expect "mode gt" gt_i op_f_ord_gt
    (fun ops -> ops.(0) = 10l && ops.(2) = env_mode);
  let mode_gt = (fun (_, _, ops) -> ops.(1)) gt_i in
  expect "intensity select" select_i op_select
    (fun ops -> ops.(0) = 5l && ops.(2) = mode_gt
                && ops.(3) = intensity_raw && ops.(4) = 34l);
  let (select_at, _, select_ops) = select_i in
  let intensity = select_ops.(1) in
  let select_len =
    Int32.to_int (Int32.shift_right_logical ws.(select_at) 16) in
  (* Later uses of intensity: exactly the env term's
     per-channel multiplies (specular x3 channels in
     the atlas form + diffuse fold; asserted count so
     a future env reshape re-audits this gate). *)
  let uses = List.filter (fun (at, op, ops) ->
    at > select_at && op = op_fmul
    && (ops.(2) = intensity || ops.(3) = intensity)) ins in
  if List.length uses <> 4 then
    fail "%s: want 4 env intensity multiplies, got %d"
      file (List.length uses);
  let stray = List.filter (fun (at, op, ops) ->
    at > select_at && op <> op_fmul
    && Array.length ops > 2
    && Array.exists (fun o -> o = intensity)
         (Array.sub ops 2 (Array.length ops - 2))) ins in
  if stray <> [] then
    fail "%s: intensity used outside env multiplies" file;
  (* Fresh ids + gate block after the select. Const
     32 = 1.0 (pinned by the clearcoat patch anchors). *)
  let id_mode_w = fresh () in
  let id_gate = fresh () in
  let id_gated = fresh () in
  let instr op ops =
    i32 ((List.length ops + 1) lsl 16 lor op) :: ops in
  let gate_block =
    instr op_composite_extract [5l; id_mode_w; 98l; 3l]
    @ instr op_fsub [5l; id_gate; 32l; id_mode_w]
    @ instr op_fmul [5l; id_gated; intensity; id_gate] in
  (* Rewire the env multiplies to the gated intensity
     (operand position varies; rewrite in place). *)
  List.iter (fun (at, _, ops) ->
    if ops.(2) = intensity then ws.(at + 3) <- id_gated;
    if ops.(3) = intensity then ws.(at + 4) <- id_gated)
    uses;
  let insert_at = select_at + select_len in
  let n = Array.length ws and m = List.length gate_block in
  let out = Array.make (n + m) 0l in
  Array.blit ws 0 out 0 insert_at;
  List.iteri (fun i w -> out.(insert_at + i) <- w) gate_block;
  Array.blit ws insert_at out (insert_at + m) (n - insert_at);
  out.(3) <- i32 !next;
  write_all file (prefix ^ render_words out ^ suffix);
  Printf.printf "%s: %d words, bound %d -> %d\n%!"
    file (Array.length out) bound !next

let () =
  patch "crates/hb_gpu/src/package_shader.rt"
    "PACKAGE_FRAGMENT_SPIRV";
  patch "crates/hb_gpu/src/package_fog_shader.rt"
    "PACKAGE_FOG_FRAGMENT_SPIRV"
