(* env_atlas_patch.ml -- line6 true atlas RGBP sampling
   (2026-12-31): replace the per-pixel procedural studio
   evaluation in the two hand-assembled package fragments
   (package_shader PACKAGE_FRAGMENT_SPIRV and
   package_fog_shader PACKAGE_FOG_FRAGMENT_SPIRV) with
   true env-atlas texture sampling, same hand-sync duty
   as the line3/line4 patches before it (no
   glslangValidator on this machine; the driver is the
   validator).

   The deleted span is exactly the studio specular +
   irradiance computation: from the first
   roughness*roughness FMul of studio_env to the
   irradiance FAdd, producing spec_rad and irr vec3s.
   Everything upstream (reflection vector, dominant-
   direction bend, box projection) and downstream
   (Karis Fresnel, clearcoat lobe, diffuse, intensity)
   is untouched; the inserted block produces the same
   two result ids from the atlas bound at set0
   binding4 (env_atlas_gpu; layout/encode contract in
   crates/hb_gpu/src/env_atlas.rt, CPU mirror
   EnvAtlas::sample_spec/sample_ambient):

     uv(d) = (atan2(-d.x, d.z)/(2pi) + 0.5,
              0.5 - asin(clamp(d.y,-1,1))/pi)
     level = roughness * 5; ilevel = floor(level)
     lo = ilevel == 0 ? shiny[0] : rough[ilevel]
     hi = rough[min(ilevel + 1, 5)]
     spec = mix(sample(lo, uv(Rd)), sample(hi, uv(Rd)),
                level - ilevel)
     irr  = sample(ambient, uv(n))
     sample(rect, uv): tex = texture(atlas,
       rect.xy + uv * rect.zw) with the 1-texel seam
       inset folded into the rect constants;
       f = 8 - 7*tex.a; c = tex.rgb * f; return c*c
       (RGBP decode)

   Roughness rects are formulaic in s = exp2(-ilevel):
   rough[i] = (1, 512 - 256*s + 1, 256*s - 2,
   128*s - 2) / 512 for i >= 1 (left column stacking,
   env_atlas ROUGH_RECTS); shiny[0] and ambient are
   constant rects. GLSL.std.450: Floor 8, Asin 16,
   Atan2 25, Exp2 29, FClamp 43.

   Anchors are pinned per file with old-shape asserts;
   any mismatch fails loudly and writes nothing.
   Run from the repo root on the PREVIOUS committed
   words:  ocaml tools/env_atlas_patch.ml
   Re-running on patched words fails the asserts
   (restore the two shader files from git first).
   bob traced remains sole acceptance truth; the fast
   frame never enters preview/ledger/verify. *)

let fail fmt =
  Printf.ksprintf (fun s -> prerr_endline ("env_atlas_patch: " ^ s);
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
  rough : int;   (* clamped roughness id *)
  rd : int;      (* box-projected reflection dir id *)
  n : int;       (* world normal id *)
  spec : int;    (* studio_env result id (kept) *)
  irr : int;     (* studio_irradiance result id (kept) *)
  del_lo : int;  (* word offset: studio span start *)
  del_hi : int;  (* word offset: studio span end *)
}

(* Shared ids in both fragments: GLSL.std.450 import 1,
   float type 5, vec3 type 6, vec4 type 7, bool type 10,
   normal 79. *)
let pkg_anchors = {
  rough = 443; rd = 546; n = 79;
  spec = 671; irr = 737; del_lo = 2483; del_hi = 3308;
}
let fog_anchors = {
  rough = 387; rd = 490; n = 79;
  spec = 615; irr = 681; del_lo = 2458; del_hi = 3283;
}

let patch file marker a =
  let (prefix, ws, suffix) = split_array file marker in
  let bound = Int32.to_int ws.(3) in
  let ins = instructions ws in
  let i32 = Int32.of_int in
  let word_at off = Int32.to_int ws.(off) in
  (* --- anchor asserts on the studio span --- *)
  let (lo_off, lo_op, lo_len) =
    match List.find_opt (fun (off, _, _) -> off = a.del_lo) ins with
    | Some t -> t
    | None -> fail "%s: del_lo %d not an instruction" file a.del_lo in
  if lo_op <> 133 || lo_len <> 5
     || word_at (lo_off + 3) <> a.rough
     || word_at (lo_off + 4) <> a.rough then
    fail "%s: del_lo is not FMul rough*rough (already patched?)"
      file;
  let spec_off =
    match List.find_opt (fun (off, op, len) ->
      len >= 3 && op = 129 && word_at (off + 2) = a.spec) ins with
    | Some (off, _, _) -> off
    | None -> fail "%s: spec FAdd %%%d not found" file a.spec in
  let irr_end =
    match List.find_opt (fun (off, op, len) ->
      len >= 3 && op = 129 && word_at (off + 2) = a.irr) ins with
    | Some (off, _, len) -> off + len
    | None -> fail "%s: irr FAdd %%%d not found" file a.irr in
  if irr_end <> a.del_hi || spec_off <= a.del_lo
     || spec_off >= a.del_hi then
    fail "%s: studio span shape moved (spec@%d irr_end %d, \
          expected del %d..%d)" file spec_off irr_end
      a.del_lo a.del_hi;
  (* No instruction outside the span may consume a result
     defined inside it, except spec/irr themselves.
     Operand scan skips type/result words; literal
     operands (shuffle/extract indices) are small ints
     that cannot collide with the deleted id range. *)
  let deleted = Hashtbl.create 256 in
  List.iter (fun (off, _op, len) ->
    if off >= a.del_lo && off < a.del_hi && len >= 3 then
      Hashtbl.replace deleted (word_at (off + 2)) ()) ins;
  Hashtbl.remove deleted a.spec;
  Hashtbl.remove deleted a.irr;
  List.iter (fun (off, op, len) ->
    if (off < a.del_lo || off >= a.del_hi) && len >= 4
       && op <> 43 then
      for k = 3 to len - 1 do
        let operand = word_at (off + k) in
        if Hashtbl.mem deleted operand then
          fail "%s: instruction at %d consumes deleted %%%d"
            file off operand
      done) ins;
  (* --- fresh ids --- *)
  let next = ref bound in
  let fresh () = let id = !next in incr next; id in
  let id_vec2 = fresh () in
  let id_image = fresh () in
  let id_sampled = fresh () in
  let id_ptr = fresh () in
  let id_var = fresh () in
  let const_id = Hashtbl.create 32 in
  let consts = ref [] in
  let cst v =
    match Hashtbl.find_opt const_id v with
    | Some id -> id
    | None ->
      let id = fresh () in
      Hashtbl.replace const_id v id;
      consts := (id, v) :: !consts;
      id in
  (* instruction builder *)
  let code = ref [] in
  let emit op operands =
    code := (op, operands) :: !code in
  let bin op ty x y =
    let r = fresh () in emit op [ty; r; x; y]; r in
  let ext inst ty operands =
    let r = fresh () in
    emit 12 ([ty; r; 1; inst] @ operands); r in
  let extract vec idx =
    let r = fresh () in emit 81 [5; r; vec; idx]; r in
  let construct ty comps =
    let r = fresh () in emit 80 (ty :: r :: comps); r in
  (* sampled image load *)
  let sampled =
    let r = fresh () in emit 61 [id_sampled; r; id_var]; r in
  let uv_of d =
    let x = extract d 0 in
    let y = extract d 1 in
    let z = extract d 2 in
    let negx =
      let r = fresh () in emit 127 [5; r; x]; r in
    let ang = ext 25 5 [negx; z] in
    let u = bin 129 5 (bin 133 5 ang (cst 0.15915494)) (cst 0.5) in
    let yc = ext 43 5 [y; cst (-1.0); cst 1.0] in
    let asn = ext 16 5 [yc] in
    let v = bin 131 5 (cst 0.5) (bin 133 5 asn (cst 0.3183099)) in
    construct id_vec2 [u; v] in
  let rect_const (x, y, w, h) =
    construct 7 [cst x; cst y; cst w; cst h] in
  (* rough[i] rect from s = exp2(-i), header formula *)
  let rough_rect s =
    let x0 = cst (1.0 /. 512.0) in
    let y0 = bin 129 5
      (bin 131 5 (cst 1.0) (bin 133 5 (cst 0.5) s))
      (cst (1.0 /. 512.0)) in
    let us = bin 131 5 (bin 133 5 (cst 0.5) s)
      (cst (2.0 /. 512.0)) in
    let vs = bin 131 5 (bin 133 5 (cst 0.25) s)
      (cst (2.0 /. 512.0)) in
    construct 7 [x0; y0; us; vs] in
  let sample rect uv =
    let rx = extract rect 0 in
    let ry = extract rect 1 in
    let rw = extract rect 2 in
    let rh = extract rect 3 in
    let u = extract uv 0 in
    let v = extract uv 1 in
    let au = bin 129 5 rx (bin 133 5 u rw) in
    let av = bin 129 5 ry (bin 133 5 v rh) in
    let auv = construct id_vec2 [au; av] in
    let tex =
      let r = fresh () in emit 87 [7; r; sampled; auv]; r in
    let alpha = extract tex 3 in
    let f = bin 131 5 (cst 8.0) (bin 133 5 (cst 7.0) alpha) in
    let rgb =
      let r = fresh () in emit 79 [6; r; tex; tex; 0; 1; 2]; r in
    let scaled = bin 142 6 rgb f in
    bin 133 6 scaled scaled in
  (* specular: level/rect selection + mix *)
  let uv_rd = uv_of a.rd in
  let level = bin 133 5 a.rough (cst 5.0) in
  let ilevel = ext 8 5 [level] in
  let frac = bin 131 5 level ilevel in
  let neg_ilevel =
    let r = fresh () in emit 127 [5; r; ilevel]; r in
  let s_lo = ext 29 5 [neg_ilevel] in
  let rect_lo_formula = rough_rect s_lo in
  let shiny = rect_const
    (1.0 /. 512.0, 1.0 /. 512.0,
     510.0 /. 512.0, 254.0 /. 512.0) in
  let is_zero = bin 180 10 ilevel (cst 0.0) in
  let rect_lo =
    let r = fresh () in
    emit 169 [7; r; is_zero; shiny; rect_lo_formula]; r in
  let hi_t = bin 129 5 ilevel (cst 1.0) in
  let hi_gt = bin 186 10 hi_t (cst 5.0) in
  let hi_level =
    let r = fresh () in
    emit 169 [5; r; hi_gt; cst 5.0; hi_t]; r in
  let neg_hi =
    let r = fresh () in emit 127 [5; r; hi_level]; r in
  let s_hi = ext 29 5 [neg_hi] in
  let rect_hi = rough_rect s_hi in
  let lo = sample rect_lo uv_rd in
  let hi = sample rect_hi uv_rd in
  let diff = bin 131 6 hi lo in
  let scaled = bin 142 6 diff frac in
  emit 129 [6; a.spec; lo; scaled];
  (* ambient *)
  let uv_n = uv_of a.n in
  let ambient = rect_const
    (129.0 /. 512.0, 385.0 /. 512.0,
     62.0 /. 512.0, 30.0 /. 512.0) in
  let irr_sample = sample ambient uv_n in
  (* irr result id must be the anchor: copy via FAdd 0
     is a value change under NaN only; instead rewrite
     the sample's final FMul result id. The last emit
     is that FMul (bin 133 in sample). *)
  (match !code with
   | (133, [6; _; x; y]) :: rest ->
     code := (133, [6; a.irr; x; y]) :: rest
   | _ -> fail "%s: ambient sample tail shape" file);
  ignore irr_sample;
  let code_words =
    List.concat_map (fun (op, operands) ->
      i32 (((List.length operands + 1) lsl 16) lor op)
      :: List.map i32 operands)
      (List.rev !code) in
  (* --- globals: types, constants, variable --- *)
  let global_words =
    [ i32 ((4 lsl 16) lor 23); i32 id_vec2; 5l; 2l;
      (* TypeImage: float, 2D, depth0, arrayed0, ms0,
         sampled1, format Rgba8(4) *)
      i32 ((9 lsl 16) lor 25); i32 id_image; 5l; 1l; 0l;
        0l; 0l; 1l; 4l;
      i32 ((3 lsl 16) lor 27); i32 id_sampled; i32 id_image;
      (* TypePointer UniformConstant(0) sampled *)
      i32 ((4 lsl 16) lor 32); i32 id_ptr; 0l; i32 id_sampled ]
    @ List.concat_map (fun (id, v) ->
        [ i32 ((4 lsl 16) lor 43); 5l; i32 id;
          Int32.bits_of_float v ])
        (List.rev !consts)
    @ [ i32 ((4 lsl 16) lor 59); i32 id_ptr; i32 id_var; 0l ] in
  let decoration_words =
    [ i32 ((4 lsl 16) lor 71); i32 id_var; 34l; 0l;
      i32 ((4 lsl 16) lor 71); i32 id_var; 33l; 4l ] in
  (* --- splice --- *)
  let func_off =
    match List.find_opt (fun (_, op, _) -> op = 54) ins with
    | Some (off, _, _) -> off
    | None -> fail "%s: OpFunction not found" file in
  let first_type_off =
    match List.find_opt (fun (_, op, _) ->
      op >= 19 && op <= 33) ins with
    | Some (off, _, _) -> off
    | None -> fail "%s: no type instruction" file in
  let entry =
    match List.find_opt (fun (_, op, _) -> op = 15) ins with
    | Some t -> t
    | None -> fail "%s: OpEntryPoint not found" file in
  let (entry_off, _, entry_len) = entry in
  let out = ref [] in
  let push w = out := w :: !out in
  let push_all l = List.iter push l in
  Array.iteri (fun i w ->
    if i = entry_off then begin
      (* entry point + atlas var in interface list *)
      push (i32 (((entry_len + 1) lsl 16) lor 15));
      for k = 1 to entry_len - 1 do push ws.(i + k) done;
      push (i32 id_var)
    end else if i > entry_off && i < entry_off + entry_len then
      ()
    else if i >= a.del_lo && i < a.del_hi then begin
      if i = a.del_lo then push_all code_words
    end else begin
      if i = first_type_off then push_all decoration_words;
      if i = func_off then push_all global_words;
      push w
    end) ws;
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
