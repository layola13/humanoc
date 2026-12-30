(* Bevy examples/showcase/stepping.rs semantic copy (MIT/Apache
   upstream): SteppingPlugin debug UI used by breakout.rs --
   pure UI, no 3D of its own. Upstream facts copied: independent
   DebugSchedule inserted after Update, Stepping resource over
   added schedules (breakout adds Update + FixedUpdate),
   build_ui lists schedule labels + system names as TextSpans,
   FONT_COLOR srgb(0.2,0.2,0.2), panel BackgroundColor
   srgba(1,1,1,0.33), cursor marks the next system, hint "Press
   ` to toggle stepping mode (S: step system, Space: step
   frame)" (or the without-feature message), keys Backquote /
   KeyS / Space / Slash, bevy_debug_stepping feature gate.
   humanoc form: host breakout arena (walls/bricks/paddle/ball,
   same constants as showcase_breakout, scaled 0.62, left) plus
   the stepping panel extruded to 3D slabs right: translucent-
   white panel, schedule header bar, eight system rows, cursor
   row highlighted and swinging vertically on a long-arm bone
   (stepping cursor approximation). Text glyphs NOT rendered.
   Parts are GLB via tools/glb.ml, gitignored.
   EXCLUDED (registered): stepping UI text/hint, panel node.
   BLOCKED: Stepping resource/schedule stepping, keyboard,
   feature gate -- no ECS debug runtime offline. *)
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
# Bevy examples/showcase/stepping.rs (MIT/Apache upstream),
# humanoc form: pure-UI SteppingPlugin shown over its host
# breakout arena (left, 0.62 scale, breakout constants) +
# stepping panel extruded right: srgba(1,1,1,0.33) panel,
# FONT_COLOR srgb(0.2,0.2,0.2) header/rows, cursor row
# highlighted, swinging vertically on a long-arm bone.
# Text/hint excluded, glyphs not rendered. gen.ml writes
# this file; GLB parts generated, gitignored.
# EXCLUDED: stepping UI text/hint.
# BLOCKED: Stepping/schedule stepping, Backquote/S/Space/
# Slash keys, bevy_debug_stepping feature gate.
# Regenerate: (cd examples/showcase_stepping && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/showcase_stepping/showcase_stepping.humanoc \
#     --out build/examples/showcase_stepping --fast --size 854x480 \
#     --frames 150 --fps 30 --render showcase_stepping.gif
|}

let () =
  (* host breakout arena, scaled 0.62, centred x=-2.2 *)
  let s = 0.62 and ox = -2.2 in
  let walls = new_mesh () in
  add_box walls (ox -. 4.5 *. s, 0., 0.) (0.1 *. s, 0.25, 6.1 *. s);
  add_box walls (ox +. 4.5 *. s, 0., 0.) (0.1 *. s, 0.25, 6.1 *. s);
  add_box walls (ox, 0., -3. *. s) (9.1 *. s, 0.25, 0.1 *. s);
  add_box walls (ox, 0., 3. *. s) (9.1 *. s, 0.25, 0.1 *. s);
  write_mesh "walls.glb" walls;
  part "walls" "matte" (0.8, 0.8, 0.8) (Some "scene");
  let bricks = new_mesh () in
  for row = 0 to 6 do
    for col = 0 to 7 do
      add_box bricks
        (ox +. (-3.675 +. float col *. 1.05) *. s, 0.,
         (0.45 +. float row *. 0.35) *. s)
        (1.0 *. s, 0.25, 0.3 *. s)
    done
  done;
  write_mesh "bricks.glb" bricks;
  part "bricks" "plastic" (0.5, 0.5, 1.0) (Some "scene");
  let paddle = new_mesh () in
  add_box paddle (ox, 0., -2.4 *. s) (1.2 *. s, 0.25, 0.2 *. s);
  write_mesh "paddle.glb" paddle;
  part "paddle" "plastic" (0.3, 0.3, 0.7) (Some "scene");
  let ball = new_mesh () in
  add_ellipsoid ball (ox +. 0.5, 0., -0.5 *. s)
    (0.15 *. s, 0.15 *. s, 0.15 *. s);
  write_mesh "ball.glb" ball;
  part "ball" "plastic" (1.0, 0.5, 0.5) (Some "ball");
  (* stepping panel right *)
  let px = 3.4 in
  let panel = new_mesh () in
  add_box panel (px, 0.1, 0.) (3.4, 0.2, 4.6);
  write_mesh "panel.glb" panel;
  part "panel" "matte" (0.92, 0.92, 0.92) (Some "scene");
  let header = new_mesh () in
  add_box header (px, -0.06, 1.85) (3.0, 0.14, 0.42);
  write_mesh "panel_header.glb" header;
  part "panel_header" "matte" (0.2, 0.2, 0.2) (Some "scene");
  let rows = new_mesh () in
  for k = 0 to 7 do
    let z = 1.25 -. float k *. 0.42 in
    let wdt = 2.2 +. 0.5 *. sin (float k *. 1.7) in
    add_box rows (px -. 1.5 +. wdt /. 2., -0.06, z) (wdt, 0.14, 0.26)
  done;
  write_mesh "system_rows.glb" rows;
  part "system_rows" "matte" (0.45, 0.45, 0.5) (Some "scene");
  let cursor = new_mesh () in
  add_box cursor (px, -0.16, 0.41) (3.1, 0.12, 0.36);
  write_mesh "cursor_row.glb" cursor;
  part "cursor_row" "neon" (0.35, 0.85, 0.45) (Some "cursor");
  let hint = new_mesh () in
  add_box hint (px, -0.06, -2.0) (3.0, 0.14, 0.3);
  write_mesh "hint_bar.glb" hint;
  part "hint_bar" "matte" (0.2, 0.2, 0.2) (Some "scene");
  let oc = open_out (Filename.concat dir "showcase_stepping.humanoc") in
  let line fmt = Printf.fprintf oc (fmt ^^ "\n") in
  output_string oc
    (String.sub project_header 1 (String.length project_header - 1));
  line "schema=humanoc-project/1";
  line "character_id=613";
  line "topology=bevy-showcase-stepping/1";
  line "params_hash=showcase_stepping";
  line "height=1";
  line "rig=custom";
  line "ground=false";
  line "background=0.9,0.9,0.9";
  line "bone=scene:-:0,0,-1:0,0,0";
  line "bone=ball:scene:%.4g,0,%.4g:%.4g,1,%.4g"
    ox (-2.4 *. s) ox (-2.4 *. s);
  (* long-arm pivot far right: ry swing moves cursor vertically *)
  line "bone=cursor:scene:%.4g,0,0.41:%.4g,1,0.41" (px +. 8.) (px +. 8.);
  line "clip=stepping";
  line "clipdecl=stepping:5";
  line "clippose=stepping:ball:0,-30,0:0,30,0";
  line "clippose=stepping:cursor:0,-9,0:0,9,0";
  line "camera=0.4,-11,0.6:0.4,0,0:45";
  line "light=area:0,-7,5:0,0,0:1,1,1:650:8,5";
  line "light=point:-4,-5,4:1,1,1:300:0.1";
  List.iter (fun (name, mat, r, g, b, bone) ->
    match bone with
    | None -> line "part=%s:%s.glb:%s:%.4g,%.4g,%.4g" name name mat r g b
    | Some bn ->
        line "part=%s:%s.glb:%s:%.4g,%.4g,%.4g:%s" name name mat r g b bn)
    (List.rev !parts);
  close_out oc;
  Printf.printf "showcase_stepping: %d parts + humanoc written\n"
    (List.length !parts)
