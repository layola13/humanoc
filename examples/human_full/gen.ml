(* Human full: single skin + eyeball/teeth/hair slots only
   (AGENTS.md, line 7 morph-fit; beard/moustache = hair slot;
   lid/brow/lash/tongue/nose/lips = skin morph+texture, the
   deprecated face_parts feature parts are deleted, not
   assembled). HUMANOC_HUMAN_FULL_VARIANT=a|b (default a;
   A muscle=0.15 weight=0.1, B muscle=0.9 weight=0.9) switches
   body/garment/hair/teeth sources and every slot re-fits to
   the morphed skin: eye centre socket-raycast + landmark +
   vergence re-aim, scalp ellipsoid from measured cranium,
   teeth/beard IPD-scaled + skin-projected. HUMANOC_JAW_OPEN
   0..1 pitches lower teeth/gum about TMJ (28deg full,
   hb_plugins_face morph_fit); no mouth-opening skin morph
   yet, open teeth clip closed lips (reported, not hidden).
   FIT measurements (mm) print each run; implausible fails
   loud. Bind: body/garment whole-pose, slots rigid on head.
   BLOCKED: strand roots not re-solved on skin, fur/dynamics,
   eye bones/gaze/blink/texture no project surface (lid =
   skin weights, hb_plugins_eye morph_fit), explicit skin
   weights (automatic), cloth sim, teeth behind closed
   mouth, normals not re-derived. CC0 data read-only.
   Run: ocaml tools/humanoc.ml render --project
     examples/human_full/human_full.humanoc --out
     build/examples/human_full --fast --size 854x480
     --frames 150 --fps 30 --render human_full.gif *)
#load "unix.cma";;
#use "../../tools/glb.ml";;
#use "../../tools/hb_geometry.ml";;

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

let variant =
  match Sys.getenv_opt "HUMANOC_HUMAN_FULL_VARIANT" with
  | None | Some "" | Some "a" | Some "A" -> "a"
  | Some "b" | Some "B" -> "b"
  | Some other ->
      fail "HUMANOC_HUMAN_FULL_VARIANT=%S (want a or b)" other

let () =
  if variant = "b" && Sys.getenv_opt "HUMANOC_HAIR_B" = None then
    Unix.putenv "HUMANOC_HAIR_B" "length=55,density=3800"

let jaw_open =
  match Sys.getenv_opt "HUMANOC_JAW_OPEN" with
  | None | Some "" -> 0.0
  | Some text ->
      let v =
        try float_of_string text
        with _ -> fail "HUMANOC_JAW_OPEN=%S is not a number" text
      in
      if not (v >= 0.0 && v <= 1.0) then
        fail "HUMANOC_JAW_OPEN=%S outside 0..1" text;
      v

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

(* Read [src], map every (position, normal) through [f],
   write [dst] (src <> dst always here). *)
let transform_part src dst f =
  let (verts, tris) = read_glb src in
  let moved = Array.map f verts in
  Glb.write dst (Array.to_list moved) tris;
  Printf.printf "%s -> %s: %d verts, %d tris\n%!"
    src dst (Array.length verts) (List.length tris);
  moved

let move_part src dst delta =
  let moved = transform_part src dst (translate delta) in
  Printf.printf "  delta (%.3f, %.3f, %.3f)\n%!"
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

(* Cranium ellipsoid for the scalp fit: bbox of body verts
   in the top 90 mm (above the ears, so width is skull, not
   ears/cheeks; front is forehead, back is occiput).
   Returns (top, centre_y, radius_x, radius_y) before the
   caller's clearance is added. *)
let cranium body =
  let ((_, _, _), (_, _, top)) = bbox body in
  if not (top > 1.0 && top < 2.2) then
    fail "body height %.3f m outside plausible range" top;
  let band =
    Array.to_list body
    |> List.filter (fun ((_, _, z), _) -> z >= top -. 0.09)
  in
  if List.length band < 50 then fail "too few body verts in cranium band";
  let ((x0, y0, _), (x1, y1, _)) = bbox (Array.of_list band) in
  let rx = (x1 -. x0) /. 2.0 and ry = (y1 -. y0) /. 2.0 in
  if not (rx > 0.04 && rx < 0.10 && ry > 0.06 && ry < 0.12) then
    fail "cranium radii (%.3f, %.3f) m outside plausible range" rx ry;
  (top, (y0 +. y1) /. 2.0, rx, ry)

(* ---------- eye socket measurement (body GLB raycast) ---------- *)

(* Globe geometry mirrored from examples/eye/gen.ml:
   GLOBE_DIAMETER_MM 26.18, cornea bulge 0.55 mm at the
   default cornea_size 0.165 (human_full's eye defaults
   keep 0.165 on both sides; a HUMANOC_EYE_L/R cornea_size
   override shifts the true bulge by <0.1 mm, inside the
   rim-protrusion tolerance below). *)
let globe_r = 0.02618 /. 2.0
let cornea_bulge = 0.00055
let baked_ipd = 0.063 (* eye gen.ml ipd_m: parts baked at x=+/-31.5 mm *)

type socket = {
  centroid_x : float; (* signed *)
  centroid_z : float;
  opening_w : float;
  opening_h : float;
  rim_y : float; (* median front depth of skin around the opening *)
  brow_y : float; (* front depth 12 mm above the centroid *)
  cheek_y : float; (* front depth 12 mm below the centroid *)
  cells : int;
}

(* Raycast the body front surface (+Y rays) on a 2 mm grid in
   a window around the rig landmark prior [prior] (signed x).
   A cell is socket opening when its first hit lands more
   than 8 mm behind the landmark centre depth (i.e. the ray
   passes through the palpebral opening into the head) or
   misses; skin cells in the window all hit well in front of
   that threshold. Rim depth is the median front y of skin
   cells within the opening bbox dilated by 4 mm. *)
let measure_socket body body_tris (px, py, pz) =
  let sgn = if px >= 0.0 then 1.0 else -1.0 in
  let ax0 = abs_float px -. 0.019 in
  let z0 = pz -. 0.022 in
  let face_tris =
    List.filter
      (fun (a, b, c) ->
         let idx = [ a; b; c ] in
         let xs =
           List.map (fun i -> sgn *. (let (x, _, _) = fst body.(i) in x)) idx
         in
         let zs = List.map (fun i -> let (_, _, z) = fst body.(i) in z) idx in
         List.fold_left max neg_infinity xs > ax0 -. 0.002
         && List.fold_left min infinity xs < ax0 +. 0.046
         && List.fold_left max neg_infinity zs > z0 -. 0.002
         && List.fold_left min infinity zs < z0 +. 0.048)
      body_tris
  in
  if face_tris = [] then fail "socket raycast: no face triangles in window";
  let ray x z =
    let best = ref infinity in
    List.iter
      (fun (a, b, c) ->
         let (ax, ay, az) = fst body.(a) in
         let (bx, by, bz) = fst body.(b) in
         let (cx, cy, cz) = fst body.(c) in
         if x >= min ax (min bx cx) && x <= max ax (max bx cx)
            && z >= min az (min bz cz) && z <= max az (max bz cz)
         then begin
           let d = (bz -. cz) *. (ax -. cx) +. (cx -. bx) *. (az -. cz) in
           if abs_float d > 1e-12 then begin
             let w0 = ((bz -. cz) *. (x -. cx) +. (cx -. bx) *. (z -. cz)) /. d in
             let w1 = ((cz -. az) *. (x -. cx) +. (ax -. cx) *. (z -. cz)) /. d in
             let w2 = 1.0 -. w0 -. w1 in
             if w0 >= -1e-9 && w1 >= -1e-9 && w2 >= -1e-9 then
               best := min !best (w0 *. ay +. w1 *. by +. w2 *. cy)
           end
         end)
      face_tris;
    !best
  in
  let cells = ref [] in
  for zi = 0 to 22 do
    for xi = 0 to 21 do
      let x = sgn *. (ax0 +. float_of_int xi *. 0.002) in
      let z = z0 +. float_of_int zi *. 0.002 in
      cells := (x, z, ray x z) :: !cells
    done
  done;
  let opening = List.filter (fun (_, _, y) -> y > py +. 0.008) !cells in
  let skin = List.filter (fun (_, _, y) -> y <= py +. 0.008) !cells in
  if List.length opening < 10 then
    fail "socket opening not found near landmark (%.3f, %.3f, %.3f): \
          only %d opening cells (body morph/topology drift?)"
      px py pz (List.length opening);
  let avg f l =
    List.fold_left (fun acc p -> acc +. f p) 0.0 l
    /. float_of_int (List.length l)
  in
  let lo f l = List.fold_left (fun acc p -> min acc (f p)) infinity l in
  let hi f l = List.fold_left (fun acc p -> max acc (f p)) neg_infinity l in
  let cx = avg (fun (x, _, _) -> x) opening in
  let cz = avg (fun (_, z, _) -> z) opening in
  let ow = hi (fun (x, _, _) -> x) opening -. lo (fun (x, _, _) -> x) opening in
  let oh = hi (fun (_, z, _) -> z) opening -. lo (fun (_, z, _) -> z) opening in
  if not (ow > 0.010 && ow < 0.034 && oh > 0.001 && oh < 0.018) then
    fail "socket opening %.1f x %.1f mm outside plausible range"
      (ow *. 1000.0) (oh *. 1000.0);
  if abs_float (cx -. px) > 0.008 || abs_float (cz -. pz) > 0.008 then
    fail "socket centroid (%.3f, %.3f) too far from rig landmark \
          (%.3f, %.3f); refusing to fit"
      cx cz px pz;
  let ox0 = lo (fun (x, _, _) -> sgn *. x) opening -. 0.004 in
  let ox1 = hi (fun (x, _, _) -> sgn *. x) opening +. 0.004 in
  let oz0 = lo (fun (_, z, _) -> z) opening -. 0.004 in
  let oz1 = hi (fun (_, z, _) -> z) opening +. 0.004 in
  let rim =
    List.filter
      (fun (x, z, _) ->
         sgn *. x >= ox0 && sgn *. x <= ox1 && z >= oz0 && z <= oz1)
      skin
    |> List.map (fun (_, _, y) -> y)
    |> List.sort compare
  in
  if rim = [] then fail "socket rim: no skin cells around opening";
  { centroid_x = cx; centroid_z = cz; opening_w = ow; opening_h = oh;
    rim_y = List.nth rim (List.length rim / 2);
    brow_y = ray cx (cz +. 0.012); cheek_y = ray cx (cz -. 0.012);
    cells = List.length opening }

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
    rig_height, scale, scaled, text )

(* Eye joint landmarks from the same CC0 rig file: eye.L/R
   head = joint-l/r-eye cube centre (the helper eyeball
   centre in basemesh_vertex_groups.json helper-l/r-eye),
   tail = joint-*-eye-target cube. Not declared as project
   bones; consumed here only as the socket-fit prior and
   gaze-axis measurement, through the same rig->body
   transform as the declared bones. *)
let eye_landmarks text scaled =
  List.map
    (fun (mpfb, parent) ->
       let b = extract_bone text (mpfb, parent) in
       (mpfb, scaled b.head, scaled b.tail))
    [ ("eye.L", "special05.L"); ("eye.R", "special05.R") ]

(* ---------- project emission ---------- *)

let eye_layers =
  [ "sclera"; "veins"; "iris"; "iris_inner"; "limbal"; "pupil";
    "cornea" ]

let face_parts =
  [ ("teeth_upper", 0.014, "ceramic", "0.93,0.90,0.82",
     "clearcoat=0.4;roughness=0.25", "teeth");
    ("gum_upper", 0.014, "matte", "0.78,0.42,0.42",
     "clearcoat=0.5;roughness=0.35", "teeth");
    ("teeth_lower", 0.014, "ceramic", "0.93,0.90,0.82",
     "clearcoat=0.4;roughness=0.25", "teeth");
    ("gum_lower", 0.014, "matte", "0.78,0.42,0.42",
     "clearcoat=0.5;roughness=0.35", "teeth");
    ("beard", 0.0, "matte", "0.12,0.07,0.04", "roughness=0.65", "beard");
    ("beard_grey", 0.0, "matte", "0.55,0.54,0.52", "roughness=0.65", "beard");
    ("moustache", 0.0, "matte", "0.12,0.07,0.04", "roughness=0.65", "beard");
    ("moustache_grey", 0.0, "matte", "0.55,0.54,0.52",
     "roughness=0.65", "beard") ]

(* part=/mat= colour lines: eye colours are the eye example's
   left set on both sides (one person); body/garment/hair
   colours are their sibling examples' variant-A lines. *)
let write_project bones body_top =
  let oc = open_out "human_full.humanoc" in
  let line fmt = Printf.fprintf oc (fmt ^^ "\n") in
  let fmt (x, y, z) = Printf.sprintf "%.6g,%.6g,%.6g" x y z in
  line "# Human full: single skin + eyeball/teeth/hair only";
  line "# (lid/brow/lash/tongue = skin morph+texture).";
  line "# Variant %s jaw_open=%.2f; slots re-fit to morphed" variant jaw_open;
  line "# skin: eye socket-raycast+vergence, scalp ellipsoid";
  line "# from cranium, teeth IPD-scaled+skin-projected+TMJ";
  line "# pitch, beard hair slot; 23-bone rig, wave clip.";
  line "# BLOCKED: roots not re-solved on skin, eye bones/";
  line "# gaze/blink/texture, explicit skin weights, teeth";
  line "# behind closed mouth, cloth/fur. Gen by gen.ml";
  line "# (CC0 read-only); do not edit by hand.";
  line "schema=humanoc-project/1";
  line "character_id=8";
  line "topology=mpfb-base/1";
  line "params_hash=human-full-%s-v2" variant;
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
  line "camera=0.5,-2.7,1.1:0,0,0.82:40";
  line "light=sun:0.4,-0.6,-1:1,0.95,0.9:3";
  line "light=point:1.5,-2.5,2.2:1,0.9,0.8:60:0.05";
  line "light=point:-1.8,1.6,2.1:0.65,0.78,1:45:0.05";
  line "part=ground:ground.glb:matte:0.55,0.57,0.6:root";
  line "mat=ground;roughness=0.9";
  line "part=plinth:plinth.glb:matte:0.32,0.36,0.42:root";
  line "mat=plinth;clearcoat=0.2;roughness=0.6";
  line "part=body:body.glb:skin:0.79,0.56,0.42:-:body";
  line "mat=body;clearcoat=0.25;roughness=0.5";
  line "part=garment:garment.glb:matte:0.62,0.12,0.2:-:wear";
  line "mat=garment;clearcoat=0.15;roughness=0.55";
  line "part=hair:hair.glb:matte:0.16,0.09,0.05:head:hair";
  line "mat=hair;clearcoat=0.4;roughness=0.45";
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
         (Some "alpha=0.10;clearcoat=1;roughness=0.05;metallic=0"))
    [ "l"; "r" ];
  List.iter
    (fun (stem, _, preset, colour, mat, kind) ->
       line "part=%s:%s.glb:%s:%s:head:%s" stem stem preset colour kind;
       line "mat=%s;%s" stem mat)
    face_parts;
  close_out oc

(* ---------- main ---------- *)

let () =
  eye_env_defaults ();
  run_sibling "clothing";
  run_sibling "eye";
  run_sibling "hair";
  run_sibling "face_parts";
  (* Body/garment/hair/face B bakes sit at +x, A at -x. *)
  let sgn = if variant = "a" then 1.0 else -1.0 in
  Printf.printf "human_full variant=%s jaw_open=%.2f\n%!" variant jaw_open;
  let body =
    move_part ("body_" ^ variant ^ ".glb") "body.glb" (sgn *. 0.65, 0.0, 0.0)
  in
  ignore
    (move_part ("garment_" ^ variant ^ ".glb") "garment.glb"
       (sgn *. 0.65, 0.0, 0.0));
  let (_, body_tris) = read_glb "body.glb" in
  let (body_top, cranium_cy, cranium_rx, cranium_ry) = cranium body in
  let (bones, rig_height, scale, rig_to_body, rig_text) =
    scaled_bones body_top
  in
  (* --- eye fitting: rig landmark prior + socket raycast --- *)
  let landmarks = eye_landmarks rig_text rig_to_body in
  let sockets =
    List.map
      (fun (name, (lx, ly, lz), (tx, ty, tz)) ->
         let s = measure_socket body body_tris (lx, ly, lz) in
         let axis_yaw =
           atan2 (abs_float tx -. abs_float lx) (ly -. ty)
           *. 180.0 /. (4.0 *. atan 1.0)
         in
         let axis_pitch =
           atan2 (lz -. tz) (ly -. ty) *. 180.0 /. (4.0 *. atan 1.0)
         in
         Printf.printf
           "eye fit %s: landmark (%.4f, %.4f, %.4f) rig-axis \
            yaw_out=%.2fdeg pitch_down=%.2fdeg (measured, not \
            followed); socket opening %d cells %.1fx%.1fmm \
            centroid (%.4f, %.4f) rim_y=%.4f brow_y=%.4f \
            cheek_y=%.4f\n%!"
           name lx ly lz axis_yaw axis_pitch s.cells
           (s.opening_w *. 1000.0) (s.opening_h *. 1000.0)
           s.centroid_x s.centroid_z s.rim_y s.brow_y s.cheek_y;
         (name, (lx, ly, lz), s))
      landmarks
  in
  (* Symmetrised fitted centre: x/z from the opening
     centroids, y from rim depth (cornea front 2 mm proud
     of the rim median, asserted recessed behind brow). *)
  let mean f =
    List.fold_left (fun acc s -> acc +. f s) 0.0 sockets
    /. float_of_int (List.length sockets)
  in
  let fit_x = mean (fun (_, _, s) -> abs_float s.centroid_x) in
  let fit_z = mean (fun (_, _, s) -> s.centroid_z) in
  let rim_y = mean (fun (_, _, s) -> s.rim_y) in
  let brow_y = mean (fun (_, _, s) -> s.brow_y) in
  let cornea_front = rim_y -. 0.002 in
  if not (brow_y < cornea_front) then
    fail "fitted cornea front %.4f not recessed behind brow %.4f"
      cornea_front brow_y;
  let fit_y = cornea_front +. globe_r +. cornea_bulge in
  let landmark_x = mean (fun (_, (lx, _, _), _) -> abs_float lx) in
  let landmark_y = mean (fun (_, (_, ly, _), _) -> ly) in
  let landmark_z = mean (fun (_, (_, _, lz), _) -> lz) in
  if abs_float (fit_y -. landmark_y) > 0.008 then
    fail "fitted eye y %.4f too far from rig landmark y %.4f"
      fit_y landmark_y;
  (* Vergence re-aim: parts were baked yawed inward for the
     63 mm IPD at the fixation distance; rotate each eye
     about its fitted centre by the yaw difference for the
     fitted IPD (fixation env already defaulted above and
     consumed by eye gen.ml; parse the same value here). *)
  let fixation =
    match Sys.getenv_opt "HUMANOC_EYE_FIXATION_M" with
    | Some text ->
        (try float_of_string text
         with _ -> fail "HUMANOC_EYE_FIXATION_M=%S is not a number" text)
    | None -> 3.1
  in
  let pi = 4.0 *. atan 1.0 in
  let yaw_baked = atan ((baked_ipd /. 2.0) /. fixation) in
  let yaw_fitted = atan (fit_x /. fixation) in
  Printf.printf
    "eye fit: centre (+/-%.4f, %.4f, %.4f) IPD=%.1fmm \
     (baked %.1f, landmark %.1f) delta_vs_landmark \
     (%.1f, %.1f, %.1f)mm cornea_front=%.4f rim=%.4f \
     brow=%.4f fixation=%.2fm yaw baked=%.3fdeg \
     fitted=%.3fdeg correction=%.3fdeg\n%!"
    fit_x fit_y fit_z (fit_x *. 2000.0) (baked_ipd *. 1000.0)
    (landmark_x *. 2000.0)
    ((fit_x -. landmark_x) *. 1000.0)
    ((fit_y -. landmark_y) *. 1000.0)
    ((fit_z -. landmark_z) *. 1000.0)
    cornea_front rim_y brow_y fixation
    (yaw_baked *. 180.0 /. pi) (yaw_fitted *. 180.0 /. pi)
    ((yaw_fitted -. yaw_baked) *. 180.0 /. pi);
  List.iter
    (fun side ->
       let sgn = if side = "l" then 1.0 else -1.0 in
       let centre = (sgn *. fit_x, fit_y, fit_z) in
       (* Baked centre (sgn*31.5mm, 0, 0) -> fitted centre,
          then yaw about the fitted centre: left eye baked
          yaw is -yaw_baked about +Z (gaze toward midline
          at -Y), fitted is -yaw_fitted; right mirrored. *)
       let d_yaw = sgn *. (yaw_baked -. yaw_fitted) in
       let (cos_d, sin_d) = (cos d_yaw, sin d_yaw) in
       let place ((x, y, z), (nx, ny, nz)) =
         let (cx, cy, cz) = centre in
         let dx = x -. (sgn *. baked_ipd /. 2.0) in
         ( (cx +. dx *. cos_d -. y *. sin_d,
            cy +. dx *. sin_d +. y *. cos_d,
            cz +. z),
           (nx *. cos_d -. ny *. sin_d,
            nx *. sin_d +. ny *. cos_d, nz) )
       in
       List.iter
         (fun layer ->
            let name = layer ^ "_" ^ side ^ ".glb" in
            let (verts, tris) = read_glb name in
            Glb.write name
              (Array.to_list (Array.map place verts)) tris)
         eye_layers)
    [ "l"; "r" ];
  Printf.printf "eye parts: %d placed at fitted centres\n%!"
    (2 * List.length eye_layers);
  (* --- scalp fitting: mannequin ellipsoid -> cranium --- *)
  (* hair_a scalp ellipsoid: centre (-0.30, 0, 1.45), radii
     (85, 95, 115) mm (groom_bake scalp_radii_mm, scene
     order). Fitted radii are the measured cranium radii
     + 6 mm clearance; centre y is the cranium centre,
     centre z anchors at the fitted eye height, fitted
     radius_z reaches 6 mm above the crown. Normals take
     the inverse-scale transform, renormalised. *)
  let clearance = 0.006 in
  let hair_sx = (cranium_rx +. clearance) /. 0.085 in
  let hair_sy = (cranium_ry +. clearance) /. 0.095 in
  let hair_sz = (body_top -. fit_z +. clearance) /. 0.115 in
  List.iter
    (fun (axis, s) ->
       if not (s > 0.6 && s < 1.4) then
         fail "scalp fit scale %s=%.3f outside plausible range" axis s)
    [ ("x", hair_sx); ("y", hair_sy); ("z", hair_sz) ];
  Printf.printf
    "scalp fit: cranium centre_y=%.4f radii (%.4f, %.4f) \
     crown=%.4f eye_z=%.4f -> hair centre (0, %.4f, %.4f) \
     scales (%.3f, %.3f, %.3f) fitted radii (%.4f, %.4f, %.4f)\n%!"
    cranium_cy cranium_rx cranium_ry body_top fit_z
    cranium_cy fit_z hair_sx hair_sy hair_sz
    (0.085 *. hair_sx) (0.095 *. hair_sy) (0.115 *. hair_sz);
  let hair_verts =
    transform_part ("hair_" ^ variant ^ ".glb") "hair.glb"
       (fun ((x, y, z), (nx, ny, nz)) ->
          let (ux, uy, uz) =
            (nx /. hair_sx, ny /. hair_sy, nz /. hair_sz)
          in
          let len = sqrt (ux *. ux +. uy *. uy +. uz *. uz) in
          if len = 0.0 then fail "hair vertex with zero normal";
          ( ((x +. sgn *. 0.30) *. hair_sx,
             cranium_cy +. y *. hair_sy,
             fit_z +. (z -. 1.45) *. hair_sz),
            (ux /. len, uy /. len, uz /. len) )) in
  (* --- face fitting: IPD scale + skin projection ---
     Mannequin A eye dx=31.5mm, eye_z=18mm (face_parts
     gen.ml landmarks). x/z scale about the fitted eye
     centre; y = measured body front depth at (x,z) plus
     the vertex's depth offset from the mannequin panel
     (panel_y mirrored), so strand roots sit on skin
     despite the body's pitched profile. *)
  let face_s = fit_x /. 0.0315 in
  if not (face_s > 0.8 && face_s < 1.2) then
    fail "face scale %.3f outside plausible range" face_s;
  let gx0 = -0.08 and gstep = 0.008 and gnx = 21 in
  let gz0 = fit_z -. 0.14 and gnz = 24 in
  let head_tris =
    List.filter
      (fun (a, b, c) ->
         List.exists
           (fun i ->
              let (x, y, z) = fst body.(i) in
              z > gz0 -. 0.01 && z < gz0 +. 0.20
              && abs_float x < 0.10 && y < 0.0)
           [ a; b; c ])
      body_tris
  in
  let front_ray x z =
    let best = ref infinity in
    List.iter
      (fun (a, b, c) ->
         let (ax, ay, az) = fst body.(a) in
         let (bx, by, bz) = fst body.(b) in
         let (cx, cy, cz) = fst body.(c) in
         if x >= min ax (min bx cx) && x <= max ax (max bx cx)
            && z >= min az (min bz cz) && z <= max az (max bz cz)
         then begin
           let d = (bz -. cz) *. (ax -. cx) +. (cx -. bx) *. (az -. cz) in
           if abs_float d > 1e-12 then begin
             let w0 = ((bz -. cz) *. (x -. cx) +. (cx -. bx) *. (z -. cz)) /. d in
             let w1 = ((cz -. az) *. (x -. cx) +. (ax -. cx) *. (z -. cz)) /. d in
             let w2 = 1.0 -. w0 -. w1 in
             if w0 >= -1e-9 && w1 >= -1e-9 && w2 >= -1e-9 then
               best := min !best (w0 *. ay +. w1 *. by +. w2 *. cy)
           end
         end)
      head_tris;
    !best
  in
  let grid =
    Array.init gnz (fun zi ->
        Array.init gnx (fun xi ->
            front_ray (gx0 +. gstep *. float_of_int xi)
              (gz0 +. gstep *. float_of_int zi)))
  in
  let finite = ref 0 in
  Array.iter (Array.iter (fun v -> if v < infinity then incr finite)) grid;
  if !finite < gnx * gnz / 2 then
    fail "face front-depth grid only %d/%d finite" !finite (gnx * gnz);
  (* Fill silhouette misses from finite neighbours. *)
  for _ = 1 to 40 do
    for zi = 0 to gnz - 1 do
      for xi = 0 to gnx - 1 do
        if grid.(zi).(xi) = infinity then begin
          let sum = ref 0.0 and cnt = ref 0 in
          List.iter
            (fun (dxi, dzi) ->
               let (xj, zj) = (xi + dxi, zi + dzi) in
               if xj >= 0 && xj < gnx && zj >= 0 && zj < gnz
                  && grid.(zj).(xj) < infinity
               then begin
                 sum := !sum +. grid.(zj).(xj); incr cnt
               end)
            [ (1, 0); (-1, 0); (0, 1); (0, -1) ];
          if !cnt > 0 then grid.(zi).(xi) <- !sum /. float_of_int !cnt
        end
      done
    done
  done;
  let front_at x z =
    let fx = max 0.0 (min (float_of_int (gnx - 1)) ((x -. gx0) /. gstep)) in
    let fz = max 0.0 (min (float_of_int (gnz - 1)) ((z -. gz0) /. gstep)) in
    let xi = min (gnx - 2) (int_of_float fx) in
    let zi = min (gnz - 2) (int_of_float fz) in
    let (tx, tz) = (fx -. float_of_int xi, fz -. float_of_int zi) in
    let lerp a b t = a +. (b -. a) *. t in
    lerp
      (lerp grid.(zi).(xi) grid.(zi).(xi + 1) tx)
      (lerp grid.(zi + 1).(xi) grid.(zi + 1).(xi + 1) tx) tz
  in
  let panel_y dx z =
    let q = 1.0 -. (dx /. 0.075) ** 2.0 -. (z /. 0.105) ** 2.0 in
    0.015 -. 0.065 *. sqrt (max 0.02 q)
  in
  Printf.printf
    "face fit: scale=%.3f front grid %d/%d finite head_tris=%d \
     front brow=%.4f mouth=%.4f chin=%.4f\n%!"
    face_s !finite (gnx * gnz) (List.length head_tris)
    (front_at fit_x (fit_z +. 0.024))
    (front_at 0.0 (fit_z -. 0.064))
    (front_at 0.0 (fit_z -. 0.081));
  let placed = ref [] in
  List.iter
    (fun (stem, inward, _, _, _, _) ->
       let moved =
         transform_part (stem ^ "_" ^ variant ^ ".glb") (stem ^ ".glb")
            (fun ((x, y, z), n) ->
               let dx = (x +. sgn *. 0.095) *. face_s in
               let zz = fit_z +. (z -. 0.018) *. face_s in
               let yy =
                 front_at dx zz
                 +. (y -. panel_y (x +. sgn *. 0.095) z) *. face_s
                 +. inward -. 0.002
               in
               ((dx, yy, zz), n))
       in
       placed := (stem, moved) :: !placed)
    face_parts;
  Printf.printf "slot parts: %d placed (skin-projected)\n%!"
    (List.length face_parts);
  let tmj = (0.0, cranium_cy, fit_z -. 0.010) in
  let pitch = jaw_open *. 28.0 *. pi /. 180.0 in
  let front_drop stem =
    match List.assoc_opt stem !placed with
    | None -> fail "placed part %s missing" stem
    | Some verts ->
        Array.fold_left
          (fun acc ((x, y, z), _) ->
             if abs_float x < 0.012 && y < acc then y else acc)
          infinity verts
        |> fun front_y ->
        let (_, ty, tz) = tmj in
        (* incisor z before/after pitch at the front point *)
        let rel_y = front_y -. ty in
        (front_y, rel_y *. sin pitch, tz)
  in
  if jaw_open > 0.0 then begin
    let (cos_p, sin_p) = (cos pitch, sin pitch) in
    List.iter
      (fun stem ->
         let (verts, tris) = read_glb (stem ^ ".glb") in
         let (_, ty, tz) = tmj in
         let moved =
           Array.map
             (fun ((x, y, z), (nx, ny, nz)) ->
                let (ry, rz) = (y -. ty, z -. tz) in
                ( (x, ty +. ry *. cos_p -. rz *. sin_p,
                   tz +. ry *. sin_p +. rz *. cos_p),
                  (nx, ny *. cos_p -. nz *. sin_p,
                   ny *. sin_p +. nz *. cos_p) ))
             verts
         in
         Glb.write (stem ^ ".glb") (Array.to_list moved) tris)
      [ "teeth_lower"; "gum_lower" ]
  end;
  (* --- fit measurements (mm), printed every run --- *)
  let eye_err_mm =
    let dx = (fit_x -. landmark_x) *. 1000.0 in
    let dy = (fit_y -. landmark_y) *. 1000.0 in
    let dz = (fit_z -. landmark_z) *. 1000.0 in
    sqrt (dx *. dx +. dy *. dy +. dz *. dz)
  in
  let scalp_rz = body_top -. fit_z in
  let gaps =
    Array.to_list hair_verts
    |> List.map (fun ((x, y, z), _) ->
           let (dx, dy, dz) =
             (x, y -. cranium_cy, z -. fit_z)
           in
           let q =
             sqrt
               ((dx /. cranium_rx) ** 2.0 +. (dy /. cranium_ry) ** 2.0
                +. (dz /. scalp_rz) ** 2.0)
           in
           if q <= 0.0 then (999.0, z)
           else
             let gx = dx /. (cranium_rx *. cranium_rx *. q) in
             let gy = dy /. (cranium_ry *. cranium_ry *. q) in
             let gz = dz /. (scalp_rz *. scalp_rz *. q) in
             let grad = sqrt (gx *. gx +. gy *. gy +. gz *. gz) in
             ((q -. 1.0) /. grad *. 1000.0, z))
    |> List.filter (fun (g, z) -> g < 25.0 && z >= fit_z)
    |> List.map fst
    |> List.sort compare
  in
  if gaps = [] then fail "scalp gap: no hair verts in root band";
  let pct q =
    List.nth gaps
      (min (List.length gaps - 1)
         (int_of_float (q *. float_of_int (List.length gaps))))
  in
  let arch_w stem =
    match List.assoc_opt stem !placed with
    | None -> fail "placed part %s missing" stem
    | Some verts ->
        let ((x0, _, _), (x1, _, _)) = bbox verts in
        (x1 -. x0) *. 1000.0
  in
  let (lower_front_y, incisor_drop, _) = front_drop "teeth_lower" in
  let mouth_front = front_at 0.0 (fit_z -. 0.064) in
  Printf.printf
    "FIT variant=%s eye_err_vs_landmark=%.2fmm cornea_proud=%.1fmm \
     brow_recess=%.1fmm ipd=%.1fmm vergence_yaw=%.3fdeg\n%!"
    variant eye_err_mm
    ((rim_y -. cornea_front) *. 1000.0)
    ((cornea_front -. brow_y) *. 1000.0)
    (fit_x *. 2000.0) (yaw_fitted *. 180.0 /. pi);
  Printf.printf
    "FIT variant=%s scalp_root_gap_mm min=%.2f p10=%.2f median=%.2f \
     p90=%.2f (root band n=%d, clearance target 6.0)\n%!"
    variant (pct 0.0) (pct 0.10) (pct 0.50) (pct 0.90)
    (List.length gaps);
  Printf.printf
    "FIT variant=%s teeth arch_w upper=%.1fmm lower=%.1fmm \
     lower_front_behind_lip=%.1fmm jaw_open=%.2f pitch=%.1fdeg \
     incisor_drop=%.1fmm\n%!"
    variant (arch_w "teeth_upper") (arch_w "teeth_lower")
    ((lower_front_y -. mouth_front) *. 1000.0) jaw_open
    (jaw_open *. 28.0) (-. incisor_drop *. 1000.0);
  Hb_geometry.box_scene "ground.glb" (0.0, 0.0, -0.01) (6.0, 6.0, 0.02) 0.0;
  (* Studio detail: plinth disc inlay under the character. *)
  Hb_geometry.disc_scene "plinth.glb" (0.0, 0.0, 0.0015) 0.58 0.003 48;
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
  (* face_parts sources (A transplanted above, B contrast)
     and its mannequin context parts are not taken. *)
  List.iter remove
    (List.concat_map
       (fun (stem, _, _, _, _, _) -> [ stem ^ "_a.glb"; stem ^ "_b.glb" ])
       face_parts);
  List.iter remove
    (List.concat_map
       (fun stem -> [ stem ^ "_a.glb"; stem ^ "_b.glb" ])
       [ "face"; "nose"; "cavity"; "lip_upper"; "lip_lower";
         "sclera_l"; "sclera_r"; "iris_l"; "iris_r";
         "pupil_l"; "pupil_r";
         (* deprecated independent features: skin, not parts *)
         "tongue"; "brow_l"; "brow_r"; "lash_upper_l";
         "lash_upper_r"; "lash_lower_l"; "lash_lower_r" ]);
  List.iter remove [ "lid_l.glb"; "lid_r.glb" ];
  write_project bones body_top;
  Printf.printf
    "human_full: body_top=%.3f eye_centre=(+/-%.4f, %.4f, %.4f) \
     rig_height=%.3f bone_scale=%.4f bones=%d\n%!"
    body_top fit_x fit_y fit_z rig_height scale
    (List.length bones)
