(* Bevy examples/showcase/breakout.rs semantic copy (MIT/Apache
   upstream): classic Breakout, 2D sprites + stepping debug UI.
   Upstream constants copied (Transform units, /100 here):
   PADDLE_SIZE 120x20, paddle_y = BOTTOM_WALL(-300)+60 = -240,
   PADDLE_SPEED 500, BALL_DIAMETER 30 at (0,-50), BALL_SPEED 400
   initial dir (0.5,-0.5), WALL_THICKNESS 10, arena x +-450
   y +-300, BRICK_SIZE 100x30, gaps: paddle-bricks 270, bricks 5,
   bricks-ceiling 20, bricks-sides 20 -> 8 columns x 7 rows,
   brick centres x from -367.5 step 105, y from 45 step 35.
   Colours: background srgb(0.9,0.9,0.9), paddle (0.3,0.3,0.7),
   ball (1,0.5,0.5), brick (0.5,0.5,1), wall (0.8,0.8,0.8).
   humanoc form: 2D layout extruded to 3D solids (depth 0.3,
   ball a sphere) in bob z-up (bevy y -> bob z), bricks merged
   into one GLB mesh, ball and paddle on long-arm bones swinging
   (ball arc / paddle slide approximation; no translation
   surface). Parts are GLB via tools/glb.ml, gitignored.
   EXCLUDED (registered): scoreboard Text UI, stepping debug UI
   (stepping.rs module), collision sound (audio).
   BLOCKED: keyboard paddle, ball physics/collision/brick
   destruction/score -- no input/ECS runtime offline; frozen
   opening layout with swing motion only. *)
#use "../../tools/glb.ml";;

let dir = Filename.dirname Sys.argv.(0)
let pi = 4.0 *. atan 1.0

type vec = float * float * float
type mesh = { mutable verts : (vec * vec) list;
              mutable tris : (int * int * int) list;
              mutable n : int; mutable tn : int;
              mutable pieces : (int * int * int * int) list }

let new_mesh () = { verts = []; tris = []; n = 0; tn = 0; pieces = [] }
let vert m p nrm =
  let i = m.n in m.n <- i + 1; m.verts <- (p, nrm) :: m.verts; i
let tri m a b c =
  m.tn <- m.tn + 1; m.tris <- (a, b, c) :: m.tris
let quad m a b c d = tri m a b c; tri m a c d

(* bob verify requires pieces = 1 per part, so every primitive
   added to a mesh is recorded as a piece and write_mesh splits
   multi-piece meshes into <prefix>_NNN.glb parts; part() below
   expands the registration to match (split_registry). *)
let piece_begin m = (m.n, m.tn)
let piece_end m (vs, ts) =
  m.pieces <- (vs, m.n - vs, ts, m.tn - ts) :: m.pieces
let split_registry : (string * int) list ref = ref []

let write_mesh file m =
  let prefix =
    if Filename.check_suffix file ".glb"
    then Filename.chop_suffix file ".glb" else file in
  let verts = Array.of_list (List.rev m.verts) in
  let tris = Array.of_list (List.rev m.tris) in
  let pieces = List.rev m.pieces in
  split_registry := (prefix, List.length pieces) :: !split_registry;
  List.iteri (fun i (vs, vc, ts, tc) ->
    let name =
      if List.length pieces = 1 then file
      else Printf.sprintf "%s_%03d.glb" prefix i in
    let sub_verts =
      Array.to_list (Array.sub verts vs vc) in
    let sub_tris =
      List.map (fun (a, b, c) -> (a - vs, b - vs, c - vs))
        (Array.to_list (Array.sub tris ts tc)) in
    Glb.write (Filename.concat dir name) sub_verts sub_tris) pieces

let sub (a, b, c) (d, e, f) : vec = (a -. d, b -. e, c -. f)
let add (a, b, c) (d, e, f) : vec = (a +. d, b +. e, c +. f)
let scale s (a, b, c) : vec = (s *. a, s *. b, s *. c)
let dot (a, b, c) (d, e, f) = a *. d +. b *. e +. c *. f
let cross (a, b, c) (d, e, f) : vec =
  (b *. f -. c *. e, c *. d -. a *. f, a *. e -. b *. d)
let norm v =
  let l = sqrt (dot v v) in
  if l < 1e-12 then (0., 0., 1.) else scale (1. /. l) v

let add_box m (cx, cy, cz) (sx, sy, sz) =
  let mark = piece_begin m in
  let faces =
    [ ((0., 0., -1.), [ (-0.5,-0.5,-0.5); (-0.5,0.5,-0.5); (0.5,0.5,-0.5); (0.5,-0.5,-0.5) ]);
      ((0., 0., 1.),  [ (-0.5,-0.5,0.5); (0.5,-0.5,0.5); (0.5,0.5,0.5); (-0.5,0.5,0.5) ]);
      ((0., -1., 0.), [ (-0.5,-0.5,-0.5); (0.5,-0.5,-0.5); (0.5,-0.5,0.5); (-0.5,-0.5,0.5) ]);
      ((0., 1., 0.),  [ (-0.5,0.5,-0.5); (-0.5,0.5,0.5); (0.5,0.5,0.5); (0.5,0.5,-0.5) ]);
      ((-1., 0., 0.), [ (-0.5,-0.5,-0.5); (-0.5,-0.5,0.5); (-0.5,0.5,0.5); (-0.5,0.5,-0.5) ]);
      ((1., 0., 0.),  [ (0.5,-0.5,-0.5); (0.5,0.5,-0.5); (0.5,0.5,0.5); (0.5,-0.5,0.5) ]) ]
  in
  List.iter (fun (nrm, corners) ->
    let ids = List.map (fun (x, y, z) ->
      vert m (cx +. x *. sx, cy +. y *. sy, cz +. z *. sz) nrm) corners in
    match ids with [ a; b; c; d ] -> quad m a b c d | _ -> ()) faces;
  piece_end m mark

let add_ellipsoid m (cx, cy, cz) (rx, ry, rz) =
  let mark = piece_begin m in
  let rings = 14 and segs = 20 in
  let vertex i j =
    let t = pi *. float i /. float rings in
    let s = 2. *. pi *. float j /. float segs in
    let dx = sin t *. cos s and dy = sin t *. sin s and dz = cos t in
    vert m (cx +. rx *. dx, cy +. ry *. dy, cz +. rz *. dz)
      (norm (dx /. rx, dy /. ry, dz /. rz)) in
  let grid = Array.init (rings + 1) (fun i ->
    Array.init segs (fun j -> vertex i j)) in
  for i = 0 to rings - 1 do
    for j = 0 to segs - 1 do
      let j1 = (j + 1) mod segs in
      quad m grid.(i).(j) grid.(i + 1).(j) grid.(i + 1).(j1) grid.(i).(j1)
    done
  done;
  piece_end m mark

let add_cylinder m (cx, cy, cz) r h =
  let mark = piece_begin m in
  let segs = 24 in
  let ring z nz =
    Array.init segs (fun j ->
      let s = 2. *. pi *. float j /. float segs in
      vert m (cx +. r *. cos s, cy +. r *. sin s, z)
        (if nz = 0. then (cos s, sin s, 0.) else (0., 0., nz))) in
  let side_b = ring (cz -. h /. 2.) 0. and side_t = ring (cz +. h /. 2.) 0. in
  let cap_b = ring (cz -. h /. 2.) (-1.) and cap_t = ring (cz +. h /. 2.) 1. in
  let cb = vert m (cx, cy, cz -. h /. 2.) (0., 0., -1.) in
  let ct = vert m (cx, cy, cz +. h /. 2.) (0., 0., 1.) in
  for j = 0 to segs - 1 do
    let j1 = (j + 1) mod segs in
    quad m side_b.(j) side_b.(j1) side_t.(j1) side_t.(j);
    tri m cb cap_b.(j1) cap_b.(j);
    tri m ct cap_t.(j) cap_t.(j1)
  done;
  piece_end m mark


(* ---- project assembly ---- *)
let parts = ref []
let part name mat (r, g, b) bone =
  let count =
    try List.assoc name !split_registry with Not_found -> 1 in
  if count <= 1 then
    parts := (name, mat, r, g, b, bone) :: !parts
  else
    for i = count - 1 downto 0 do
      parts := (Printf.sprintf "%s_%03d" name i, mat, r, g, b, bone)
        :: !parts
    done

let project_header = {|
# Bevy examples/showcase/breakout.rs (MIT/Apache upstream),
# humanoc form: 2D arena extruded to 3D solids, /100 scale.
# Walls x +-4.5 z +-3 thickness 0.1, paddle 1.2x0.2 at
# z=-2.4, ball d=0.3 at (0,-0.5), bricks 8x7 of 1.0x0.3,
# centres x -3.675 step 1.05, z 0.45 step 0.35. Colours
# copied: bg 0.9 grey, paddle 0.3,0.3,0.7, ball 1,0.5,0.5,
# brick 0.5,0.5,1, wall 0.8 grey. Ball/paddle bone swings
# approximate flight/slide (no translation surface).
# gen.ml writes this file; GLB parts generated, gitignored.
# EXCLUDED: scoreboard Text UI, stepping debug UI, sound.
# BLOCKED: keyboard, physics/collision/score runtime.
# Regenerate: (cd examples/showcase_breakout && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/showcase_breakout/showcase_breakout.humanoc \
#     --out build/examples/showcase_breakout --fast --size 854x480 \
#     --frames 150 --fps 30 --render showcase_breakout.gif
|}

let () =
  let depth = 0.3 in
  let walls = new_mesh () in
  add_box walls (-4.5, 0., 0.) (0.1, depth, 6.1);
  add_box walls (4.5, 0., 0.) (0.1, depth, 6.1);
  add_box walls (0., 0., -3.) (9.1, depth, 0.1);
  add_box walls (0., 0., 3.) (9.1, depth, 0.1);
  write_mesh "walls.glb" walls;
  part "walls" "matte" (0.8, 0.8, 0.8) (Some "scene");
  let bricks = new_mesh () in
  for row = 0 to 6 do
    for col = 0 to 7 do
      add_box bricks
        (-3.675 +. float col *. 1.05, 0., 0.45 +. float row *. 0.35)
        (1.0, depth, 0.3)
    done
  done;
  write_mesh "bricks.glb" bricks;
  part "bricks" "plastic" (0.5, 0.5, 1.0) (Some "scene");
  let paddle = new_mesh () in
  add_box paddle (0., 0., -2.4) (1.2, depth, 0.2);
  write_mesh "paddle.glb" paddle;
  part "paddle" "plastic" (0.3, 0.3, 0.7) (Some "paddle");
  let ball = new_mesh () in
  add_ellipsoid ball (0., 0., -0.5) (0.15, 0.15, 0.15);
  write_mesh "ball.glb" ball;
  part "ball" "plastic" (1.0, 0.5, 0.5) (Some "ball");
  let oc = open_out (Filename.concat dir "showcase_breakout.humanoc") in
  let line fmt = Printf.fprintf oc (fmt ^^ "\n") in
  output_string oc
    (String.sub project_header 1 (String.length project_header - 1));
  line "schema=humanoc-project/1";
  line "character_id=607";
  line "topology=bevy-showcase-breakout/1";
  line "params_hash=showcase_breakout";
  line "height=1";
  line "rig=custom";
  line "ground=false";
  line "background=0.9,0.9,0.9";
  line "bone=scene:-:0,0,-1:0,0,0";
  (* long-arm pivots: rotation about bob y swings ball in an
     arc and slides the paddle sideways *)
  line "bone=ball:scene:0,0,-2.4:0,1,-2.4";
  line "bone=paddle:scene:0,0,-8.4:0,1,-8.4";
  line "clip=play";
  line "clipdecl=play:5";
  line "clippose=play:ball:0,-38,0:0,38,0";
  line "clippose=play:paddle:0,-14,0:0,14,0";
  line "camera=0,-8.6,0.4:0,0,0:45";
  line "light=area:0,-6,4:0,0,0:1,1,1:500:7,4";
  line "light=point:3,-4,4:1,1,1:300:0.1";
  List.iter (fun (name, mat, r, g, b, bone) ->
    match bone with
    | None -> line "part=%s:%s.glb:%s:%.4g,%.4g,%.4g" name name mat r g b
    | Some bn ->
        line "part=%s:%s.glb:%s:%.4g,%.4g,%.4g:%s" name name mat r g b bn)
    (List.rev !parts);
  close_out oc;
  Printf.printf "showcase_breakout: %d parts + humanoc written\n"
    (List.length !parts)
