(* clearcoat_patch.ml -- line3 clearcoat package face
   (2026-12-31): wire the true clearcoat channel into the
   two hand-assembled package fragments
   (package_shader PACKAGE_FRAGMENT_SPIRV and
   package_fog_shader PACKAGE_FOG_FRAGMENT_SPIRV), same
   hand-sync duty as the line3/line4 patches before it
   (no glslangValidator on this machine; the driver and
   the SwiftShader frames judge the words).

   The package now carries clearcoat/clearcoatRoughness
   per material (Extract face + exporter, additive group
   in humanoc-gpu-scene/2); scene_consume packs them in
   the uniform tail array at 10384 (64 x vec4:
   factor|0+stated, roughness|0+stated, after the
   texMaterials tail), existing offsets/stride
   unchanged so the planar runtime patch anchors stand. This patch, identically in both
   fragments (anchors pattern-searched with old-shape
   asserts; any mismatch fails loudly, writes nothing):
   - uniform struct gains member 11 = array<vec4,64>
     (ArrayStride 16, Offset 10384);
   - after the spec_on select, load clearcoat[material]
     and resolve, once per fragment:
       cc_w = stated ? factor
            : max(0.6-roughness,0) * spec_on   (derived)
       cc_w_env = stated ? factor
            : max(0.6-roughness,0)/0.6 * spec_on
     (env lobe has no peak norm; line5 normalized the
     derived env weight by /0.6 so a factor-1 coat is
     not under-read 1.67x -- stated factor enters env
     verbatim, never divided)
       cc_exp = stated
            ? pow(2, (1-coat_rough_eff)*8)
            : shininess*4+24                   (derived)
       coat_rough_eff = roughness stated ? it : 0.1
     A stated factor (even 0) is the truth and is NOT
     spec_on-gated (coat over dielectric glass counts);
     the derived line4 approximation applies only when
     unstated, exactly as before, so unstated packages
     render byte-identically. Coat roughness unstated
     with a stated factor (project clearcoat= has no
     roughness key) takes the registered 0.1 presentation
     default (peak-norm calibration coat roughness);
     the package itself stays null.
   - direct lobe: cc_w operand and exponent rewired to
     the resolved pair, spec_on multiplier dropped (it
     is folded into the derived branch);
   - env lobe: weight rewired to cc_w_env and the
     line5 /0.6 normalization multiplier neutralized
     to 1.0 (folded into the derived branch; studio
     still sampled at material roughness, registered).
   +149 words per fragment, bound +27 ids.

   Run from the repo root on the PREVIOUS committed
   words:  ocaml tools/clearcoat_patch.ml
   Re-running on patched words fails the asserts
   (restore the two shader files from git first).
   bob traced remains sole acceptance truth; the fast
   frame never enters preview/ledger/verify. *)

let fail fmt =
  Printf.ksprintf (fun s -> prerr_endline ("clearcoat_patch: " ^ s);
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
let f32bits f = Int32.bits_of_float f

(* Opcodes used. *)
let op_decorate = 71
let op_member_decorate = 72
let op_type_array = 28
let op_type_struct = 30
let op_constant = 43
let op_load = 61
let op_access_chain = 65
let op_composite_extract = 81
let op_ext_inst = 12
let op_fadd = 129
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
  (* Find unique instruction matching op + operand predicate. *)
  let find_one what pred =
    let hits = List.filter (fun (_, op, ops) -> pred op ops) ins in
    match hits with
    | [h] -> h
    | [] -> fail "%s: anchor not found: %s" file what
    | _ -> fail "%s: anchor not unique: %s" file what in
  let find_all pred =
    List.filter (fun (_, op, ops) -> pred op ops) ins in
  (* Early shared ids, value-asserted: float consts
     31=0, 32=1, 33=2, 38=8; uint const 51=64; types
     5=float, 7=vec4, 9=uint, 10=bool, 15=uniform struct,
     21=ptr Uniform vec4; vars 29=uniform, 91=material
     index load, 107=roughness extract, 123=shininess,
     124=spec_on float. *)
  let const_val id =
    let (_, _, ops) = find_one (Printf.sprintf "const %d" id)
      (fun op ops -> op = op_constant
                     && ops.(1) = i32 id) in
    ops.(2) in
  List.iter (fun (id, v) ->
    if const_val id <> f32bits v then
      fail "%s: const %d is not %g" file id v)
    [(31, 0.0); (32, 1.0); (33, 2.0); (38, 8.0)];
  if const_val 51 <> 64l then fail "%s: const 51 is not 64" file;
  let c06 =
    let (_, _, ops) = find_one "const 0.6"
      (fun op ops -> op = op_constant && ops.(0) = 5l
                     && ops.(2) = f32bits 0.6) in
    ops.(1) in
  let c24 =
    let (_, _, ops) = find_one "const 24"
      (fun op ops -> op = op_constant && ops.(0) = 5l
                     && ops.(2) = f32bits 24.0) in
    ops.(1) in
  (* Struct 15 must have exactly the 11 known members. *)
  let (struct_at, _, struct_ops) = find_one "uniform struct"
    (fun op ops -> op = op_type_struct && ops.(0) = 15l) in
  if Array.length struct_ops <> 12 then
    fail "%s: uniform struct member count changed" file;
  let (member_dec_at, _, _) = find_one "member 10 decorate"
    (fun op ops -> op = op_member_decorate && ops.(0) = 15l
                   && ops.(1) = 10l) in
  let (c06_at, _, _) = find_one "const 0.6 at"
    (fun op ops -> op = op_constant && ops.(1) = c06) in
  let (spec_at, _, _) = find_one "spec_on select"
    (fun op ops -> op = op_select && ops.(1) = 124l) in
  (* Direct + env derived weights: FSub c06 - rough, in
     order (loop first, env second). *)
  let subs = find_all (fun op ops ->
    op = op_fsub && ops.(2) = c06) in
  let (loop_sub, env_sub) = match subs with
    | [a; b] -> (a, b)
    | _ -> fail "%s: want 2 derived cc FSubs, got %d"
             file (List.length subs) in
  let max_of sub =
    let sub_id = (fun (_, _, ops) -> ops.(1)) sub in
    (* False operand is a float-0 constant (31 in the
       loop block, 34 in the env block). *)
    let (_, _, ops) = find_one "derived max select"
      (fun op ops -> op = op_select && ops.(3) = sub_id
                     && (ops.(4) = 31l || ops.(4) = 34l)) in
    ops.(1) in
  let loop_max = max_of loop_sub in
  let env_max = max_of env_sub in
  (* Loop cc chain: FMul _ = _ * loop_max; FMul _ = that
     * 24; FMul _ = that * 124 (spec_on, dropped);
     exponent FAdd _ = _ + 24. *)
  let (loop_cc_mul_at, _, _) = find_one "loop cc mul"
    (fun op ops -> op = op_fmul && ops.(3) = loop_max) in
  let loop_cc_id =
    let (_, _, ops) = find_one "loop cc mul id"
      (fun op ops -> op = op_fmul && ops.(3) = loop_max) in
    ops.(1) in
  let peak_id =
    let (_, _, ops) = find_one "loop cc peak mul"
      (fun op ops -> op = op_fmul && ops.(2) = loop_cc_id
                     && ops.(3) = c24) in
    ops.(1) in
  let (spec_mul_at, _, _) = find_one "loop cc spec mul"
    (fun op ops -> op = op_fmul && ops.(2) = peak_id
                   && ops.(3) = 124l) in
  let (exp_add_at, _, _) = find_one "loop cc exponent add"
    (fun op ops -> op = op_fadd && ops.(3) = c24) in
  let (env_mul_at, _, env_mul_ops) =
    find_one "env cc mul"
    (fun op ops -> op = op_fmul && ops.(2) = env_max
                   && ops.(3) = 124l) in
  (* Line5 env normalization: FMul _ = env_spec *
     (1/0.6 const), then * studio max. Folded into
     the derived branch of cc_w_env below, so this
     multiplier rewires to 1.0. *)
  let cinv06 =
    let (_, _, ops) = find_one "const 1/0.6"
      (fun op ops -> op = op_constant && ops.(0) = 5l
                     && ops.(2) = f32bits (1.0 /. 0.6)) in
    ops.(1) in
  let env_spec_id = env_mul_ops.(1) in
  (* env_spec feeds exactly one FMul (the studio
     product); the normalization FMul consumes that
     product and the 1/0.6 const. *)
  let studio_id =
    let (_, _, ops) = find_one "env studio mul"
      (fun op ops -> op = op_fmul
                     && ops.(2) = env_spec_id) in
    ops.(1) in
  let (env_norm_at, _, _) = find_one "env cc norm mul"
    (fun op ops -> op = op_fmul && ops.(2) = studio_id
                   && ops.(3) = cinv06) in
  (* Fresh ids. *)
  let id_array = fresh () in
  let id_const11 = fresh () in
  let id_const01 = fresh () in
  let id_ptr = fresh () in
  let id_vec = fresh () in
  let id_cc = fresh () in
  let id_ccs = fresh () in
  let id_ccr = fresh () in
  let id_ccrs = fresh () in
  let id_cc_on = fresh () in
  let id_der1 = fresh () in
  let id_der_gt = fresh () in
  let id_der_max = fresh () in
  let id_der_w = fresh () in
  let id_cc_w = fresh () in
  let id_der_env = fresh () in
  let id_der_env_w = fresh () in
  let id_cc_w_env = fresh () in
  let id_ccr_on = fresh () in
  let id_ccr_eff = fresh () in
  let id_t1 = fresh () in
  let id_t2 = fresh () in
  let id_t3 = fresh () in
  let id_s1 = fresh () in
  let id_s2 = fresh () in
  let id_s3 = fresh () in
  let id_cc_exp = fresh () in
  (* Instruction word builder: opcode + operands. *)
  let instr op ops =
    i32 ((List.length ops + 1) lsl 16 lor op) :: ops in
  let decorations =
    instr op_decorate [id_array; 6l; 16l]          (* ArrayStride *)
    @ instr op_member_decorate [15l; 11l; 35l; 10384l] in
  let type_array =
    instr op_type_array [id_array; 7l; 51l] in
  let consts =
    instr op_constant [9l; id_const11; 11l]
    @ instr op_constant [5l; id_const01; f32bits 0.1] in
  let resolve =
    instr op_access_chain [21l; id_ptr; 29l; id_const11; 91l]
    @ instr op_load [7l; id_vec; id_ptr]
    @ instr op_composite_extract [5l; id_cc; id_vec; 0l]
    @ instr op_composite_extract [5l; id_ccs; id_vec; 1l]
    @ instr op_composite_extract [5l; id_ccr; id_vec; 2l]
    @ instr op_composite_extract [5l; id_ccrs; id_vec; 3l]
    @ instr op_f_ord_gt [10l; id_cc_on; id_ccs; 31l]
    @ instr op_fsub [5l; id_der1; c06; 107l]
    @ instr op_f_ord_gt [10l; id_der_gt; id_der1; 31l]
    @ instr op_select [5l; id_der_max; id_der_gt; id_der1; 31l]
    @ instr op_fmul [5l; id_der_w; id_der_max; 124l]
    @ instr op_select [5l; id_cc_w; id_cc_on; id_cc; id_der_w]
    @ instr op_fmul [5l; id_der_env; id_der_max; cinv06]
    @ instr op_fmul [5l; id_der_env_w; id_der_env; 124l]
    @ instr op_select
        [5l; id_cc_w_env; id_cc_on; id_cc; id_der_env_w]
    @ instr op_f_ord_gt [10l; id_ccr_on; id_ccrs; 31l]
    @ instr op_select [5l; id_ccr_eff; id_ccr_on; id_ccr; id_const01]
    @ instr op_fsub [5l; id_t1; 32l; id_ccr_eff]
    @ instr op_fmul [5l; id_t2; id_t1; 38l]
    @ instr op_ext_inst [5l; id_t3; 1l; 26l; 33l; id_t2]
    @ instr op_fmul [5l; id_s1; 123l; 33l]
    @ instr op_fmul [5l; id_s2; id_s1; 33l]
    @ instr op_fadd [5l; id_s3; id_s2; c24]
    @ instr op_select [5l; id_cc_exp; id_cc_on; id_t3; id_s3] in
  (* Operand rewrites, by original word offset:
     loop cc mul operand3 loop_max -> cc_w;
     spec mul operand3 124 -> 1.0;
     exponent add operands -> cc_exp + 0;
     env mul operands -> cc_w_env * 1.0;
     env norm mul multiplier 1/0.6 -> 1.0. *)
  let rewrites = [
    (loop_cc_mul_at + 4, id_cc_w);
    (spec_mul_at + 4, 32l);
    (exp_add_at + 3, id_cc_exp);
    (exp_add_at + 4, 31l);
    (env_mul_at + 3, id_cc_w_env);
    (env_mul_at + 4, 32l);
    (env_norm_at + 4, 32l);
  ] in
  List.iter (fun (at, v) -> ws.(at) <- v) rewrites;
  (* Insertions, applied back-to-front so offsets stand:
     resolve after spec_on select; consts after c06;
     array type before struct (struct gains member);
     decorations after member-10 decorate. *)
  let spec_len =
    Int32.to_int (Int32.shift_right_logical ws.(spec_at) 16) in
  let c06_len =
    Int32.to_int (Int32.shift_right_logical ws.(c06_at) 16) in
  let member_dec_len =
    Int32.to_int
      (Int32.shift_right_logical ws.(member_dec_at) 16) in
  let insert_at at words arr =
    let n = Array.length arr and m = List.length words in
    let out = Array.make (n + m) 0l in
    Array.blit arr 0 out 0 at;
    List.iteri (fun i w -> out.(at + i) <- w) words;
    Array.blit arr at out (at + m) (n - at);
    out in
  (* Struct word-count bump in place first (member id
     insertion is one of the sorted inserts below). *)
  let struct_len =
    Int32.to_int (Int32.shift_right_logical ws.(struct_at) 16) in
  ws.(struct_at) <-
    i32 ((struct_len + 1) lsl 16 lor op_type_struct);
  let inserts = List.sort (fun (a, _) (b, _) -> compare b a) [
    (spec_at + spec_len, resolve);
    (struct_at + struct_len, [id_array]);
    (struct_at, type_array);
    (c06_at + c06_len, consts);
    (member_dec_at + member_dec_len, decorations);
  ] in
  let ws = List.fold_left
    (fun arr (at, words) -> insert_at at words arr) ws inserts in
  ws.(3) <- i32 !next;
  write_all file (prefix ^ render_words ws ^ suffix);
  Printf.printf "%s: %d words, bound %d -> %d\n%!"
    file (Array.length ws) bound !next

let () =
  patch "crates/hb_gpu/src/package_shader.rt"
    "PACKAGE_FRAGMENT_SPIRV";
  patch "crates/hb_gpu/src/package_fog_shader.rt"
    "PACKAGE_FOG_FRAGMENT_SPIRV"
