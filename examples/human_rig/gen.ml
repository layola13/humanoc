(* Human rig example (line 5, skeleton wiring): mpfb2 CC0 rig
   data -> declared custom skeleton in human_rig.humanoc + GLB
   segment parts bound to its bones, animated by an own clip.

   Data (CC0 only, read-only, never vendored):
     $MPFB_DATA/rigs/standard/rig.default.json  (163 bones)
   Default $MPFB_DATA = ~/workspace/refs/mpfb2/src/mpfb/data.
   Only the core body bones are extracted (23 declared: root,
   pelvis/spine/neck/head chain, left clavicle/arm/leg chains;
   fingers/toes/face bones are not declared in this example).
   Bob mirrors every x_l bone to x_r, so the declared skeleton
   has 23 + 13 = 36 effective bones. Bone names map mpfb
   "upperarm01.L" -> "upperarm01_l" (project identifiers).
   Coordinates are already metres, Z up, front toward -Y, left
   at +X (bob's frame); only a Z shift puts the feet on z=0.
   Parent links are validated against the table below: if the
   upstream rig changes shape, gen fails loudly instead of
   emitting a skeleton that does not match the data.

   Parts are simplified ellipsoid segments along the bones
   (torso whole-pose bind, limbs/head/eyes bound to single
   bones, ground bound to root), GLB via tools/glb.ml (default
   format, not OBJ). Explicit per-vertex skin weights from
   weights.default.json have no bob import surface (bind()
   computes automatic weights or takes a bone list), so they
   are not used; that surface stays blocked, not faked.

   Animation: clipdecl=wave:5 (5 s = 150 frames at 30 fps; an
   own clip's seconds set bob's render frame count) with
   clippose swings raising the left arm, plus a static base
   pose lowering the right arm. Run (cwd = this directory;
   tools/humanoc.ml does that on every build/render):
     ocaml gen.ml
   Generated .glb parts are gitignored (examples/*/*.glb);
   human_rig.humanoc is rewritten identically every run. *)
#use "../../tools/glb.ml";;

let fail fmt =
  Printf.ksprintf
    (fun msg -> prerr_endline ("human_rig gen: " ^ msg); exit 1) fmt

let dir = Filename.dirname Sys.argv.(0)
let pi = 4.0 *. atan 1.0

(* ---------- mpfb rig extraction ---------- *)

let rig_path =
  let data =
    match Sys.getenv_opt "MPFB_DATA" with
    | Some d -> d
    | None ->
        (match Sys.getenv_opt "HOME" with
         | Some home -> home ^ "/workspace/refs/mpfb2/src/mpfb/data"
         | None -> fail "set $MPFB_DATA to the mpfb2 CC0 data directory")
  in
  data ^ "/rigs/standard/rig.default.json"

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

(* find [needle] in [text] at or after [start]; loud failure *)
let find_from text needle start =
  let n = String.length text and m = String.length needle in
  let rec go i =
    if i + m > n then fail "rig data: %S not found" needle
    else if String.sub text i m = needle then i
    else go (i + 1)
  in
  go start

type bone = {
  mpfb : string;        (* upstream name, e.g. upperarm01.L *)
  name : string;        (* project name, e.g. upperarm01_l *)
  parent : string;      (* project parent name, "" = root *)
  head : float * float * float;
  tail : float * float * float;
}

(* project name: ".L" -> "_l", ".R" -> "_r" *)
let project_name mpfb =
  let n = String.length mpfb in
  if n > 2 && mpfb.[n - 2] = '.' then
    String.sub mpfb 0 (n - 2) ^ "_"
    ^ String.make 1 (Char.lowercase_ascii mpfb.[n - 1])
  else mpfb

(* the core bones, parents first; expected mpfb parent checked *)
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

let extract text (mpfb, expected_parent) =
  let key = "\n    \"" ^ mpfb ^ "\": {" in
  let start = find_from text key 0 in
  let head = parse_position text start in
  let tail_at = find_from text "\"tail\"" start in
  let tail = parse_position text tail_at in
  let parent_at = find_from text "\"parent\": \"" start in
  let parent_start = parent_at + String.length "\"parent\": \"" in
  let parent_end = find_from text "\"" parent_start in
  let parent =
    String.sub text parent_start (parent_end - parent_start)
  in
  if parent <> expected_parent then
    fail "rig data: bone %s parent is %S, expected %S (upstream \
          rig shape changed; update the wanted table)"
      mpfb parent expected_parent;
  { mpfb; name = project_name mpfb;
    parent = if parent = "" then "" else project_name parent;
    head; tail }

let bones =
  let text = read_file rig_path in
  List.map (extract text) wanted

(* Z shift so the lowest extracted joint stands on z=0 *)
let z_shift =
  List.fold_left
    (fun acc b ->
       let (_, _, hz) = b.head and (_, _, tz) = b.tail in
       min acc (min hz tz))
    infinity bones
  |> fun lowest -> -.lowest

let shift (x, y, z) = (x, y, z +. z_shift)

let height =
  List.fold_left
    (fun acc b ->
       let (_, _, hz) = shift b.head and (_, _, tz) = shift b.tail in
       max acc (max hz tz))
    0. bones

let bone_named name =
  match List.find_opt (fun b -> b.name = name) bones with
  | Some b -> b
  | None -> fail "internal: bone %s not extracted" name

let head_of name = shift (bone_named name).head
let tail_of name = shift (bone_named name).tail

(* mirrored right-side point of a left bone joint *)
let mirror (x, y, z) = (-.x, y, z)

(* ---------- ellipsoid segment parts ---------- *)

type vec = float * float * float

let sub (a, b, c) (d, e, f) : vec = (a -. d, b -. e, c -. f)
let add (a, b, c) (d, e, f) : vec = (a +. d, b +. e, c +. f)
let scale s (a, b, c) : vec = (s *. a, s *. b, s *. c)
let dot (a, b, c) (d, e, f) = a *. d +. b *. e +. c *. f
let cross (a, b, c) (d, e, f) : vec =
  (b *. f -. c *. e, c *. d -. a *. f, a *. e -. b *. d)
let norm v =
  let l = sqrt (dot v v) in
  if l < 1e-12 then fail "degenerate segment axis" else scale (1. /. l) v
let mid a b = scale 0.5 (add a b)

(* ellipsoid from [a] to [b] with cross radius [r]: a lathe
   profile along the segment axis, outward winding *)
let write_segment file a b r =
  let centre = mid a b in
  let axis = sub b a in
  let half = sqrt (dot axis axis) /. 2. in
  let u = if half < 1e-9 then (0., 0., 1.) else norm axis in
  let seed = if abs_float (dot u (0., 0., 1.)) > 0.9
    then (1., 0., 0.) else (0., 0., 1.) in
  let v = norm (cross seed u) in
  let w = cross u v in
  let axial = half +. r *. 0.7 in
  let rings = 12 and segs = 16 in
  let vertex i j =
    let t = pi *. float i /. float rings in
    let s = 2. *. pi *. float j /. float segs in
    let radial = add (scale (cos s) v) (scale (sin s) w) in
    let pos =
      add centre
        (add (scale (cos t *. axial) u)
           (scale (sin t *. r) radial))
    in
    let normal =
      norm (add (scale (cos t /. axial) u)
              (scale (sin t /. r) radial))
    in
    (pos, normal)
  in
  let vertices =
    List.concat_map
      (fun i -> List.init segs (fun j -> vertex i j))
      (List.init (rings + 1) (fun i -> i))
  in
  let idx i j = i * segs + (j mod segs) in
  let triangles =
    List.concat_map
      (fun i ->
         List.concat_map
           (fun j ->
              [ (idx i j, idx (i + 1) j, idx (i + 1) (j + 1));
                (idx i j, idx (i + 1) (j + 1), idx i (j + 1)) ])
           (List.init segs (fun j -> j)))
      (List.init rings (fun i -> i))
  in
  Glb.write (Filename.concat dir file) vertices triangles;
  Printf.printf "%s: ellipsoid r=%.3f\n" file r

(* ---------- parts + project ---------- *)

let fmt (x, y, z) = Printf.sprintf "%.6g,%.6g,%.6g" x y z

let () =
  (* torso: pelvis to neck, whole-pose bind (automatic weights) *)
  write_segment "torso.glb"
    (head_of "spine05") (head_of "neck01") 0.165;
  (* head + eyes bound to the head bone *)
  let head_mid = mid (head_of "head") (tail_of "head") in
  write_segment "head.glb" (head_of "head") (tail_of "head") 0.105;
  let (hx, hy, hz) = head_mid in
  write_segment "eye_l.glb"
    (hx +. 0.035, hy -. 0.085, hz +. 0.02)
    (hx +. 0.035, hy -. 0.085, hz +. 0.02) 0.014;
  write_segment "eye_r.glb"
    (hx -. 0.035, hy -. 0.085, hz +. 0.02)
    (hx -. 0.035, hy -. 0.085, hz +. 0.02) 0.014;
  (* arms: upper arm shoulder->elbow, forearm elbow->wrist *)
  let arm side =
    let m = if side = "l" then fun p -> p else mirror in
    write_segment ("upperarm_" ^ side ^ ".glb")
      (m (head_of "upperarm01_l")) (m (head_of "lowerarm01_l")) 0.055;
    write_segment ("forearm_" ^ side ^ ".glb")
      (m (head_of "lowerarm01_l")) (m (head_of "wrist_l")) 0.045
  in
  arm "l"; arm "r";
  (* legs: thigh hip->knee, shin knee->ankle, foot ankle->toe *)
  let leg side =
    let m = if side = "l" then fun p -> p else mirror in
    write_segment ("thigh_" ^ side ^ ".glb")
      (m (head_of "upperleg01_l")) (m (head_of "lowerleg01_l")) 0.085;
    write_segment ("shin_" ^ side ^ ".glb")
      (m (head_of "lowerleg01_l")) (m (head_of "foot_l")) 0.06;
    write_segment ("foot_" ^ side ^ ".glb")
      (m (head_of "foot_l")) (m (tail_of "foot_l")) 0.04
  in
  leg "l"; leg "r";
  Glb.write_box (Filename.concat dir "ground.glb")
    (0., 0., -0.01) (2.4, 2.4, 0.02) 0.;
  (* the project: declared skeleton + own clip + bound parts *)
  let oc = open_out (Filename.concat dir "human_rig.humanoc") in
  let line fmt = Printf.fprintf oc (fmt ^^ "\n") in
  line "# Human rig (line 5): mpfb2 CC0 rig.default.json core";
  line "# bones declared as a custom skeleton (bob mirrors x_l";
  line "# to x_r), ellipsoid segment parts bound per bone, own";
  line "# clip wave (5 s) swinging the left arm. Generated by";
  line "# gen.ml from $MPFB_DATA (CC0, read-only, not vendored);";
  line "# do not edit by hand. Run:";
  line "#   ocaml tools/humanoc.ml render \\";
  line "#     --project examples/human_rig/human_rig.humanoc \\";
  line "#     --out build/examples/human_rig --fast \\";
  line "#     --size 854x480 --frames 150 --fps 30 \\";
  line "#     --render human_rig.gif";
  line "schema=humanoc-project/1";
  line "character_id=5";
  line "topology=mpfb-base/1";
  line "params_hash=human-rig-wave-v1";
  line "height=%.6g" height;
  line "rig=custom";
  List.iter
    (fun b ->
       line "bone=%s:%s:%s:%s" b.name
         (if b.parent = "" then "-" else b.parent)
         (fmt (shift b.head)) (fmt (shift b.tail)))
    bones;
  line "clip=wave";
  line "clipdecl=wave:5";
  line "clippose=wave:upperarm01_l:0,-10,0:0,-75,0";
  line "clippose=wave:lowerarm01_l:0,-5,0:0,-45,0";
  line "clippose=wave:spine01:0,0,2:0,0,-2";
  line "clippose=wave:head:0,0,-6:0,0,6";
  line "pose=upperarm01_r:0,-10,0";
  line "camera=0.7,-3.4,1.35:0,0,0.85:40";
  line "light=sun:0.4,-0.6,-1:1,0.95,0.9:3";
  line "light=point:1.5,-2.5,2.2:1,0.9,0.8:60:0.05";
  line "part=ground:ground.glb:matte:0.55,0.57,0.6:root";
  line "part=torso:torso.glb::0.1,0.55,0.6";
  line "part=head:head.glb:skin:0.79,0.56,0.42:head";
  line "part=eye_l:eye_l.glb:eye:0.07,0.07,0.07:head:eye";
  line "part=eye_r:eye_r.glb:eye:0.07,0.07,0.07:head:eye";
  line "part=upperarm_l:upperarm_l.glb::0.9,0.45,0.15:upperarm01_l";
  line "part=forearm_l:forearm_l.glb::0.95,0.75,0.2:lowerarm01_l";
  line "part=upperarm_r:upperarm_r.glb::0.9,0.45,0.15:upperarm01_r";
  line "part=forearm_r:forearm_r.glb::0.95,0.75,0.2:lowerarm01_r";
  line "part=thigh_l:thigh_l.glb::0.2,0.3,0.8:upperleg01_l";
  line "part=shin_l:shin_l.glb::0.45,0.25,0.75:lowerleg01_l";
  line "part=foot_l:foot_l.glb::0.25,0.2,0.2:foot_l";
  line "part=thigh_r:thigh_r.glb::0.2,0.3,0.8:upperleg01_r";
  line "part=shin_r:shin_r.glb::0.45,0.25,0.75:lowerleg01_r";
  line "part=foot_r:foot_r.glb::0.25,0.2,0.2:foot_r";
  close_out oc;
  Printf.printf
    "human_rig.humanoc: %d declared bones (+%d mirrored), height %.3f\n"
    (List.length bones)
    (List.length
       (List.filter
          (fun b ->
             let n = String.length b.name in
             n > 2 && String.sub b.name (n - 2) 2 = "_l")
          bones))
    height
