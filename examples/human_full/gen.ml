(* Human full (line 8, human-domain integration): ONE complete
   character assembled from the five landed human examples,
   through the existing project form only (part= + mat= +
   rig=custom bone=/clipdecl=/clippose=/pose=; no project
   parsing changed, no shared code touched).

   Integration path -- reuse, not reimplementation. This glue
   runs the sibling example generators with cwd = this
   directory, so their GLB parts land here, then translates
   the parts of the one chosen character onto a single body
   and deletes the contrast variants the siblings also bake:
     ../clothing/gen.ml  hb_cli solve-human parameterized
       body A (gender=0 age=0.5 muscle=0.15 weight=0.1
       height=0.42, the clothing bind body, delete-verts
       recessed) + mhclo-anchor fitted garment A, both
       baked at x=-0.65 -> translated to x=0 here.
     ../eye/gen.ml       procedural eye parts (sclera, veins,
       iris, iris_inner, limbal, pupil, cornea, lid, both
       sides) baked around the origin -> translated to the
       measured eye position on the body head. Defaults are
       normalised to one person (right eye = left parameter
       set, fixation = this scene's camera distance) via
       env defaults below; HUMANOC_EYE_L/_R/
       HUMANOC_EYE_FIXATION_M still override per run.
     ../hair/gen.ml      hb_cli groom-bake strand-tube
       bake, variant A (length=55% density=3800 frizz=14
       seed=42; HUMANOC_HAIR_A overrides) on a mannequin
       bust at x=-0.30 -> translated onto the body head.
     human_rig form      core bones extracted here from the
       same CC0 rig.default.json with the same wanted table
       and parent validation as ../human_rig/gen.ml (that
       generator writes beside its own script, so it cannot
       be run into this directory), uniformly scaled from
       rig height to the measured body height; wave clip +
       base pose copied from human_rig.humanoc.
   Placement is measured, not eyeballed constants: body top,
   head-band centre and face-front depth are read back from
   the baked body GLB, and eye/hair translations derive
   from them (printed every run). Parts keep their sibling
   materials via the part=/mat= lines in human_full.humanoc
   (eye colours = eye example left set on both sides).
   Bind form: body and garment whole-pose bind (bob
   automatic weights, kind body/wear), hair and every eye
   part bound rigidly to the head bone (kind hair/eye),
   ground bound to root. The wave clip therefore swings
   the body's left arm and the garment with it, head parts
   follow the head swing.

   BLOCKED / approximation ledger (registered, not faked;
   mirrored in human_full.humanoc header):
   - Body parameters are fixed to clothing variant A:
     clothing gen.ml exposes no parameter env and the
     garment is anchor-fitted to A, so HUMANOC_HUMAN_A/B
     (examples/human) are NOT consumed here. A different
     body needs the garment re-fit (hb_cli has no clothing
     command yet, see clothing.humanoc).
   - Hair coverage/volume/part/curl groom keys are not
     consumed by groom-bake yet (refused loudly there).
     The scalp cap was
     authored for the mannequin ellipsoid; here it is only
     translated to the measured head centre, not fitted
     to the mpfb scalp surface or root-bound to body
     verts. bob fur() has no project/pipe surface and
     strand dynamics are blocked (see hair.humanoc).
   - Eye placement derives from the head-band bbox, not
     from mpfb eye-socket landmarks/joint bones (face
     bones are not extracted). Iris/sclera texture bake
     cannot reach bob mat() (no texture= key), cornea is
     alpha+clearcoat without refraction, blink/gaze
     animation has no bob surface, and the right lid
     openness is hard-coded lower in eye gen.ml (static
     asymmetric lid inherited). Eye/hair parts are rigid
     on the head bone while the body head deforms by
     automatic weights, so small relative drift under the
     head swing is possible.
   - Rig is the 23-bone core (fingers/toes/face bones not
     declared), uniformly scaled to body height, not
     fitted per-bone to the morphed proportions. Explicit
     skin weights (weights.default.json) have no bob
     import surface; automatic weights stand in. The
     garment follows the clip by automatic weights, not
     by re-applying its mhclo anchors under pose; cloth
     simulation is blocked on bob (see clothing.humanoc).
   - No teeth/tongue/brow/lash/beard parts; the parametric
     Extract/ECS build is not consumed by the project
     form (part= declared parts only, see project.rt).

   Data (CC0 only, read-only, never copied into this repo):
   $MPFB_DATA or ~/workspace/refs/mpfb2/src/mpfb/data
   (rig.default.json here; solve-human/clothing read the
   rest). GPL code: none read/copied. hb_cli location is
   clothing gen.ml's business ($HB_CLI else
   ../../build/hb_cli relative to this directory).
   Generated .glb parts are gitignored (examples/*/*.glb)
   and regenerated on every build/render by
   tools/humanoc.ml (cwd = this directory);
   human_full.humanoc is rewritten identically every run
   (bone scale derives from the measured body height).
   Run (480p, 5 s video):
     ocaml tools/humanoc.ml render \
       --project examples/human_full/human_full.humanoc \
       --out build/examples/human_full --fast \
       --size 854x480 --frames 150 --fps 30 \
       --render human_full.gif *)
#load "unix.cma";;
#use "../../tools/glb.ml";;

let fail fmt =
  Printf.ksprintf
    (fun msg -> prerr_endline ("human_full gen: " ^ msg); exit 1)
    fmt

type vec = float * float * float

(* ---------- sibling generators, run into this directory ---------- *)

(* Eye defaults for one person in this scene, set only when the
   caller did not override: right eye takes the left parameter
   set (eye gen.ml defaults are an L/R contrast pair), and
   fixation moves from the eye close-up's 0.24 m to this
   scene's camera distance so vergence aims at the camera. *)
let eye_env_defaults () =
  let set_default key value =
    match Sys.getenv_opt key with
    | Some v when v <> "" -> ()
    | _ -> Unix.putenv key value
  in
  set_default "HUMANOC_EYE_R"
    "iris_size=50,pupil_size=40,limbal_ring=55,veins=55,\
     inner_mix=35,cornea_size=0.165,rotation=0,seed=80997,\
     crypts=50";
  set_default "HUMANOC_EYE_FIXATION_M" "3.1"

let run_sibling name =
  let path = "../" ^ name ^ "/gen.ml" in
  if not (Sys.file_exists path) then
    fail "sibling generator missing: %s" path;
  Printf.printf "+ ocaml %s\n%!" path;
  match Sys.command ("ocaml " ^ Filename.quote path) with
  | 0 -> ()
  | code -> fail "sibling generator %s failed (exit %d)" path code

(* ---------- GLB read + translate (layout asserted) ---------- *)

(* Same accessor layout contract as clothing gen.ml's reader
   (float32 POSITION+NORMAL, uint32 indices, positions |
   normals | indices), extended to carry normals through.
   Anything else fails loudly: format drift in a sibling
   generator or hb_cli glb_bake must surface here. Returns
   scene-frame (position, normal) pairs and triangles. *)
let read_glb path : (vec * vec) array * (int * int * int) list =
  let ic =
    try open_in_bin path
    with Sys_error msg -> fail "cannot open part %s: %s" path msg
  in
  let len = in_channel_length ic in
  let buf = Bytes.create len in
  really_input ic buf 0 len;
  close_in ic;
  let u32 off =
    Char.code (Bytes.get buf off)
    lor (Char.code (Bytes.get buf (off + 1)) lsl 8)
    lor (Char.code (Bytes.get buf (off + 2)) lsl 16)
    lor (Char.code (Bytes.get buf (off + 3)) lsl 24)
  in
  if len < 20 || Bytes.sub_string buf 0 4 <> "glTF" || u32 4 <> 2
     || u32 8 <> len then
    fail "%s: not a GLB v2 file of its stated length" path;
  let json_len = u32 12 in
  if Bytes.sub_string buf 16 4 <> "JSON" then
    fail "%s: first chunk is not JSON" path;
  let json = Bytes.sub_string buf 20 json_len in
  let bin_off = 20 + json_len in
  if bin_off + 8 > len || Bytes.sub_string buf (bin_off + 4) 4 <> "BIN\000"
  then fail "%s: second chunk is not BIN" path;
  let bin_len = u32 bin_off in
  let bin = bin_off + 8 in
  if bin + bin_len > len then fail "%s: BIN chunk overruns file" path;
  let ints_of_key key =
    let needle = "\"" ^ key ^ "\":" in
    let nlen = String.length needle and jlen = String.length json in
    let rec scan i acc =
      if i + nlen > jlen then List.rev acc
      else if String.sub json i nlen = needle then begin
        let j = ref (i + nlen) in
        while !j < jlen && json.[!j] >= '0' && json.[!j] <= '9' do
          incr j
        done;
        if !j = i + nlen then fail "%s: bad %s value in GLB JSON" path key;
        scan !j (int_of_string (String.sub json (i + nlen) (!j - i - nlen)) :: acc)
      end
      else scan (i + 1) acc
    in
    scan 0 []
  in
  let counts = ints_of_key "count" in
  let offsets = ints_of_key "byteOffset" in
  let ctypes = ints_of_key "componentType" in
  let nv, nidx =
    match counts, offsets, ctypes with
    | [ nv; nv2; nidx ], [ 0; o1; o2 ], [ 5126; 5126; 5125 ]
      when nv = nv2 && nv > 0 && nidx > 0 && nidx mod 3 = 0
           && o1 = 12 * nv && o2 = 24 * nv
           && bin_len >= 24 * nv + 4 * nidx ->
        (nv, nidx)
    | _ ->
        fail "%s: unexpected GLB accessor layout (counts/offsets/types \
              drifted from tools/glb.ml / hb_cli glb_bake)" path
  in
  let f32 off =
    let byte i = Int32.of_int (Char.code (Bytes.get buf (off + i))) in
    Int32.float_of_bits
      (Int32.logor (byte 0)
         (Int32.logor (Int32.shift_left (byte 1) 8)
            (Int32.logor (Int32.shift_left (byte 2) 16)
               (Int32.shift_left (byte 3) 24))))
  in
  (* glTF Y-up (x, y, z) -> scene Z-up (x, -z, y). *)
  let scene off = (f32 off, -. f32 (off + 8), f32 (off + 4)) in
  let verts =
    Array.init nv (fun i ->
        (scene (bin + 12 * i), scene (bin + 12 * nv + 12 * i)))
  in
  let idx_off = bin + 24 * nv in
  let tris =
    List.init (nidx / 3) (fun t ->
        let o = idx_off + 12 * t in
        (u32 o, u32 (o + 4), u32 (o + 8)))
  in
  List.iter
    (fun (a, b, c) ->
       List.iter
         (fun i ->
            if i < 0 || i >= nv then
              fail "%s: triangle index %d out of range" path i)
         [ a; b; c ])
    tris;
  (verts, tris)

let translate (dx, dy, dz) ((x, y, z), n) = ((x +. dx, y +. dy, z +. dz), n)

(* Read [src], translate, write [dst] (may equal [src] only via
   a temp name the caller manages; here src <> dst always). *)
let move_part src dst delta =
  let (verts, tris) = read_glb src in
  let moved = Array.map (translate delta) verts in
  Glb.write dst (Array.to_list moved) tris;
  Printf.printf "%s -> %s: %d verts, %d tris, delta (%.3f, %.3f, %.3f)\n%!"
    src dst (Array.length verts) (List.length tris)
    (let (a, _, _) = delta in a)
    (let (_, b, _) = delta in b)
    (let (_, _, c) = delta in c);
  moved

let remove name = try Sys.remove name with Sys_error _ -> ()

(* ---------- measured placement from the baked body ---------- *)

let bbox verts =
  Array.fold_left
    (fun ((x0, y0, z0), (x1, y1, z1)) ((x, y, z), _) ->
       ((min x0 x, min y0 y, min z0 z), (max x1 x, max y1 y, max z1 z)))
    ((infinity, infinity, infinity), (neg_infinity, neg_infinity, neg_infinity))
    verts

(* Head band: verts in the top 13 cm below the crown. Centre y
   is the band's y mid; face front is the foremost y in the
   eye x-band at eye height (brow/ridge depth, nose excluded
   by the |x| floor). *)
let head_placement body =
  let ((_, _, _), (_, _, top)) = bbox body in
  if not (top > 1.0 && top < 2.2) then
    fail "body height %.3f m outside plausible range" top;
  let eye_z = top -. 0.099 in
  let band =
    Array.to_list body
    |> List.filter (fun ((_, _, z), _) -> z >= top -. 0.13 && z <= top)
  in
  if band = [] then fail "no body verts in head band";
  let ys = List.map (fun ((_, y, _), _) -> y) band in
  let y_min = List.fold_left min infinity ys in
  let y_max = List.fold_left max neg_infinity ys in
  let head_cy = (y_min +. y_max) /. 2.0 in
  let front =
    Array.to_list body
    |> List.filter (fun ((x, _, z), _) ->
           abs_float x >= 0.02 && abs_float x <= 0.045
           && z >= eye_z -. 0.01 && z <= eye_z +. 0.015)
    |> List.map (fun ((_, y, _), _) -> y)
  in
  if front = [] then fail "no body verts in eye band";
  let face_front = List.fold_left min infinity front in
  (* Globe centre 15 mm behind the ridge front: cornea/lid
     front lands ~flush with the brow (globe radius 13.09 mm
     in eye gen.ml). *)
  let eye_y = face_front +. 0.015 in
  (top, head_cy, eye_y, eye_z)

(* ---------- rig extraction (human_rig form) ---------- *)

let data_dir () =
  match Sys.getenv_opt "MPFB_DATA" with
  | Some d when d <> "" -> d
  | _ ->
      (match Sys.getenv_opt "HOME" with
       | Some home -> home ^ "/workspace/refs/mpfb2/src/mpfb/data"
       | None -> fail "set $MPFB_DATA to the mpfb2 CC0 data directory")

let read_file path =
  let ic =
    try open_in path
    with Sys_error _ ->
      fail "CC0 data file missing: %s (set $MPFB_DATA)" path
  in
  let buf = Buffer.create 65536 in
  (try
     while true do Buffer.add_channel buf ic 65536 done
   with End_of_file -> ());
  close_in ic;
  Buffer.contents buf

let find_from text needle start =
  let n = String.length text and m = String.length needle in
  let rec go i =
    if i + m > n then fail "rig data: %S not found" needle
    else if String.sub text i m = needle then i
    else go (i + 1)
  in
  go start

type bone = {
  name : string;
  parent : string;
  head : vec;
  tail : vec;
}

let project_name mpfb =
  let n = String.length mpfb in
  if n > 2 && mpfb.[n - 2] = '.' then
    String.sub mpfb 0 (n - 2) ^ "_"
    ^ String.make 1 (Char.lowercase_ascii mpfb.[n - 1])
  else mpfb

(* The core bones, parents first; expected mpfb parent checked
   (same table as human_rig gen.ml). *)
let wanted =
  [ ("root", ""); ("pelvis.L", "root"); ("spine05", "root");
    ("spine04", "spine05"); ("spine03", "spine04");
    ("spine02", "spine03"); ("spine01", "spine02");
    ("neck01", "spine01"); ("neck02", "neck01");
    ("neck03", "neck02"); ("head", "neck03");
    ("clavicle.L", "spine01"); ("shoulder01.L", "clavicle.L");
    ("upperarm01.L", "shoulder01.L");
    ("upperarm02.L", "upperarm01.L");
    ("lowerarm01.L", "upperarm02.L");
    ("lowerarm02.L", "lowerarm01.L"); ("wrist.L", "lowerarm02.L");
    ("upperleg01.L", "pelvis.L"); ("upperleg02.L", "upperleg01.L");
    ("lowerleg01.L", "upperleg02.L");
    ("lowerleg02.L", "lowerleg01.L"); ("foot.L", "lowerleg02.L") ]

let parse_position text start =
  let i = find_from text "\"default_position\"" start in
  let lb = find_from text "[" i in
  let rb = find_from text "]" lb in
  let body = String.sub text (lb + 1) (rb - lb - 1) in
  match List.map String.trim (String.split_on_char ',' body) with
  | [ x; y; z ] ->
      (try (float_of_string x, float_of_string y, float_of_string z)
       with Failure _ -> fail "rig data: bad position %S" body)
  | _ -> fail "rig data: position is not a triple: %S" body

let extract_bone text (mpfb, expected_parent) =
  let key = "\n    \"" ^ mpfb ^ "\": {" in
  let start = find_from text key 0 in
  let head = parse_position text start in
  let tail_at = find_from text "\"tail\"" start in
  let tail = parse_position text tail_at in
  let parent_at = find_from text "\"parent\": \"" start in
  let parent_start = parent_at + String.length "\"parent\": \"" in
  let parent_end = find_from text "\"" parent_start in
  let parent = String.sub text parent_start (parent_end - parent_start) in
  if parent <> expected_parent then
    fail "rig data: bone %s parent is %S, expected %S (upstream \
          rig shape changed; update the wanted table)"
      mpfb parent expected_parent;
  { name = project_name mpfb;
    parent = (if parent = "" then "" else project_name parent);
    head; tail }

(* Bones with feet on z=0, uniformly scaled so rig height
   (head tail) matches the measured body height. *)
let scaled_bones body_top =
  let text = read_file (data_dir () ^ "/rigs/standard/rig.default.json") in
  let bones = List.map (extract_bone text) wanted in
  let lowest =
    List.fold_left
      (fun acc b ->
         let (_, _, hz) = b.head and (_, _, tz) = b.tail in
         min acc (min hz tz))
      infinity bones
  in
  let shift (x, y, z) = (x, y, z -. lowest) in
  let rig_height =
    List.fold_left
      (fun acc b ->
         let (_, _, hz) = shift b.head and (_, _, tz) = shift b.tail in
         max acc (max hz tz))
      0.0 bones
  in
  let scale = body_top /. rig_height in
  let scaled (x, y, z) =
    let (x, y, z) = shift (x, y, z) in
    (x *. scale, y *. scale, z *. scale)
  in
  ( List.map
      (fun b -> { b with head = scaled b.head; tail = scaled b.tail })
      bones,
    rig_height, scale )

(* ---------- project emission ---------- *)

let eye_layers =
  [ "sclera"; "veins"; "iris"; "iris_inner"; "limbal"; "pupil";
    "cornea"; "lid" ]

(* part=/mat= colour lines: eye colours are the eye example's
   left set on both sides (one person); body/garment/hair
   colours are their sibling examples' variant-A lines. *)
let write_project bones body_top =
  let oc = open_out "human_full.humanoc" in
  let line fmt = Printf.fprintf oc (fmt ^^ "\n") in
  let fmt (x, y, z) = Printf.sprintf "%.6g,%.6g,%.6g" x y z in
  line "# Human full (line 8, human-domain integration): one";
  line "# complete character from the five landed human";
  line "# examples, existing project form only. gen.ml runs";
  line "# the sibling generators into this directory and";
  line "# translates variant A of each onto one body:";
  line "#   clothing: hb_cli solve-human body A (gender=0";
  line "#     age=0.5 muscle=0.15 weight=0.1 height=0.42,";
  line "#     delete-verts recessed) + mhclo fitted garment";
  line "#   eye: procedural parts both sides, left parameter";
  line "#     set on both eyes, fixation = camera distance";
  line "#   hair: groom strand bake A (length=55%%";
  line "#     density=3800) translated to the measured head";
  line "#   human_rig: 23 core bones from CC0 rig.default.json";
  line "#     uniformly scaled to body height, wave clip +";
  line "#     base pose; body/garment whole-pose bind, hair";
  line "#     and eye parts rigid on the head bone";
  line "# BLOCKED / approximation (gen.ml header has the";
  line "# full ledger): body parameters fixed to clothing";
  line "# variant A (no parameter env there; eye/hair env";
  line "# overrides pass through); scalp cap translated,";
  line "# not fitted to the mpfb scalp; eye placement";
  line "# from head-band bbox, not socket landmarks;";
  line "# eye texture bake / blink /";
  line "# gaze / fur() / cloth sim have no project surface;";
  line "# explicit skin weights have no bob import surface";
  line "# (automatic weights); garment follows the clip by";
  line "# automatic weights, not mhclo anchors under pose;";
  line "# fingers/toes/face bones not declared; no teeth/";
  line "# tongue/brow/lash/beard parts. Generated by gen.ml";
  line "# from $MPFB_DATA (CC0, read-only); do not edit by";
  line "# hand. Run (480p, 5 s video):";
  line "#   ocaml tools/humanoc.ml render \\";
  line "#     --project examples/human_full/human_full.humanoc \\";
  line "#     --out build/examples/human_full --fast \\";
  line "#     --size 854x480 --frames 150 --fps 30 \\";
  line "#     --render human_full.gif";
  line "schema=humanoc-project/1";
  line "character_id=8";
  line "topology=mpfb-base/1";
  line "params_hash=human-full-a-v1";
  line "height=%.6g" body_top;
  line "rig=custom";
  List.iter
    (fun b ->
       line "bone=%s:%s:%s:%s" b.name
         (if b.parent = "" then "-" else b.parent)
         (fmt b.head) (fmt b.tail))
    bones;
  line "clip=wave";
  line "clipdecl=wave:5";
  line "clippose=wave:upperarm01_l:0,-10,0:0,-75,0";
  line "clippose=wave:lowerarm01_l:0,-5,0:0,-45,0";
  line "clippose=wave:spine01:0,0,2:0,0,-2";
  line "clippose=wave:head:0,0,-6:0,0,6";
  line "pose=upperarm01_r:0,-10,0";
  line "camera=0.55,-3.1,1.15:0,0,0.85:40";
  line "light=sun:0.4,-0.6,-1:1,0.95,0.9:3";
  line "light=point:1.5,-2.5,2.2:1,0.9,0.8:60:0.05";
  line "part=ground:ground.glb:matte:0.55,0.57,0.6:root";
  line "part=body:body.glb:skin:0.79,0.56,0.42:-:body";
  line "part=garment:garment.glb:matte:0.62,0.12,0.2:-:wear";
  line "mat=garment;roughness=0.7";
  line "part=hair:hair.glb:matte:0.16,0.09,0.05:head:hair";
  line "mat=hair;roughness=0.55";
  let eye_part side layer preset colour mat =
    line "part=%s_%s:%s_%s.glb:%s:%s:head:eye"
      layer side layer side preset colour;
    (match mat with
     | Some m -> line "mat=%s_%s;%s" layer side m
     | None -> ())
  in
  List.iter
    (fun side ->
       eye_part side "sclera" "ceramic" "0.910,0.897,0.891"
         (Some "clearcoat=0.6;roughness=0.18;metallic=0");
       eye_part side "veins" "matte" "0.62,0.16,0.14"
         (Some "roughness=0.5");
       eye_part side "iris" "matte" "0.518,0.322,0.161"
         (Some "clearcoat=0.35;roughness=0.35");
       eye_part side "iris_inner" "matte" "0.773,0.518,0.243"
         (Some "clearcoat=0.35;roughness=0.35");
       eye_part side "limbal" "matte" "0.16,0.10,0.06"
         (Some "roughness=0.4");
       eye_part side "pupil" "matte" "0.01,0.01,0.01"
         (Some "roughness=0.25");
       eye_part side "cornea" "glass" "0.95,0.97,1.0"
         (Some "alpha=0.10;clearcoat=1;roughness=0.05;metallic=0");
       eye_part side "lid" "skin" "0.79,0.56,0.42"
         (Some "roughness=0.65"))
    [ "l"; "r" ];
  close_out oc

(* ---------- main ---------- *)

let () =
  eye_env_defaults ();
  run_sibling "clothing";
  run_sibling "eye";
  run_sibling "hair";
  (* Body + garment: variant A baked at x=-0.65 -> x=0. *)
  let body = move_part "body_a.glb" "body.glb" (0.65, 0.0, 0.0) in
  ignore (move_part "garment_a.glb" "garment.glb" (0.65, 0.0, 0.0));
  let (body_top, head_cy, eye_y, eye_z) = head_placement body in
  (* Hair: variant A bust at x=-0.30, scalp centre y=0 -> head
     centre; crown aligned 8 mm above the body crown so the
     cap shell clears the skull. *)
  let (hair_verts, _) = read_glb "hair_a.glb" in
  let ((_, _, _), (_, _, hair_top)) = bbox hair_verts in
  let hair_dz = body_top +. 0.008 -. hair_top in
  ignore (move_part "hair_a.glb" "hair.glb" (0.30, head_cy, hair_dz));
  (* Eyes: baked around the origin at x=+/-31.5 mm -> head. *)
  List.iter
    (fun side ->
       List.iter
         (fun layer ->
            let name = layer ^ "_" ^ side ^ ".glb" in
            let (verts, tris) = read_glb name in
            let moved =
              Array.map (translate (0.0, eye_y, eye_z)) verts
            in
            Glb.write name (Array.to_list moved) tris)
         eye_layers)
    [ "l"; "r" ];
  Printf.printf
    "eye parts: 16 translated to eye centre y=%.3f z=%.3f \
     (x=+/-0.0315 from eye gen)\n%!"
    eye_y eye_z;
  Glb.write_box "ground.glb" (0.0, 0.0, -0.01) (6.0, 6.0, 0.02) 0.0;
  (* Contrast variants and bust/backdrop parts the siblings
     also baked into this directory are not part of the one
     character; remove exactly those generated names. *)
  List.iter remove
    [ "body_a.glb"; "garment_a.glb"; "body_b.glb"; "garment_b.glb";
      "hair_a.glb"; "hair_b.glb"; "backdrop.glb";
      "head_a.glb"; "neck_a.glb"; "shoulders_a.glb";
      "eye_la.glb"; "eye_ra.glb"; "stand_a.glb";
      "head_b.glb"; "neck_b.glb"; "shoulders_b.glb";
      "eye_lb.glb"; "eye_rb.glb"; "stand_b.glb" ];
  let (bones, rig_height, scale) = scaled_bones body_top in
  write_project bones body_top;
  Printf.printf
    "human_full: body_top=%.3f head_cy=%.3f eye_y=%.3f eye_z=%.3f \
     hair_dz=%.3f rig_height=%.3f bone_scale=%.4f bones=%d\n%!"
    body_top head_cy eye_y eye_z hair_dz rig_height scale
    (List.length bones)
