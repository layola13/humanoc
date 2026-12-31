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
   surface). Parts are GLB via tools/hb_geometry.ml (hb_geometry), gitignored.
   EXCLUDED (registered): scoreboard Text UI, stepping debug UI
   (stepping.rs module), collision sound (audio).
   BLOCKED: keyboard paddle, ball physics/collision/brick
   destruction/score -- no input/ECS runtime offline; frozen
   opening layout with swing motion only. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;

let dir = Filename.dirname Sys.argv.(0)

(* Geometry via hb_geometry (hb_cli geometry): each primitive
   added to a mesh is recorded as a piece spec (centre/size in
   scene Z-up coords) and write_mesh generates it with the
   matching hb_geometry builder -- cuboid / ellipsoid
   (sphere-uv under scale) / cylinder / polygon prism
   (extrusion profile=polygon). bob verify requires pieces = 1
   per part, so multi-piece meshes split into <prefix>_NNN.glb
   parts; part() below expands the registration to match
   (split_registry). No mesh data is generated in OCaml. *)
type vec = float * float * float
type piece =
  | Box of vec * vec
  | Ellipsoid of vec * vec
  | Cylinder of vec * float * float
  | Prism of (float * float) list * float * float
type mesh = { mutable pieces : piece list }

let new_mesh () = { pieces = [] }
let add_piece m p = m.pieces <- p :: m.pieces
let add_box m centre size = add_piece m (Box (centre, size))
let add_ellipsoid m centre radii =
  add_piece m (Ellipsoid (centre, radii))
let add_cylinder m centre r h = add_piece m (Cylinder (centre, r, h))
let add_prism m pts y0 y1 = add_piece m (Prism (pts, y0, y1))

let split_registry : (string * int) list ref = ref []

let write_piece path = function
  | Box (centre, size) -> Hb_geometry.box_scene path centre size 0.
  | Ellipsoid (centre, radii) ->
      Hb_geometry.ellipsoid_scene path centre radii 20 14
  | Cylinder (centre, r, h) ->
      Hb_geometry.cylinder_scene path centre r h 24
  | Prism (pts, y0, y1) -> Hb_geometry.prism_scene path pts y0 y1

let write_mesh file m =
  let prefix =
    if Filename.check_suffix file ".glb"
    then Filename.chop_suffix file ".glb" else file in
  let pieces = List.rev m.pieces in
  split_registry := (prefix, List.length pieces) :: !split_registry;
  List.iteri (fun i piece ->
    let name =
      if List.length pieces = 1 then file
      else Printf.sprintf "%s_%03d.glb" prefix i in
    write_piece (Filename.concat dir name) piece) pieces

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
# Line6 residual redo (2026-12-31): SCORE label shrunk/
# condensed/moved clear of the bricks, ball+paddle
# clip starts at the upstream opening pose (frame 0
# flat paddle, centred ball), point light removed +
# emissive 0.55 flatten (sprites are unlit upstream).
# Regenerate: (cd examples/showcase_breakout && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/showcase_breakout/showcase_breakout.humanoc \
#     --out build/examples/showcase_breakout --fast --size 854x480 \
#     --frames 150 --fps 30 --render showcase_breakout.gif
|}

let () =
  let depth = 0.06 in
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
  part "bricks" "matte" (0.5, 0.5, 1.0) (Some "scene");
  let paddle = new_mesh () in
  add_box paddle (0., 0., -2.4) (1.2, depth, 0.2);
  write_mesh "paddle.glb" paddle;
  part "paddle" "matte" (0.3, 0.3, 0.7) (Some "paddle");
  let ball = new_mesh () in
  add_ellipsoid ball (0., 0., -0.5) (0.15, 0.15, 0.15);
  write_mesh "ball.glb" ball;
  part "ball" "matte" (1.0, 0.5, 0.5) (Some "ball");
  let label name mat (r, g, b) bone (x, y, z) s str =
    let before = Stroke_scene.count () in
    Stroke_scene.text name (x, y, z) (s *. 0.8, 0., 0.) (0., 0., s)
      (s *. 0.16) str;
    for i = before + 1 to Stroke_scene.count () do
      part (Printf.sprintf "%s_%d" name i) mat (r, g, b) bone
    done in
  label "lbl" "matte" (0.5, 0.5, 1.0) (Some "scene")
    (-4.35, -0.3, 2.68) 0.11 "SCORE 0";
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
  line "clippose=play:ball:0,0,0:0,38,0";
  line "clippose=play:paddle:0,0,0:0,10,0";
  line "camera=0,-8.4,0.15:0,0,0:45";
  line "light=area:0,-9,2:0,0,0:1,1,1:340:10,7";
  List.iter (fun (name, mat, r, g, b, bone) ->
    (match bone with
     | None -> line "part=%s:%s.glb:%s:%.4g,%.4g,%.4g" name name mat r g b
     | Some bn ->
         line "part=%s:%s.glb:%s:%.4g,%.4g,%.4g:%s" name name mat r g b bn);
    (* line6: emissive flatten -- upstream sprites are
       unlit flat colour; the point-light gradient made
       bricks shade blue-violet across the arena *)
    line "mat=%s;roughness=1;emissive=%.4g,%.4g,%.4g;emission=0.45"
      name r g b)
    (List.rev !parts);
  close_out oc;
  Printf.printf "showcase_breakout: %d parts + humanoc written\n"
    (List.length !parts)
