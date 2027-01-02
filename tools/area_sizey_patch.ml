(* area sizeY SPIR-V patch (line1): both package fragments
   (package_shader PACKAGE_FRAGMENT_SPIRV and
   package_fog_shader PACKAGE_FOG_FRAGMENT_SPIRV, shared ids)
   gain the second panel extent in the light loop.

   Before: size vec4 x was the equal-area side
   sqrt(size*sizeY) packed CPU-side; the fragment squared it
   twice (atten denominator d2+size.x^2, rect r2=size.x^2/d2).
   After: the uniform carries both extents verbatim
   (x=size, y=sizeY, z=aspect, w=1 on area; spot keeps
   x=radius, y=angleDeg), and the fragment computes
     factor = (kind == 0) ? size.y : size.x
     atten denom d2 + size.x*factor, r2 = size.x*factor/d2
   so area uses the panel product size*sizeY (numerically
   the old squared equal-area side: calibrated frames do
   not move) and point/spot/sun keep size.x^2 exactly.

   Patch form: insert OpCompositeExtract size.y + OpSelect
   after the kind compares (ids 155 kind / 157 size.x /
   160 area-bool are anchor-checked), rewrite the two
   FMul 157*157 second operands to the select result, bump
   the id bound by 2. +11 words per fragment. Textual token
   surgery preserves the committed word formatting.
   Rerunning on a patched file refuses (exit 1).

   Usage: ocaml tools/area_sizey_patch.ml
   (run from repo root; patches both files in place) *)

let read_file p =
  let ic = open_in_bin p in
  let s = really_input_string ic (in_channel_length ic) in
  close_in ic; s

let write_file p s =
  let oc = open_out_bin p in
  output_string oc s; close_out oc

let fail fmt =
  Printf.ksprintf (fun m -> prerr_endline ("area_sizey_patch: " ^ m);
    exit 1) fmt

(* Locate the hex word tokens of one SPIR-V array: returns
   (start,end) text spans per word index. *)
let word_spans text marker =
  let mpos =
    try Str.search_forward (Str.regexp_string marker) text 0
    with Not_found -> fail "marker %s not found" marker in
  let rest = String.sub text mpos (String.length text - mpos) in
  let epos =
    try Str.search_forward (Str.regexp_string "];") rest 0
    with Not_found -> fail "array end not found for %s" marker in
  let body = String.sub rest 0 epos in
  let re = Str.regexp "0x[0-9a-fA-F]+" in
  let spans = ref [] in
  let rec go pos =
    try
      let k = Str.search_forward re body pos in
      let tok = Str.matched_string body in
      spans := (mpos + k, mpos + k + String.length tok,
                int_of_string tok) :: !spans;
      go (k + String.length tok)
    with Not_found -> () in
  go 0;
  Array.of_list (List.rev !spans)

let patch_file path marker =
  let text = read_file path in
  let spans = word_spans text marker in
  let n = Array.length spans in
  let word i = let (_, _, w) = spans.(i) in w in
  if word 0 <> 0x07230203 then fail "%s: bad SPIR-V magic" path;
  let bound = word 3 in
  (* Walk instructions, anchor-check the light-loop ids. *)
  let insert_at = ref (-1) in
  let fmuls = ref [] in
  let i = ref 5 in
  while !i < n do
    let w = word !i in
    let len = w lsr 16 and op = w land 0xffff in
    if len = 0 then fail "%s: zero-length instruction at %d" path !i;
    (* OpCompositeExtract type5 result157 from154 comp0 *)
    if op = 81 && len = 5 && word (!i+1) = 5 && word (!i+2) = 157
       && word (!i+3) = 154 && word (!i+4) = 0 then begin
      (* next three: FOrdEqual 158/159/160 kind vs 41/33/31 *)
      let expect j res k =
        if not (word j land 0xffff = 180 && word (j+2) = res
                && word (j+3) = 155 && word (j+4) = k)
        then fail "%s: kind compare anchor drift at %d" path j in
      expect (!i+5) 158 41;
      expect (!i+10) 159 33;
      expect (!i+15) 160 31;
      insert_at := !i + 20
    end;
    (* OpFMul type5 result a b with a=b=157: the two size^2 *)
    if op = 133 && len = 5 && word (!i+3) = 157
       && word (!i+4) = 157 then
      fmuls := !i :: !fmuls;
    i := !i + len
  done;
  if !insert_at < 0 then fail "%s: size.x extract anchor not found" path;
  let fmuls = List.rev !fmuls in
  if List.length fmuls <> 2 then
    fail "%s: expected 2 FMul 157*157, found %d (already patched?)"
      path (List.length fmuls);
  let id_y = bound and id_factor = bound + 1 in
  let hex w = Printf.sprintf "0x%08x" w in
  (* OpCompositeExtract len5; OpSelect len6 (type, result,
     cond, true, false). *)
  let inserted =
    [ (5 lsl 16) lor 81; 5; id_y; 154; 1;
      (6 lsl 16) lor 169; 5; id_factor; 160; id_y; 157 ] in
  (* Text surgery, back to front so spans stay valid:
     FMul second operands, insertion, bound. *)
  let text = ref text in
  let replace_span (a, b, _) s =
    text := String.sub !text 0 a ^ s
      ^ String.sub !text b (String.length !text - b) in
  List.iter (fun s -> replace_span spans.(s+4) (hex id_factor)) fmuls;
  let (ia, _, _) = spans.(!insert_at) in
  let ins_text =
    String.concat ", " (List.map hex inserted) ^ ",\n    " in
  text := String.sub !text 0 ia ^ ins_text
    ^ String.sub !text ia (String.length !text - ia);
  replace_span spans.(3) (hex (bound + 2));
  write_file path !text;
  Printf.printf "%s: %d -> %d words, bound %d -> %d, factor id %d\n"
    path n (n + List.length inserted) bound (bound + 2) id_factor

let () =
  patch_file "crates/hb_gpu/src/package_shader.rt"
    "pub const PACKAGE_FRAGMENT_SPIRV";
  patch_file "crates/hb_gpu/src/package_fog_shader.rt"
    "pub const PACKAGE_FOG_FRAGMENT_SPIRV"
