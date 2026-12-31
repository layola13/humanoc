(* texture_patch.ml -- line2 texture pipeline
   (2026-12-31): hand-assembled SPIR-V patch adding
   material texture sampling to the package vertex +
   both package fragments (package_shader
   PACKAGE_VERTEX_SPIRV / PACKAGE_FRAGMENT_SPIRV and
   package_fog_shader PACKAGE_FOG_FRAGMENT_SPIRV),
   same hand-sync form as the env patches before it
   (no glslangValidator on this machine). The contract
   is crates/hb_gpu/src/texture_atlas.rt +
   scene_consume texMaterials tail; this patcher is
   how the committed words are produced from the
   previous committed words. Re-running on patched
   words fails the anchor asserts (restore the shader
   files from git first).

   Vertex: TEXCOORD_0 input loc2 -> varying loc2.
   Fragments (shared early ids, asserted): uniform
   struct gains member 11 texMaterials[64] (struct of
   5 vec4, ArrayStride 80, offset 5264), binding5
   combined image sampler (texture atlas), uv input
   loc2. After the material extracts (base rgb 101,
   alpha 102, roughness 107, roughness-stated 108,
   normal 79) one branchless block:
     coord = mode==1 ? uv : boxed(world, n) / tscale
       boxed picks the dominant normal axis pair
       (x:(z,y) y:(x,z) z:(x,y), sign flips ignored,
       registered approximation of bob boxed mapping)
     texel(ch) = texture(atlas, rect.xy +
                 fract(coord) * rect.zw)   (all four
                 channels sampled always; zero rect
                 samples atlas corner, select discards)
     base  = has&1 ? base * srgb_decode(texel.rgb)
                   : base;  alpha *= texel.a likewise
     rough = has&2 ? roughTexel.g : roughness
             (stated flag forced on with the map)
     n     = has&8 ? normalize(T*tn.x + B*tn.y +
                     n*tn.z) : n, tn = texel.rgb*2-1,
             cotangent frame from DPdx/DPdy(world,coord)
     n     = has&4 ? normalize(n - (T*dHdx + B*dHdy))
                   : n, H = bump luminance, strength 1
   Later uses of 79/101/102/107/108 rewrite to the
   modulated ids. bob traced remains sole acceptance
   truth; the fast frame never enters preview/ledger. *)

let fail fmt =
  Printf.ksprintf (fun s ->
    prerr_endline ("texture_patch: " ^ s); exit 1) fmt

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

(* Instructions as mutable word arrays. *)
let parse ws =
  let acc = ref [] in
  let i = ref 5 in
  while !i < Array.length ws do
    let word = ws.(!i) in
    let len = Int32.to_int (Int32.shift_right_logical word 16) in
    if len = 0 then fail "zero-length instruction at %d" !i;
    acc := Array.sub ws !i len :: !acc;
    i := !i + len
  done;
  List.rev !acc

let opcode ins =
  Int32.to_int (Int32.logand ins.(0) 0xffffl)

let make op operands =
  let len = List.length operands + 1 in
  Array.of_list
    (Int32.of_int ((len lsl 16) lor op) :: operands)

let i32 n = Int32.of_int n
let f32 x = Int32.bits_of_float x

(* Fresh id allocator over the header bound. *)
let bound = ref 0
let fresh () = let id = !bound in incr bound; id

(* ---- vertex patch ---- *)

let patch_vertex file marker =
  let (prefix, ws, suffix) = split_array file marker in
  bound := Int32.to_int ws.(3);
  let ins = parse ws in
  (* Anchors: entry interface 16 17 18 19 20, bound 30. *)
  let entry = List.find (fun a -> opcode a = 15) ins in
  if Array.length entry <> 10 || entry.(5) <> 16l
     || entry.(9) <> 20l then
    fail "%s: vertex entry anchor mismatch" file;
  let vec2 = fresh () in
  let uv_in = fresh () in
  let uv_out = fresh () in
  let ptr_in = fresh () in
  let ptr_out = fresh () in
  let loaded = fresh () in
  (* float type id 4 (asserted by the TypeVector shape). *)
  let globals = [
    make 71 [i32 uv_in; i32 30; i32 2];   (* Location 2 *)
    make 71 [i32 uv_out; i32 30; i32 2];
    make 23 [i32 vec2; i32 4; i32 2];    (* TypeVector *)
    make 32 [i32 ptr_in; i32 1; i32 vec2];
    make 32 [i32 ptr_out; i32 3; i32 vec2];
    make 59 [i32 ptr_in; i32 uv_in; i32 1];
    make 59 [i32 ptr_out; i32 uv_out; i32 3];
  ] in
  let entry' =
    Array.append entry [| i32 uv_in; i32 uv_out |] in
  entry'.(0) <- i32 (((Array.length entry') lsl 16) lor 15);
  let (decorations, rest) =
    List.partition (fun a -> opcode a = 71 || opcode a = 72)
      globals in
  let last_decorate =
    List.fold_left (fun acc a ->
      if opcode a = 71 || opcode a = 72 then Some a else acc)
      None ins in
  let out = ref [] in
  List.iter (fun a ->
    if opcode a = 15 then out := entry' :: !out
    else if Some a = last_decorate then
      out := (List.rev decorations) @ (a :: !out)
    else if opcode a = 54 then
      out := a :: (List.rev rest) @ !out
    else if opcode a = 253 then begin
      (* before Return: load + store uv *)
      out := a
        :: make 62 [i32 uv_out; i32 loaded]
        :: make 61 [i32 vec2; i32 loaded; i32 uv_in]
        :: !out
    end else out := a :: !out) ins;
  let words =
    Array.concat (Array.sub ws 0 5 :: List.rev !out) in
  words.(3) <- i32 !bound;
  write_all file (prefix ^ render_words words ^ suffix);
  Printf.printf "%s %s: %d -> %d words, bound %d\n"
    file marker (Array.length ws) (Array.length words) !bound

(* ---- fragment patch ---- *)

(* Operand-id rewrite for one instruction: replace old id
   with new in id positions only (literal operands of
   ExtInst/VectorShuffle/CompositeExtract/merge skipped). *)
let rewrite a pairs =
  let op = opcode a in
  let n = Array.length a in
  let range =
    match op with
    | 12 -> (5, n)          (* ExtInst: skip set+inst *)
    | 79 -> (3, 5)          (* VectorShuffle vecs *)
    | 81 -> (3, 4)          (* CompositeExtract composite *)
    | 62 -> (1, n)          (* Store *)
    | 249 | 250 -> (1, n)   (* Branch/Conditional *)
    | 246 | 247 -> (1, 2)   (* merge label only *)
    | 54 | 248 | 252 | 253 | 56 -> (n, n)
    | _ -> (3, n)           (* type+result ops *)
  in
  let (lo, hi) = range in
  for k = lo to hi - 1 do
    List.iter (fun (old_id, new_id) ->
      if a.(k) = i32 old_id then a.(k) <- i32 new_id) pairs
  done

let patch_fragment file marker =
  let (prefix, ws, suffix) = split_array file marker in
  bound := Int32.to_int ws.(3);
  let ins = parse ws in
  (* Anchors: uniform struct 15 (11 members, or 12 with
     line3 clearcoat member11 @10384 already appended;
     texMaterials takes the next member index either
     way, offset 5264 in the reserved tail gap),
     material extracts 101/102/107/108, entry head. *)
  let ustruct =
    List.find (fun a -> opcode a = 30 && a.(1) = 15l) ins in
  if Array.length ustruct <> 13
     && Array.length ustruct <> 14 then
    fail "%s: uniform struct anchor mismatch" file;
  let member_idx = Array.length ustruct - 2 in
  let entry = List.find (fun a -> opcode a = 15) ins in
  if entry.(5) <> 25l || entry.(6) <> 26l then
    fail "%s: fragment entry anchor mismatch" file;
  (* Fresh global ids. *)
  let vec2 = fresh () in
  let tex_struct = fresh () in
  let tex_array = fresh () in
  let image_t = fresh () in
  let sampler_t = fresh () in
  let sampled_t = fresh () in
  let ptr_sampled = fresh () in
  let atlas_var = fresh () in
  let ptr_uv_in = fresh () in
  let uv_var = fresh () in
  let c11 = fresh () in
  let c_u1 = fresh () in
  let c_u2 = fresh () in
  let c_u4 = fresh () in
  let c_u8 = fresh () in
  let f_half = fresh () in
  let f_004045 = fresh () in
  let f_1292 = fresh () in
  let f_0055 = fresh () in
  let f_1055 = fresh () in
  let f_24 = fresh () in
  let f_lum = fresh () in
  let lum_vec = fresh () in
  let exp_vec = fresh () in
  let globals = [
    make 71 [i32 tex_struct; i32 2];            (* Block *)
    make 72 [i32 tex_struct; i32 0; i32 35; i32 0];
    make 72 [i32 tex_struct; i32 1; i32 35; i32 16];
    make 72 [i32 tex_struct; i32 2; i32 35; i32 32];
    make 72 [i32 tex_struct; i32 3; i32 35; i32 48];
    make 72 [i32 tex_struct; i32 4; i32 35; i32 64];
    make 71 [i32 tex_array; i32 6; i32 80];    (* ArrayStride *)
    make 72 [i32 15; i32 member_idx; i32 35; i32 5264];
    make 71 [i32 atlas_var; i32 34; i32 0];    (* DescriptorSet *)
    make 71 [i32 atlas_var; i32 33; i32 5];    (* Binding 5 *)
    make 71 [i32 uv_var; i32 30; i32 2];       (* Location 2 *)
    make 23 [i32 vec2; i32 5; i32 2];
    make 30 [i32 tex_struct; i32 7; i32 7; i32 7; i32 7; i32 7];
    make 28 [i32 tex_array; i32 tex_struct; i32 51];
    make 25 [i32 image_t; i32 5; i32 1; i32 0; i32 0;
             i32 0; i32 1; i32 0];
    make 26 [i32 sampler_t];
    make 27 [i32 sampled_t; i32 image_t];
    make 32 [i32 ptr_sampled; i32 0; i32 sampled_t];
    make 32 [i32 ptr_uv_in; i32 1; i32 vec2];
    make 59 [i32 ptr_sampled; i32 atlas_var; i32 0];
    make 59 [i32 ptr_uv_in; i32 uv_var; i32 1];
    make 43 [i32 9; i32 c11; i32 member_idx];
    make 43 [i32 8; i32 c_u1; i32 1];
    make 43 [i32 8; i32 c_u2; i32 2];
    make 43 [i32 8; i32 c_u4; i32 4];
    make 43 [i32 8; i32 c_u8; i32 8];
    make 43 [i32 5; i32 f_half; f32 0.5];
    make 43 [i32 5; i32 f_004045; f32 0.04045];
    make 43 [i32 5; i32 f_1292; f32 12.92];
    make 43 [i32 5; i32 f_0055; f32 0.055];
    make 43 [i32 5; i32 f_1055; f32 1.055];
    make 43 [i32 5; i32 f_24; f32 2.4];
    make 43 [i32 5; i32 f_lum; f32 0.299];
    make 44 [i32 6; i32 lum_vec; i32 f_lum;
             i32 (fresh ()); i32 (fresh ())];
  ] in
  (* Fix the luminance composite constants properly: the
     two fresh ids above need OpConstants; rebuild tail. *)
  let globals =
    let g = List.rev (List.tl (List.rev globals)) in
    let c587 = fresh () in
    let c114 = fresh () in
    g @ [
      make 43 [i32 5; i32 c587; f32 0.587];
      make 43 [i32 5; i32 c114; f32 0.114];
      make 44 [i32 6; i32 lum_vec; i32 f_lum;
               i32 c587; i32 c114];
      make 44 [i32 6; i32 exp_vec; i32 f_24; i32 f_24;
               i32 f_24];
    ] in
  (* Sampling block, emitted after CompositeExtract 108. *)
  let block = ref [] in
  let emit op operands = block := make op operands :: !block in
  let e1 ty op args =
    let id = fresh () in
    emit op (i32 ty :: i32 id :: List.map i32 args); id in
  let ext ty inst args = e1 ty 12 (1 :: inst :: args) in
  (* types: float 5, vec3 6, vec4 7, uint 8, bool 10 *)
  let uv = e1 vec2 61 [uv_var] in
  let sampled = e1 sampled_t 61 [atlas_var] in
  let rects = Array.init 5 (fun m ->
    let ptr = e1 21 65 [29; c11; 91; 42 + m] in
    e1 7 61 [ptr]) in
  let params = rects.(4) in
  let tscale = e1 5 81 [params; 0] in
  let mode = e1 5 81 [params; 1] in
  let has = e1 5 81 [params; 2] in
  let has_u = e1 8 109 [has] in
  let flag bit =
    let masked = e1 8 199 [has_u; bit] in
    e1 10 171 [masked; 53] in
  let has_base = flag c_u1 in
  let has_rough = flag c_u2 in
  let has_bump = flag c_u4 in
  let has_normal = flag c_u8 in
  let mode_uv = e1 10 180 [mode; 32] in
  let mode_boxed = e1 10 180 [mode; 33] in
  let tscale_safe = e1 5 169 [mode_boxed; tscale; 32] in
  (* boxed coord by dominant axis of n (79) *)
  let abs_n = ext 6 4 [79] in
  let nx = e1 5 81 [abs_n; 0] in
  let ny = e1 5 81 [abs_n; 1] in
  let nz = e1 5 81 [abs_n; 2] in
  let x_ge_y = e1 10 188 [ny; nx] in
  let x_ge_z = e1 10 188 [nz; nx] in
  let x_dom = e1 10 167 [x_ge_y; x_ge_z] in
  let y_ge_z = e1 10 188 [nz; ny] in
  let coord_x = e1 vec2 79 [67; 67; 2; 1] in
  let coord_y = e1 vec2 79 [67; 67; 0; 2] in
  let coord_z = e1 vec2 79 [67; 67; 0; 1] in
  let coord_yz = e1 vec2 169 [y_ge_z; coord_y; coord_z] in
  let coord_boxed0 = e1 vec2 169 [x_dom; coord_x; coord_yz] in
  let inv_ts = e1 5 136 [32; tscale_safe] in
  let coord_boxed = e1 vec2 142 [coord_boxed0; inv_ts] in
  let coord = e1 vec2 169 [mode_uv; uv; coord_boxed] in
  let fract_coord = ext vec2 10 [coord] in
  let sample rect =
    let rect_xy = e1 vec2 79 [rect; rect; 0; 1] in
    let rect_zw = e1 vec2 79 [rect; rect; 2; 3] in
    let scaled = e1 vec2 133 [fract_coord; rect_zw] in
    let atlas_uv = e1 vec2 129 [rect_xy; scaled] in
    e1 7 87 [sampled; atlas_uv] in
  let base_tex = sample rects.(0) in
  let rough_tex = sample rects.(1) in
  let bump_tex = sample rects.(2) in
  let normal_tex = sample rects.(3) in
  (* base colour: exact sRGB decode, tint multiply *)
  let tex_rgb = e1 6 79 [base_tex; base_tex; 0; 1; 2] in
  let lo = e1 6 142 [tex_rgb;
    e1 5 136 [32; f_1292]] in
  let shifted = e1 6 129 [tex_rgb;
    e1 6 80 [f_0055; f_0055; f_0055]] in
  let scaled = e1 6 142 [shifted;
    e1 5 136 [32; f_1055]] in
  let hi = ext 6 26 [scaled; exp_vec] in
  (* Exact sRGB decode per component (scalar select). *)
  let decode_comp c =
    let v = e1 5 81 [tex_rgb; c] in
    let lo_c = e1 5 81 [lo; c] in
    let hi_c = e1 5 81 [hi; c] in
    let cond = e1 10 188 [v; f_004045] in
    e1 5 169 [cond; lo_c; hi_c] in
  let dec = e1 6 80 [decode_comp 0; decode_comp 1;
                      decode_comp 2] in
  let base_mul = e1 6 133 [101; dec] in
  let base_new = e1 6 169 [has_base; base_mul; 101] in
  let tex_a = e1 5 81 [base_tex; 3] in
  let alpha_mul = e1 5 133 [102; tex_a] in
  let alpha_new = e1 5 169 [has_base; alpha_mul; 102] in
  (* roughness from rough texel green *)
  let rough_g = e1 5 81 [rough_tex; 1] in
  let rough_new = e1 5 169 [has_rough; rough_g; 107] in
  let rough_stated_new = e1 5 169 [has_rough; 32; 108] in
  (* cotangent frame + normal perturb *)
  let dpdx = e1 6 207 [67] in
  let dpdy = e1 6 208 [67] in
  let dcdx = e1 vec2 207 [coord] in
  let dcdy = e1 vec2 208 [coord] in
  let dcdx_x = e1 5 81 [dcdx; 0] in
  let dcdx_y = e1 5 81 [dcdx; 1] in
  let dcdy_x = e1 5 81 [dcdy; 0] in
  let dcdy_y = e1 5 81 [dcdy; 1] in
  let _ = (dcdx_x, dcdy_x) in
  let t0 = e1 6 142 [dpdx; dcdy_y] in
  let t1 = e1 6 142 [dpdy; dcdx_y] in
  let t_raw = e1 6 131 [t0; t1] in
  let tangent = ext 6 69 [t_raw] in
  let bitangent = ext 6 68 [79; tangent] in
  let tn_rgb = e1 6 79 [normal_tex; normal_tex; 0; 1; 2] in
  let tn = e1 6 131 [
    e1 6 142 [tn_rgb; 33];
    e1 6 80 [32; 32; 32]] in
  let tn_x = e1 5 81 [tn; 0] in
  let tn_y = e1 5 81 [tn; 1] in
  let tn_z = e1 5 81 [tn; 2] in
  let n_pert = ext 6 69 [
    e1 6 129 [
      e1 6 129 [e1 6 142 [tangent; tn_x];
                e1 6 142 [bitangent; tn_y]];
      e1 6 142 [79; tn_z]]] in
  let n1 = e1 6 169 [has_normal; n_pert; 79] in
  (* bump: luminance height derivative perturb *)
  let bump_rgb = e1 6 79 [bump_tex; bump_tex; 0; 1; 2] in
  let height = e1 5 148 [bump_rgb; lum_vec] in
  let dhdx = e1 5 207 [height] in
  let dhdy = e1 5 208 [height] in
  let n_bump = ext 6 69 [
    e1 6 131 [n1;
      e1 6 129 [e1 6 142 [tangent; dhdx];
                e1 6 142 [bitangent; dhdy]]]] in
  let n_new = e1 6 169 [has_bump; n_bump; n1] in
  let block = List.rev !block in
  let pairs = [(79, n_new); (101, base_new);
               (102, alpha_new); (107, rough_new);
               (108, rough_stated_new)] in
  (* Assemble: entry +uv, struct +member, globals before
     function, block after extract 108, rewrite after. *)
  let entry' = Array.append entry [| i32 uv_var |] in
  entry'.(0) <- i32 (((Array.length entry') lsl 16) lor 15);
  let ustruct' = Array.append ustruct [| i32 tex_array |] in
  ustruct'.(0) <-
    i32 (((Array.length ustruct') lsl 16) lor 30);
  let (decorations, rest) =
    List.partition (fun a -> opcode a = 71 || opcode a = 72)
      globals in
  (* tex struct/array types must be defined before the
     uniform struct that embeds the array (no forward
     type references). *)
  let (tex_types, rest) =
    List.partition (fun a ->
      (opcode a = 30 && a.(1) = i32 tex_struct)
      || (opcode a = 28 && a.(1) = i32 tex_array)) rest in
  let last_decorate =
    List.fold_left (fun acc a ->
      if opcode a = 71 || opcode a = 72 then Some a else acc)
      None ins in
  let out = ref [] in
  let inserted = ref false in
  List.iter (fun a ->
    if opcode a = 15 then out := entry' :: !out
    else if Some a = last_decorate then
      out := (List.rev decorations) @ (a :: !out)
    else if opcode a = 30 && a.(1) = 15l then
      out := ustruct' :: (List.rev tex_types) @ !out
    else if opcode a = 54 then
      out := a :: (List.rev rest) @ !out
    else if not !inserted && opcode a = 81
            && a.(2) = 108l then begin
      out := (List.rev block) @ (a :: !out);
      inserted := true
    end else begin
      if !inserted then rewrite a pairs;
      out := a :: !out
    end) ins;
  if not !inserted then
    fail "%s: extract-108 anchor not found" file;
  let words =
    Array.concat (Array.sub ws 0 5 :: List.rev !out) in
  words.(3) <- i32 !bound;
  write_all file (prefix ^ render_words words ^ suffix);
  Printf.printf "%s %s: %d -> %d words, bound %d\n"
    file marker (Array.length ws) (Array.length words) !bound

let () =
  patch_vertex "crates/hb_gpu/src/package_shader.rt"
    "PACKAGE_VERTEX_SPIRV";
  patch_fragment "crates/hb_gpu/src/package_shader.rt"
    "PACKAGE_FRAGMENT_SPIRV";
  patch_fragment "crates/hb_gpu/src/package_fog_shader.rt"
    "PACKAGE_FOG_FRAGMENT_SPIRV"
