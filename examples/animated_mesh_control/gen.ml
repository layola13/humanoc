(* Bevy examples/animation/animated_mesh_control.rs
   semantic copy (MIT/Apache upstream): the skinned fox
   with three clips (Run/Walk/Survey from Fox.glb) in one
   blend graph; Run plays first on repeat, keyboard
   controls pause/resume (space), speed (up/down x1.2/
   x0.8), seek (left/right +-0.1 s), repeat count (1-3,
   L = forever) and switch clip with a 250 ms transition
   (return). Same camera/plane/light as animated_mesh.

   humanoc form: own quadruped custom skeleton + GLB
   segment parts (animated_mesh form), three own clips
   declared (run 1 s, walk 2 s gentler gait, survey 4 s
   head/tail look-around, legs still) and clip=run
   selected repeating, which is upstream initial
   state (bob stretches the clip over the 150 frames:
   one stride cycle per 5 s video, gif loops it); it
   really drives bob pose()/bind()
   every frame. Bevy Y-up -> bob Z-up (x,y,z)->(x,-z,y),
   camera/light scaled 1/100, fox faces -Y. Parts are
   GLB via tools/hb_geometry.ml; generated .glb are gitignored.
   Run with cwd = this directory.

   BLOCKED / approximation (registered, not faked):
   - Keyboard control (pause/speed/seek/repeat-count/
     clip switch + 250 ms AnimationTransitions blend):
     no input or playback-control surface in the offline
     project form; only the initial Run-on-repeat state
     is rendered. Walk/survey clips are declared in the
     pipe (clips(run=1,walk=2,survey=4)) but not played.
   - Fox.glb skinned mesh + baked Run/Walk/Survey clips:
     asset not vendored, no glTF skin/clip import; own
     rig/clips stand in, gaits authored.
   - Instructions Text UI node: UI excluded per
     AGENTS.md, not rendered.
   - Ambient 2000 / cascade shadows: area fill + sun
     stand in; shadows are bob path tracing's own.
   - animated_ui.rs: UI, excluded per AGENTS.md, not
     implemented (registered here only). *)
#use "../../tools/hb_geometry.ml";;

let dir = Filename.dirname Sys.argv.(0)

(* Scene composition (bones/clip/camera/parts) lives in
   main.rt (Rattle ECS); geometry through hb_geometry:
   ellipsoid segments + disc + box primitives. *)
let write_segment file a b r =
  Hb_geometry.segment_scene (Filename.concat dir file) a b r 16 12

let write_disc file r =
  Hb_geometry.disc_scene (Filename.concat dir file)
    (0., 0., -0.01) r 0.02 40
let pi = 4.0 *. atan 1.0

(* ---------- example configuration ---------- *)

let ground_circle = false
let mask_colors = false
let step_puffs = false

let run_swings =
  [ "clippose=run:frontupper_l:-35,0,0:35,0,0";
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

let walk_swings =
  [ "clippose=walk:frontupper_l:-18,0,0:18,0,0";
    "clippose=walk:frontupper_r:18,0,0:-18,0,0";
    "clippose=walk:hindupper_l:18,0,0:-18,0,0";
    "clippose=walk:hindupper_r:-18,0,0:18,0,0";
    "clippose=walk:frontfore_l:2,0,0:22,0,0";
    "clippose=walk:frontfore_r:22,0,0:2,0,0";
    "clippose=walk:hindlower_l:-20,0,0:-2,0,0";
    "clippose=walk:hindlower_r:-2,0,0:-20,0,0";
    "clippose=walk:head:3,0,0:-3,0,0";
    "clippose=walk:tail1:0,0,-8:0,0,8";
    "clippose=walk:tail2:0,0,-12:0,0,12" ]

(* survey: standing look-around, legs still *)
let survey_swings =
  [ "clippose=survey:head:-6,0,-28:8,0,28";
    "clippose=survey:neck:0,0,-10:0,0,10";
    "clippose=survey:tail1:0,0,-18:0,0,18";
    "clippose=survey:tail2:0,0,-26:0,0,26";
    "clippose=survey:chest:-2,0,0:2,0,0" ]

(* bob plays the first declared clip; clip= names it *)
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

let () =
  List.iter
    (fun (name, a, b, r, _, _) ->
       write_segment (name ^ ".glb") a b r)
    parts;
  if ground_circle then write_disc "ground.glb" 1.9
  else
    Hb_geometry.box_scene (Filename.concat dir "ground.glb")
      (0., 0., -0.011) (30., 30., 0.02) 0.;
  print_endline "animated_mesh_control: glb parts written (scene in main.rt)"
