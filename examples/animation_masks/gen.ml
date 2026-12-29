(* Bevy examples/animation/animation_masks.rs semantic
   copy (MIT/Apache upstream): fox (scale 0.07) on a
   green Circle(7) ground, Camera3d (-15,10,20) ->
   (0,1,0), point light (-4,8,13) intensity 10^7,
   ambient 100. Three clips (idle/walk/run) blend
   additively with mask groups head / front-left /
   front-right / hind-left / hind-right / tail; radio
   UI selects per group which clip drives it (default
   all Run); bones outside every group get no target.

   humanoc form: own quadruped custom skeleton + GLB
   segment parts (animated_mesh form) on a disc ground,
   parts colour-coded by mask group (head red, front-
   left green, front-right blue, hind-left yellow,
   hind-right purple, tail cyan, unmasked body grey)
   so the six groups are visible; three own clips
   declared (idle/walk/run), clip=run selected = the
   default all-Run UI state (bob stretches the clip
   over the 150 frames: one cycle per 5 s video),
   every group chain swinging
   in the run clip, really driving bob pose()/bind().
   Bevy Y-up -> bob Z-up (x,y,z)->(x,-z,y); camera/light
   are upstream values /10 (fox ~1 m, disc r=1.9 ~ the
   r=7 circle at fox scale). Parts are GLB via
   tools/glb.ml; generated .glb are gitignored. Run
   with cwd = this directory.

   BLOCKED / approximation (registered, not faked):
   - Mask groups / additive blend graph / per-group
     clip selection: no mask or blend surface in the
     offline project form; one clip plays whole-body.
     Idle/walk are declared in the pipe but not blended
     in, and toggling a group off is not possible.
   - Radio-button UI (feathers): UI excluded per
     AGENTS.md, not rendered.
   - Fox.glb skinned mesh + baked idle/walk/run clips:
     asset not vendored, no glTF skin/clip import; own
     rig/clips stand in, gaits authored. Group colours
     are a visualisation deviation from the fox texture.
   - Ambient 100: area fill stands in.
   - animated_ui.rs: UI, excluded per AGENTS.md, not
     implemented (registered here only). *)
#use "../../tools/glb.ml";;

let dir = Filename.dirname Sys.argv.(0)
let pi = 4.0 *. atan 1.0

(* ---------- example configuration ---------- *)

let base = "animation_masks"
let character_id = 76
let topology = "bevy-animation-masks/1"
let params_hash = "animation_masks"
let ground_circle = true
let mask_colors = true
let step_puffs = false

(* bob plays the first declared clip; clip= names it *)
let clip_lines =
  [ "clip=run"; "clipdecl=run:1"; "clipdecl=idle:3";
    "clipdecl=walk:2";
    (* idle: breathing head/tail only *)
    "clippose=idle:head:2,0,0:-2,0,0";
    "clippose=idle:tail1:0,0,-6:0,0,6";
    "clippose=idle:tail2:0,0,-9:0,0,9";
    (* walk: gentle gait *)
    "clippose=walk:frontupper_l:-18,0,0:18,0,0";
    "clippose=walk:frontupper_r:18,0,0:-18,0,0";
    "clippose=walk:hindupper_l:18,0,0:-18,0,0";
    "clippose=walk:hindupper_r:-18,0,0:18,0,0";
    "clippose=walk:head:3,0,0:-3,0,0";
    "clippose=walk:tail1:0,0,-8:0,0,8";
    (* run: every mask group chain swings (all-Run) *)
    "clippose=run:frontupper_l:-35,0,0:35,0,0";
    "clippose=run:frontupper_r:35,0,0:-35,0,0";
    "clippose=run:hindupper_l:35,0,0:-35,0,0";
    "clippose=run:hindupper_r:-35,0,0:35,0,0";
    "clippose=run:frontfore_l:5,0,0:45,0,0";
    "clippose=run:frontfore_r:45,0,0:5,0,0";
    "clippose=run:hindlower_l:-40,0,0:-5,0,0";
    "clippose=run:hindlower_r:-5,0,0:-40,0,0";
    "clippose=run:spine:-5,0,0:5,0,0";
    "clippose=run:chest:-4,0,0:4,0,0";
    "clippose=run:head:7,0,0:-7,0,0";
    "clippose=run:tail1:0,0,-14:0,0,14";
    "clippose=run:tail2:0,0,-20:0,0,20" ]

let camera_line = "camera=-1.5,-2.0,1.0:0,0,0.35:45"

let light_lines =
  [ "light=point:-0.4,-1.3,0.8:1,1,1:60:0.05";
    "light=area:0.8,-2.2,1.8:0,0,0.3:1,1,1:70:2.4,1.6" ]

let project_header = {|
# Bevy examples/animation/animation_masks.rs semantic
# copy (MIT/Apache bevy): fox scale 0.07 on Circle(7)
# green ground, Camera3d (-15,10,20)->(0,1,0), point
# light (-4,8,13); idle/walk/run additive blend with
# mask groups head/FL/FR/HL/HR/tail, UI default all
# Run. humanoc form: own quadruped custom skeleton +
# GLB parts colour-coded by mask group (head red, FL
# green, FR blue, HL yellow, HR purple, tail cyan,
# unmasked body grey), disc ground, three own clips
# declared, clip=run = all-Run state (stretched
# over 150 frames: one cycle per 5 s) driving
# bob pose()/bind(). Bevy Y-up -> bob Z-up, camera/
# light /10. gen.ml writes this file.
# BLOCKED / approximation (registered, not faked):
# - Mask groups / additive blending / per-group clip
#   selection: no mask/blend surface offline; one clip
#   plays whole-body, idle/walk declared not blended,
#   toggling groups off impossible.
# - Radio UI: excluded per AGENTS.md, not rendered.
# - Fox.glb + baked clips: asset not vendored, no glTF
#   skin/clip import; own rig/clips; group colours are
#   a visualisation deviation from the fox texture.
# - Ambient 100: area fill stands in.
# - animated_ui.rs: UI, excluded, registered only.
# Regenerate: (cd examples/animation_masks && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/animation_masks/animation_masks.humanoc \
#     --out build/examples/animation_masks --fast --size 854x480 \
#     --frames 150 --fps 30 --render animation_masks.gif
|}

(* ---------- fox skeleton (Z up, faces -Y, left +X) ---------- *)

type vec = float * float * float

(* name, parent ("-" = root), head, tail; parents first.
   Only _l leg bones are declared: bob mirrors them to _r. *)
let bones =
  [ ("root", "-", (0., 0.45, 0.55), (0., 0.25, 0.58));
    ("spine", "root", (0., 0.25, 0.58), (0., -0.05, 0.62));
    ("chest", "spine", (0., -0.05, 0.62), (0., -0.32, 0.64));
    ("neck", "chest", (0., -0.32, 0.64), (0., -0.48, 0.78));
    ("head", "neck", (0., -0.48, 0.78), (0., -0.64, 0.82));
    ("tail1", "root", (0., 0.45, 0.55), (0., 0.68, 0.62));
    ("tail2", "tail1", (0., 0.68, 0.62), (0., 0.90, 0.55));
    ("tail3", "tail2", (0., 0.90, 0.55), (0., 1.06, 0.42));
    ("frontupper_l", "chest", (0.13, -0.28, 0.55),
     (0.13, -0.28, 0.30));
    ("frontfore_l", "frontupper_l", (0.13, -0.28, 0.30),
     (0.13, -0.28, 0.09));
    ("frontpaw_l", "frontfore_l", (0.13, -0.28, 0.09),
     (0.13, -0.37, 0.03));
    ("hindupper_l", "root", (0.14, 0.38, 0.55),
     (0.14, 0.30, 0.32));
    ("hindlower_l", "hindupper_l", (0.14, 0.30, 0.32),
     (0.14, 0.41, 0.10));
    ("hindpaw_l", "hindlower_l", (0.14, 0.41, 0.10),
     (0.14, 0.32, 0.03)) ]

let bone_head name =
  let (_, _, head, _) =
    List.find (fun (n, _, _, _) -> n = name) bones in
  head

let bone_tail name =
  let (_, _, _, tail) =
    List.find (fun (n, _, _, _) -> n = name) bones in
  tail

let mirror (x, y, z) : vec = (-.x, y, z)

(* ---------- ellipsoid segment parts (human_rig form) ---------- *)

let sub (a, b, c) (d, e, f) : vec = (a -. d, b -. e, c -. f)
let add (a, b, c) (d, e, f) : vec = (a +. d, b +. e, c +. f)
let scale s (a, b, c) : vec = (s *. a, s *. b, s *. c)
let dot (a, b, c) (d, e, f) = a *. d +. b *. e +. c *. f
let cross (a, b, c) (d, e, f) : vec =
  (b *. f -. c *. e, c *. d -. a *. f, a *. e -. b *. d)
let norm v =
  let l = sqrt (dot v v) in
  if l < 1e-12 then failwith "degenerate segment axis"
  else scale (1. /. l) v
let mid a b = scale 0.5 (add a b)

let write_segment file a b r =
  let centre = mid a b in
  let axis = sub b a in
  let half = sqrt (dot axis axis) /. 2. in
  let u = if half < 1e-9 then (0., 0., 1.) else norm axis in
  let seed = if abs_float (dot u (0., 0., 1.)) > 0.9
    then (1., 0., 0.) else (0., 0., 1.) in
  let v = norm (cross seed u) in
  let w = cross u v in
  let axial = if half < 1e-9 then r else half +. r *. 0.7 in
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
  Glb.write (Filename.concat dir file) vertices triangles

(* flat cylinder (Circle ground) top at z=0, radius r,
   watertight so verify passes *)
let write_disc file r =
  let segs = 40 and h = 0.02 in
  let rim z nz =
    List.init segs (fun j ->
        let s = 2. *. pi *. float j /. float segs in
        ((r *. cos s, r *. sin s, z), (0., 0., nz)))
  in
  let side =
    List.init segs (fun j ->
        let s = 2. *. pi *. float j /. float segs in
        let n = (cos s, sin s, 0.) in
        [ ((r *. cos s, r *. sin s, 0.), n);
          ((r *. cos s, r *. sin s, -.h), n) ])
    |> List.concat
  in
  (* vertices: 0 top centre, 1 bottom centre, then top rim,
     bottom rim, side pairs *)
  let vertices =
    ((0., 0., 0.), (0., 0., 1.))
    :: ((0., 0., -.h), (0., 0., -1.))
    :: rim 0. 1. @ rim (-.h) (-1.) @ side
  in
  let top j = 2 + (j mod segs) in
  let bot j = 2 + segs + (j mod segs) in
  let side_top j = 2 + 2 * segs + 2 * (j mod segs) in
  let side_bot j = side_top j + 1 in
  let triangles =
    List.concat_map
      (fun j ->
         [ (0, top j, top (j + 1));
           (1, bot (j + 1), bot j);
           (side_top j, side_bot j, side_bot (j + 1));
           (side_top j, side_bot (j + 1), side_top (j + 1)) ])
      (List.init segs (fun j -> j))
  in
  Glb.write (Filename.concat dir file) vertices triangles

(* ---------- parts table ---------- *)

(* name, segment a, segment b, radius, colour, bind bone *)
type part = string * vec * vec * float * vec * string

let orange = (0.85, 0.42, 0.13)
let cream = (0.95, 0.88, 0.75)
let dark = (0.16, 0.12, 0.10)
let grey = (0.55, 0.55, 0.58)

(* mask-group colours (animation_masks visualisation) *)
let group_colour group natural =
  if not mask_colors then natural
  else match group with
    | "head" -> (0.85, 0.15, 0.15)
    | "front_l" -> (0.15, 0.75, 0.25)
    | "front_r" -> (0.15, 0.35, 0.90)
    | "hind_l" -> (0.90, 0.80, 0.15)
    | "hind_r" -> (0.75, 0.25, 0.85)
    | "tail" -> (0.15, 0.80, 0.85)
    | _ -> grey

let leg_parts side =
  let m = if side = "l" then fun p -> p else mirror in
  let front = "front_" ^ side and hind = "hind_" ^ side in
  [ ("frontupper_" ^ side, m (bone_head "frontupper_l"),
     m (bone_tail "frontupper_l"), 0.055,
     group_colour front orange, "frontupper_" ^ side);
    ("frontfore_" ^ side, m (bone_head "frontfore_l"),
     m (bone_tail "frontfore_l"), 0.042,
     group_colour front orange, "frontfore_" ^ side);
    ("frontpaw_" ^ side, m (bone_head "frontpaw_l"),
     m (bone_tail "frontpaw_l"), 0.038,
     group_colour front dark, "frontpaw_" ^ side);
    ("hindupper_" ^ side, m (bone_head "hindupper_l"),
     m (bone_tail "hindupper_l"), 0.070,
     group_colour hind orange, "hindupper_" ^ side);
    ("hindlower_" ^ side, m (bone_head "hindlower_l"),
     m (bone_tail "hindlower_l"), 0.045,
     group_colour hind orange, "hindlower_" ^ side);
    ("hindpaw_" ^ side, m (bone_head "hindpaw_l"),
     m (bone_tail "hindpaw_l"), 0.038,
     group_colour hind dark, "hindpaw_" ^ side) ]

let puff_parts =
  if not step_puffs then []
  else
    List.concat_map
      (fun side ->
         let m = if side = "l" then fun p -> p else mirror in
         [ ("puff_front_" ^ side,
            m (0.13, -0.34, 0.05), m (0.13, -0.34, 0.05),
            0.075, (0.96, 0.96, 0.96), "frontpaw_" ^ side);
           ("puff_hind_" ^ side,
            m (0.14, 0.34, 0.05), m (0.14, 0.34, 0.05),
            0.075, (0.96, 0.96, 0.96), "hindpaw_" ^ side) ])
      [ "l"; "r" ]

let parts : part list =
  [ ("torso", bone_head "root", bone_tail "spine", 0.165,
     group_colour "body" orange, "spine");
    ("chest", bone_head "spine", bone_tail "chest", 0.155,
     group_colour "body" orange, "chest");
    ("belly", (0., 0.30, 0.46), (0., -0.25, 0.50), 0.125,
     group_colour "body" cream, "spine");
    ("neck", bone_head "neck", bone_tail "neck", 0.095,
     group_colour "body" orange, "neck");
    ("head", bone_head "head", bone_tail "head", 0.105,
     group_colour "head" orange, "head");
    ("snout", (0., -0.62, 0.79), (0., -0.80, 0.74), 0.052,
     group_colour "head" cream, "head");
    ("nose", (0., -0.82, 0.74), (0., -0.82, 0.74), 0.026,
     group_colour "head" dark, "head");
    ("ear_l", (0.065, -0.52, 0.88), (0.085, -0.50, 1.04),
     0.038, group_colour "head" orange, "head");
    ("ear_r", (-0.065, -0.52, 0.88), (-0.085, -0.50, 1.04),
     0.038, group_colour "head" orange, "head");
    ("eye_l", (0.055, -0.66, 0.85), (0.055, -0.66, 0.85),
     0.018, group_colour "head" dark, "head");
    ("eye_r", (-0.055, -0.66, 0.85), (-0.055, -0.66, 0.85),
     0.018, group_colour "head" dark, "head");
    ("tail1", bone_head "tail1", bone_tail "tail1", 0.085,
     group_colour "tail" orange, "tail1");
    ("tail2", bone_head "tail2", bone_tail "tail2", 0.095,
     group_colour "tail" orange, "tail2");
    ("tail3", bone_head "tail3", bone_tail "tail3", 0.075,
     group_colour "tail" cream, "tail3") ]
  @ leg_parts "l" @ leg_parts "r" @ puff_parts

(* ---------- write parts + project ---------- *)

let fmt (x, y, z) = Printf.sprintf "%.6g,%.6g,%.6g" x y z

let () =
  List.iter
    (fun (name, a, b, r, _, _) ->
       write_segment (name ^ ".glb") a b r)
    parts;
  if ground_circle then write_disc "ground.glb" 1.9
  else
    Glb.write_box (Filename.concat dir "ground.glb")
      (0., 0., -0.011) (30., 30., 0.02) 0.;
  let oc = open_out (Filename.concat dir (base ^ ".humanoc")) in
  let line fmt = Printf.fprintf oc (fmt ^^ "\n") in
  output_string oc
    (String.sub project_header 1
       (String.length project_header - 1));
  line "schema=humanoc-project/1";
  line "character_id=%d" character_id;
  line "topology=%s" topology;
  line "params_hash=%s" params_hash;
  line "height=1.04";
  line "rig=custom";
  line "ground=false";
  List.iter
    (fun (name, parent, head, tail) ->
       line "bone=%s:%s:%s:%s" name parent (fmt head)
         (fmt tail))
    bones;
  List.iter (line "%s") clip_lines;
  line "%s" camera_line;
  List.iter (line "%s") light_lines;
  line "part=ground:ground.glb:matte:0.3,0.5,0.3:root";
  List.iter
    (fun (name, _, _, _, colour, bone) ->
       line "part=%s:%s.glb::%s:%s" name name (fmt colour)
         bone)
    parts;
  close_out oc;
  Printf.printf "%s: %d parts + %s.humanoc written\n" base
    (List.length parts + 1) base
