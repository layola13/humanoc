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
   Parts are GLB via tools/hb_geometry.ml (hb_geometry), gitignored.
   EXCLUDED (registered): stepping UI text/hint, panel node.
   BLOCKED: Stepping resource/schedule stepping, keyboard,
   feature gate -- no ECS debug runtime offline. *)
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
  part "bricks" "matte" (0.5, 0.5, 1.0) (Some "scene");
  let paddle = new_mesh () in
  add_box paddle (ox, 0., -2.4 *. s) (1.2 *. s, 0.25, 0.2 *. s);
  write_mesh "paddle.glb" paddle;
  part "paddle" "matte" (0.3, 0.3, 0.7) (Some "scene");
  let ball = new_mesh () in
  add_ellipsoid ball (ox +. 0.5, 0., -0.5 *. s)
    (0.15 *. s, 0.15 *. s, 0.15 *. s);
  write_mesh "ball.glb" ball;
  part "ball" "matte" (1.0, 0.5, 0.5) (Some "ball");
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
  add_box cursor (px, -0.16, 0.41) (3.1, 0.12, 0.2);
  write_mesh "cursor_row.glb" cursor;
  part "cursor_row" "neon" (0.35, 0.85, 0.45) (Some "cursor");
  let hint = new_mesh () in
  add_box hint (px, -0.06, -2.0) (3.0, 0.14, 0.3);
  write_mesh "hint_bar.glb" hint;
  part "hint_bar" "matte" (0.2, 0.2, 0.2) (Some "scene");
  let label name mat (r, g, b) bone (x, y, z) s str =
    let before = Stroke_scene.count () in
    Stroke_scene.text name (x, y, z) (s, 0., 0.) (0., 0., s)
      (s *. 0.16) str;
    for i = before + 1 to Stroke_scene.count () do
      part (Printf.sprintf "%s_%d" name i) mat (r, g, b) bone
    done in
  label "lbl" "matte" (0.92, 0.92, 0.92) (Some "scene")
    (2.19, -0.2, 1.73) 0.24 "STEPPING";
  label "lbl" "matte" (0.92, 0.92, 0.92) (Some "scene")
    (2.35, -0.2, -2.1) 0.2 "SPACE STEP";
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
  line "clippose=stepping:cursor:0,-3,0:0,3,0";
  line "camera=0.65,-7.4,0.3:0.65,0,0:45";
  line "light=area:0,-7,1.5:0,0,0:1,1,1:320:9,6";
  line "light=point:-4,-5,4:1,1,1:35:0.1";
  List.iter (fun (name, mat, r, g, b, bone) ->
    match bone with
    | None -> line "part=%s:%s.glb:%s:%.4g,%.4g,%.4g" name name mat r g b
    | Some bn ->
        line "part=%s:%s.glb:%s:%.4g,%.4g,%.4g:%s" name name mat r g b bn)
    (List.rev !parts);
  close_out oc;
  Printf.printf "showcase_stepping: %d parts + humanoc written\n"
    (List.length !parts)
