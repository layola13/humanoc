(* env_studio_patch.ml -- line3 car reflection/env pass
   (2026-12-31): re-derive the env IBL block constants in
   the two hand-assembled package fragments
   (package_shader PACKAGE_FRAGMENT_SPIRV and
   package_fog_shader PACKAGE_FOG_FRAGMENT_SPIRV) for the
   showroom-calibrated studio distribution + clearcoat env
   lobe registered in crates/hb_gpu/src/env_ibl.rt (the
   contract; this patcher is how the committed SPIR-V
   words are produced from the previous committed words,
   same hand-sync duty as the line3/line4 patches before
   it -- no glslangValidator on this machine).

   What changes, identically in both fragments (shared
   env-block shape, ids differ per file and are pinned
   below with old-value asserts; any mismatch fails
   loudly and writes nothing):
   - studio radiance distribution v2: bright warm horizon
     band / ceiling / floor gradient, panel/strip peaks
     ~2x, wider roughness lobe (sharpness denominator
     0.015 -> 0.06), softer peak falloff (2.4 -> 1.7),
     wider strip (0.10 -> 0.15). The v1 studio was
     calibrated ~4x under the package linear scale at
     car exposure -3.3 stops (paint env lift +4B at
     stated 2.6+box vs a ~40B traced gap); v2 is the
     atlas-shaped showroom the stated intensities anchor
     to. Formula unchanged.
   - shared-constant splits: floor B, panel3 B, strip R
     and the two irradiance weights rode shared constants
     (0.04/3/8/0.045/0.03); they get fresh OpConstants
     and operand rewrites so the distribution values are
     independently settable.
   - clearcoat env lobe inserted before col += env:
     cc_w = max(0.6 - roughness, 0) * spec_on (the line4
     derived coat weight, same gate), white Schlick
     Fresnel (F0 0.04) over the same studio sample:
       col += env + cc_w * (0.04 + 0.96*(1-ndv)^5)
              * studio_env(Rd, roughness) * intensity
     Registered approximation: coat samples the studio
     at material roughness, not a separate coat
     roughness lobe (true clearcoat channel still
     blocked on an Extract face).
   +76 words per fragment (5 constants + 11 instructions),
   bound +16 ids.

   Run from the repo root on the PREVIOUS committed
   words:  ocaml tools/env_studio_patch.ml
   Re-running on patched words fails the old-value
   asserts (restore the two shader files from git first).
   bob traced remains sole acceptance truth; the fast
   frame never enters preview/ledger/verify. *)

let fail fmt =
  Printf.ksprintf (fun s -> prerr_endline ("env_studio_patch: " ^ s);
                            exit 1) fmt

let read_all p =
  let ic = open_in_bin p in
  let s = really_input_string ic (in_channel_length ic) in
  close_in ic; s

let write_all p s =
  let oc = open_out_bin p in
  output_string oc s; close_out oc

(* Locate `marker ... = &[ ... ];` and return
   (prefix, words, suffix). *)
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

(* Instruction index: list of (word_offset, opcode, len). *)
let instructions ws =
  let acc = ref [] in
  let i = ref 5 in
  while !i < Array.length ws do
    let word = ws.(!i) in
    let len = Int32.to_int (Int32.shift_right_logical word 16) in
    let op = Int32.to_int (Int32.logand word 0xffffl) in
    if len = 0 then fail "zero-length instruction at word %d" !i;
    acc := (!i, op, len) :: !acc;
    i := !i + len
  done;
  List.rev !acc

type anchors = {
  (* constant id -> (old, new) rewrites *)
  consts : (int * float * float) list;
  (* instruction result id -> (operand index, old id, new
     constant value): fresh OpConstant + operand rewrite *)
  splits : (int * int * int * float) list;
  rough : int;        (* clamped roughness id *)
  spec_rad : int;     (* studio_env sample id *)
  fres_pow : int;     (* (1-ndv)^5 id *)
  intensity : int;    (* env_intensity id *)
  env_out : int;      (* env term vec3 id *)
  col_add : int;      (* result id of col = col + env *)
  gate_const : int;   (* 0.6 clearcoat gate constant id *)
  (* operand rewrites to an existing id:
     (result, operand, old id, new id) *)
  rewrites : (int * int * int * int) list;
}

(* Shared ids in both fragments: float type 5, vec3 type
   6, bool type 10, 1.0 = %32, 0.0 = %34, 0.04 = %35,
   spec_on float = %124 (line4 gate, dominates env). *)

let pkg_anchors = {
  consts = [
    (549, 0.015, 0.03);    (* lobe sharpness floor *)
    (552, 2.4, 1.2);       (* peak falloff *)
    (568, 0.38, 0.75);     (* ceiling B *)
    (569, 0.34, 0.78);     (* ceiling G *)
    (570, 0.32, 0.8);      (* ceiling R *)
    (573, 0.05, 1.1);     (* floor R *)
    (572, 0.045, 0.95);    (* floor G (irr weight split) *)
    (665, 0.21, 2.9);      (* horizon B *)
    (666, 0.19, 3.65);     (* horizon G *)
    (667, 0.18, 4.2);      (* horizon R *)
    (652, 9.6, 13.0);      (* panel1 B *)
    (653, 11.04, 15.0);    (* panel1 G *)
    (654, 12.0, 16.0);     (* panel1 R *)
    (647, 10.0, 14.0);     (* panel2 B *)
    (648, 9.0, 13.0);      (* panel2 G *)
    (649, 8.2, 12.0);      (* panel2 R *)
    (644, 2.2, 7.0);       (* panel3 R *)
    (643, 2.5, 7.5);       (* panel3 G *)
    (659, 7.04, 11.0);     (* strip B *)
    (660, 7.6, 12.0);      (* strip G *)
    (611, 0.1, 0.15);      (* strip width base *)
  ];
  splits = [
    (574, 2, 35, 0.78);    (* floor construct B *)
    (645, 2, 41, 8.5);     (* panel3 construct B *)
    (661, 0, 38, 13.0);    (* strip construct R *)
    (735, 1, 572, 0.10);   (* irradiance panel weight *)
    (733, 0, 291, 0.07);   (* irradiance strip weight *)
  ];
  rough = 443; spec_rad = 671; fres_pow = 742;
  intensity = 428; env_out = 793; col_add = 794;
  gate_const = 372;
  (* mode 0 unstated: intensity select 1.0 -> 0.0
     (env only when stated; v2 studio at default 1
     blows unstated indoor scenes, fog hall 88 -> 121
     vs traced 73) *)
  rewrites = [ (428, 2, 32, 34) ];
}

let fog_anchors = {
  consts = [
    (493, 0.015, 0.03);
    (496, 2.4, 1.2);
    (512, 0.38, 0.75);
    (513, 0.34, 0.78);
    (514, 0.32, 0.8);
    (517, 0.05, 1.1);
    (516, 0.045, 0.95);
    (609, 0.21, 2.9);
    (610, 0.19, 3.65);
    (611, 0.18, 4.2);
    (596, 9.6, 13.0);
    (597, 11.04, 15.0);
    (598, 12.0, 16.0);
    (591, 10.0, 14.0);
    (592, 9.0, 13.0);
    (593, 8.2, 12.0);
    (588, 2.2, 7.0);
    (587, 2.5, 7.5);
    (603, 7.04, 11.0);
    (604, 7.6, 12.0);
    (555, 0.1, 0.15);
  ];
  splits = [
    (518, 2, 35, 0.78);
    (589, 2, 41, 8.5);
    (605, 0, 38, 13.0);
    (679, 1, 516, 0.10);
    (677, 0, 380, 0.07);
  ];
  rough = 387; spec_rad = 615; fres_pow = 686;
  intensity = 371; env_out = 737; col_add = 738;
  gate_const = 315;
  rewrites = [ (371, 2, 32, 34) ];
}

let patch file marker a =
  let (prefix, ws, suffix) = split_array file marker in
  let bound = Int32.to_int ws.(3) in
  let ins = instructions ws in
  (* locate OpConstant word offset by result id *)
  let const_off id =
    let rec go = function
      | [] -> fail "%s: constant %%%d not found" file id
      | (off, 43, _) :: _ when Int32.to_int ws.(off + 2) = id -> off
      | _ :: rest -> go rest in
    go ins in
  let result_off id =
    let rec go = function
      | [] -> fail "%s: result %%%d not found" file id
      | (off, op, len) :: _
        when len >= 3 && op <> 43
             && Int32.to_int ws.(off + 2) = id -> (off, op, len)
      | _ :: rest -> go rest in
    go ins in
  (* 1. constant value rewrites, old asserted *)
  List.iter (fun (id, old_v, new_v) ->
    let off = const_off id in
    let cur = Int32.float_of_bits ws.(off + 3) in
    if ws.(off + 3) <> Int32.bits_of_float old_v then
      fail "%s: const %%%d is %g, expected %g (already patched?)"
        file id cur old_v;
    ws.(off + 3) <- Int32.bits_of_float new_v) a.consts;
  (* fresh ids *)
  let next = ref bound in
  let fresh () = let id = !next in incr next; id in
  (* 2. split constants + operand rewrites *)
  let new_consts = ref [] in
  List.iter (fun (res, operand, old_id, value) ->
    let (off, _op, len) = result_off res in
    if operand >= len then
      fail "%s: result %%%d has no operand %d" file res operand;
    let cur = Int32.to_int ws.(off + 3 + operand) in
    if cur <> old_id then
      fail "%s: result %%%d operand %d is %%%d, expected %%%d"
        file res operand cur old_id;
    let id = fresh () in
    new_consts := (id, value) :: !new_consts;
    ws.(off + 3 + operand) <- Int32.of_int id) a.splits;
  List.iter (fun (res, operand, old_id, new_id) ->
    let (off, _op, len) = result_off res in
    if operand >= len then
      fail "%s: result %%%d has no operand %d" file res operand;
    let cur = Int32.to_int ws.(off + 3 + operand) in
    if cur <> old_id then
      fail "%s: result %%%d operand %d is %%%d, expected %%%d"
        file res operand cur old_id;
    ws.(off + 3 + operand) <- Int32.of_int new_id) a.rewrites;
  (* 3. clearcoat env block before col += env *)
  let (col_off, col_op, _) = result_off a.col_add in
  if col_op <> 129 then
    fail "%s: col_add %%%d is op %d, expected FAdd" file a.col_add col_op;
  let env_operand =
    if Int32.to_int ws.(col_off + 3) = a.env_out then 3
    else if Int32.to_int ws.(col_off + 4) = a.env_out then 4
    else fail "%s: col_add does not consume env_out %%%d"
           file a.env_out in
  let n = Array.init 11 (fun _ -> fresh ()) in
  let i32 = Int32.of_int in
  let cc_words = [|
    (* cc0 = max(0.6 - roughness, 0) *)
    i32 ((5 lsl 16) lor 131); 5l; i32 n.(0);
      i32 a.gate_const; i32 a.rough;
    i32 ((5 lsl 16) lor 186); 10l; i32 n.(1); i32 n.(0); 34l;
    i32 ((6 lsl 16) lor 169); 5l; i32 n.(2); i32 n.(1);
      i32 n.(0); 34l;
    (* cc_w = cc0 * spec_on *)
    i32 ((5 lsl 16) lor 133); 5l; i32 n.(3); i32 n.(2); 124l;
    (* fres_cc = 0.04 + (1 - 0.04) * (1-ndv)^5 *)
    i32 ((5 lsl 16) lor 131); 5l; i32 n.(4); 32l; 35l;
    i32 ((5 lsl 16) lor 133); 5l; i32 n.(5); i32 n.(4);
      i32 a.fres_pow;
    i32 ((5 lsl 16) lor 129); 5l; i32 n.(6); 35l; i32 n.(5);
    (* scale = cc_w * fres_cc * intensity *)
    i32 ((5 lsl 16) lor 133); 5l; i32 n.(7); i32 n.(3); i32 n.(6);
    i32 ((5 lsl 16) lor 133); 5l; i32 n.(8); i32 n.(7);
      i32 a.intensity;
    (* cc_vec = studio * scale; env_out += cc_vec *)
    i32 ((5 lsl 16) lor 142); 6l; i32 n.(9); i32 a.spec_rad;
      i32 n.(8);
    i32 ((5 lsl 16) lor 129); 6l; i32 n.(10); i32 a.env_out;
      i32 n.(9);
  |] in
  ws.(col_off + env_operand) <- i32 n.(10);
  (* 4. splice: new constants before OpFunction (54),
        cc block before col_add; bump bound *)
  let func_off =
    let rec go = function
      | [] -> fail "%s: OpFunction not found" file
      | (off, 54, _) :: _ -> off
      | _ :: rest -> go rest in
    go ins in
  let const_words =
    List.concat_map (fun (id, value) ->
      [ i32 ((4 lsl 16) lor 43); 5l; i32 id;
        Int32.bits_of_float value ])
      (List.rev !new_consts) in
  let out = ref [] in
  Array.iteri (fun i w ->
    if i = func_off then out := List.rev_append const_words !out;
    if i = col_off then
      out := List.rev_append (Array.to_list cc_words) !out;
    out := w :: !out) ws;
  let out = Array.of_list (List.rev !out) in
  out.(3) <- i32 !next;
  write_all file (prefix ^ render_words out ^ suffix);
  Printf.printf "%s: %d -> %d words, bound %d -> %d\n"
    file (Array.length ws) (Array.length out) bound !next

let () =
  patch "crates/hb_gpu/src/package_shader.rt"
    "PACKAGE_FRAGMENT_SPIRV: &[u32]" pkg_anchors;
  patch "crates/hb_gpu/src/package_fog_shader.rt"
    "PACKAGE_FOG_FRAGMENT_SPIRV: &[u32]" fog_anchors
