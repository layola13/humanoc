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
   tools/hb_geometry.ml; generated .glb are gitignored. Run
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

let ground_circle = true
let mask_colors = true
let step_puffs = false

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
  print_endline "animation_masks: glb parts written (scene in main.rt)"
