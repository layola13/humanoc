(* material cap SPIR-V patch: both package fragments
   (package_shader PACKAGE_FRAGMENT_SPIRV and
   package_fog_shader PACKAGE_FOG_FRAGMENT_SPIRV, shared ids)
   widen the scene-uniform materials array 64 -> 512 and
   move the envIbl tail members after it.

   Before: materials[64] @1120, envIbl0/1/2 @5216/5232/5248
   (scene_consume layout 1120 + 64*64 + 48).
   After: materials[512] @1120, envIbl0/1/2
   @33888/33904/33920 (1120 + 512*64 + 48 = 33936B).
   Distinct-material dedup lives CPU-side
   (scene_consume::material_slots); the shader only sees
   the wider array and the moved tail. Word count and id
   bound unchanged: three member-offset literals and the
   array-length OpConstant value change in place. The
   length constant must be used only by the array type;
   a shared constant refuses instead of silently widening
   whatever else reads it. Rerunning on a patched file
   refuses (anchors no longer match).

   Usage: ocaml tools/material_cap_patch.ml
   (run from repo root; patches both files in place) *)
#load "str.cma";;

let read_file p =
  let ic = open_in_bin p in
  let s = really_input_string ic (in_channel_length ic) in
  close_in ic; s

let write_file p s =
  let oc = open_out_bin p in
  output_string oc s; close_out oc

let fail fmt =
  Printf.ksprintf (fun m -> prerr_endline ("material_cap_patch: " ^ m);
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
  (* Walk instructions collecting anchors. OpMemberDecorate
     = 72 (struct, member, Offset=35, value); OpTypeStruct
     = 30 (result, member types...); OpTypeArray = 28
     (result, element, length const); OpConstant = 43
     (type, result, value). *)
  let uniform_struct = ref (-1) in
  let tail_offsets = ref [] in
  let struct_members = Hashtbl.create 16 in
  let array_len_const = Hashtbl.create 16 in
  let const_value = Hashtbl.create 64 in
  let const_use = Hashtbl.create 64 in
  let i = ref 5 in
  while !i < n do
    let w = word !i in
    let len = w lsr 16 and op = w land 0xffff in
    if len = 0 then fail "%s: zero-length instruction at %d" path !i;
    if op = 72 && len = 5 && word (!i + 3) = 35 then begin
      let st = word (!i + 1) and mem = word (!i + 2)
      and off = word (!i + 4) in
      if mem = 7 && off = 1120 then uniform_struct := st;
      if mem >= 8 && mem <= 10 then
        tail_offsets := (st, mem, off, !i + 4) :: !tail_offsets
    end;
    if op = 30 && len >= 2 then begin
      let members = ref [] in
      for k = len - 1 downto 2 do
        members := word (!i + k) :: !members
      done;
      Hashtbl.replace struct_members (word (!i + 1)) !members
    end;
    if op = 28 && len = 4 then
      Hashtbl.replace array_len_const (word (!i + 1))
        (word (!i + 3));
    if op = 43 && len = 4 then
      Hashtbl.replace const_value (word (!i + 2))
        (word (!i + 3), !i + 3);
    (* Count operand uses of every id (result ids excluded
       only for OpConstant itself, handled by caller). *)
    for k = 1 to len - 1 do
      let id = word (!i + k) in
      let c = try Hashtbl.find const_use id with Not_found -> 0 in
      Hashtbl.replace const_use id (c + 1)
    done;
    i := !i + len
  done;
  if !uniform_struct < 0 then
    fail "%s: materials member (7 @1120) anchor not found" path;
  let members =
    try Hashtbl.find struct_members !uniform_struct
    with Not_found -> fail "%s: uniform struct type missing" path in
  if List.length members <> 11 then
    fail "%s: uniform struct has %d members, want 11"
      path (List.length members);
  let array_id = List.nth members 7 in
  let len_const =
    try Hashtbl.find array_len_const array_id
    with Not_found -> fail "%s: materials array type missing" path in
  let (len_value, len_span) =
    try Hashtbl.find const_value len_const
    with Not_found -> fail "%s: array length const missing" path in
  if len_value <> 64 then
    fail "%s: materials array length %d, want 64 (patched?)"
      path len_value;
  (* Uses: its own OpConstant result + the OpTypeArray
     operand. Anything more means the constant is shared. *)
  let uses = try Hashtbl.find const_use len_const
    with Not_found -> 0 in
  if uses <> 2 then
    fail "%s: length const id %d used %d times, want 2 (shared?)"
      path len_const uses;
  let expect_tail = [(8, 5216, 33888); (9, 5232, 33904);
                     (10, 5248, 33920)] in
  let edits = ref [(len_span, 512)] in
  List.iter (fun (mem, old_off, new_off) ->
    let found = List.filter (fun (st, m, _, _) ->
      st = !uniform_struct && m = mem) !tail_offsets in
    match found with
    | [(_, _, off, span)] ->
      if off <> old_off then
        fail "%s: envIbl member %d offset %d, want %d"
          path mem off old_off;
      edits := (span, new_off) :: !edits
    | _ -> fail "%s: envIbl member %d anchor count %d"
        path mem (List.length found)) expect_tail;
  let hex w = Printf.sprintf "0x%08x" w in
  let text = ref text in
  (* Back to front so spans stay valid. *)
  let edits = List.sort (fun (a, _) (b, _) -> compare b a) !edits in
  List.iter (fun (span, v) ->
    let (a, b, _) = spans.(span) in
    text := String.sub !text 0 a ^ hex v
      ^ String.sub !text b (String.length !text - b)) edits;
  write_file path !text;
  Printf.printf "%s: materials[64]->[512], envIbl tail \
                 5216/5232/5248 -> 33888/33904/33920, %d words\n%!"
    path n

let () =
  patch_file "crates/hb_gpu/src/package_shader.rt"
    "PACKAGE_FRAGMENT_SPIRV";
  patch_file "crates/hb_gpu/src/package_fog_shader.rt"
    "PACKAGE_FOG_FRAGMENT_SPIRV"
