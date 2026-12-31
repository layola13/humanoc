(* env_paint_patch.ml -- line5 car paint/floor pass
   (2026-12-31): re-derive the env IBL block in the two
   hand-assembled package fragments (package_shader
   PACKAGE_FRAGMENT_SPIRV and package_fog_shader
   PACKAGE_FOG_FRAGMENT_SPIRV) for the paint/floor
   calibration registered in crates/hb_gpu/src/env_ibl.rt
   (the contract; this patcher is how the committed
   SPIR-V words are produced from the previous committed
   words, same hand-sync duty as env_studio_patch.ml --
   no glslangValidator on this machine).

   What changes, identically in both fragments (ids
   differ per file, pinned below; any mismatch fails
   loudly and writes nothing):
   - horizon band exponent constant 6 -> 4: pow6 left
     dark paint regions (traced paintR p25 65 vs fast 9)
     with no showroom-wall fill; pow4 widens the band
     the paint sides and grazing floor reflect, peak
     radiance unchanged.
   - clearcoat env scale multiplied by 1/0.6: cc_w =
     max(0.6-rough,0)/0.6 normalized to [0,1]. The
     line4 direct lobe's peak norm 24 absorbs the 0.6
     cap; the env lobe has no peak norm and under-read
     a clearcoatFactor=1 coat by 1.67x.
   +9 words per fragment (1 constant + 1 FMul), bound +2.

   Run from the repo root on the PREVIOUS committed
   words:  ocaml tools/env_paint_patch.ml
   Re-running on patched words fails the asserts
   (restore the two shader files from git first).
   bob traced remains sole acceptance truth; the fast
   frame never enters preview/ledger/verify. *)

let fail fmt =
  Printf.ksprintf (fun s -> prerr_endline ("env_paint_patch: " ^ s);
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
  let ws = ref [] and k = ref 0 in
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

type anchors = {
  horizon_pow : int;  (* exponent constant id, 6 -> 4 *)
  spec_rad : int;     (* studio_env sample id *)
  intensity : int;    (* env_intensity id *)
}

let pkg_anchors = { horizon_pow = 371; spec_rad = 671;
                    intensity = 428 }
let fog_anchors = { horizon_pow = 314; spec_rad = 615;
                    intensity = 371 }

let patch file marker a =
  let (prefix, ws, suffix) = split_array file marker in
  let ins = ref [] and i = ref 5 in
  while !i < Array.length ws do
    let len = Int32.to_int (Int32.shift_right_logical ws.(!i) 16)
    and op = Int32.to_int (Int32.logand ws.(!i) 0xffffl) in
    if len = 0 then fail "%s: zero-length instruction at %d" file !i;
    ins := (!i, op, len) :: !ins;
    i := !i + len
  done;
  let ins = List.rev !ins in
  (* 1. horizon exponent constant 6 -> 4, old asserted *)
  (match List.filter (fun (off, op, _) ->
           op = 43 && Int32.to_int ws.(off + 2) = a.horizon_pow)
           ins with
   | [(off, _, _)] ->
       if ws.(off + 3) <> Int32.bits_of_float 6.0 then
         fail "%s: horizon pow %%%d is %g, expected 6 \
               (already patched?)"
           file a.horizon_pow (Int32.float_of_bits ws.(off + 3));
       ws.(off + 3) <- Int32.bits_of_float 4.0
   | l -> fail "%s: horizon pow candidates %d" file (List.length l));
  (* 2. clearcoat env scale x 1/0.6: cc_vec =
     VectorTimesScalar(142) spec_rad * n8, where
     n8 = FMul(133) n7 * intensity and n7 = cc_w*fres_cc.
     Insert FMul n7' = n7 * (1/0.6), rewrite n8 operand. *)
  let n8 =
    match List.filter (fun (off, op, len) ->
            op = 142 && len = 5
            && Int32.to_int ws.(off + 3) = a.spec_rad) ins with
    | [(off, _, _)] -> Int32.to_int ws.(off + 4)
    | l -> fail "%s: cc_vec candidates %d" file (List.length l) in
  let (n8off, n7) =
    match List.filter (fun (off, op, len) ->
            op = 133 && len = 5
            && Int32.to_int ws.(off + 2) = n8
            && Int32.to_int ws.(off + 4) = a.intensity) ins with
    | [(off, _, _)] -> (off, Int32.to_int ws.(off + 3))
    | l -> fail "%s: cc scale candidates %d" file (List.length l) in
  let bound = Int32.to_int ws.(3) in
  let const_id = bound and mul_id = bound + 1 in
  let func_off =
    match List.filter (fun (_, op, _) -> op = 54) ins with
    | (off, _, _) :: _ -> off
    | [] -> fail "%s: OpFunction not found" file in
  let i32 = Int32.of_int in
  let const_words =
    [ i32 ((4 lsl 16) lor 43); 5l; i32 const_id;
      Int32.bits_of_float (1.0 /. 0.6) ] in
  let mul_words =
    [ i32 ((5 lsl 16) lor 133); 5l; i32 mul_id;
      i32 n7; i32 const_id ] in
  ws.(n8off + 3) <- i32 mul_id;
  let out = ref [] in
  Array.iteri (fun idx w ->
    if idx = func_off then out := List.rev_append const_words !out;
    if idx = n8off then out := List.rev_append mul_words !out;
    out := w :: !out) ws;
  let out = Array.of_list (List.rev !out) in
  out.(3) <- i32 (bound + 2);
  write_all file (prefix ^ render_words out ^ suffix);
  Printf.printf "%s: %d -> %d words, bound %d -> %d\n"
    file (Array.length ws) (Array.length out) bound (bound + 2)

let () =
  patch "crates/hb_gpu/src/package_shader.rt"
    "PACKAGE_FRAGMENT_SPIRV: &[u32]" pkg_anchors;
  patch "crates/hb_gpu/src/package_fog_shader.rt"
    "PACKAGE_FOG_FRAGMENT_SPIRV: &[u32]" fog_anchors
