(* Bevy examples/showcase/game_menu.rs semantic copy (MIT/Apache
   upstream): "A simple game menu" -- pure Bevy UI. Upstream
   facts copied: GameState Splash(1 s logo) -> Menu -> Game(5 s),
   MenuState Main/Settings/SettingsDisplay/SettingsSound, main
   menu panel BackgroundColor CRIMSON (220,20,60), title "Bevy
   Game Menu UI" 67px TEXT_COLOR srgb(0.9,0.9,0.9), buttons
   New Game/Settings/Quit 200x65 margin 20 with icons
   (right/wrench/exitRight), NORMAL_BUTTON srgb(0.15,0.15,0.15),
   HOVERED (0.25,0.25,0.25), HOVERED_PRESSED (0.25,0.65,0.25),
   PRESSED (0.35,0.75,0.35), settings radio buttons for
   DisplayQuality/Volume. humanoc form: the menu layout extruded
   to 3D slabs (crimson panel, title bar, three buttons, first
   in pressed green, icon squares), splash logo disc above,
   whole panel on a bone yaw-swinging. Text glyphs are NOT
   rendered (UI/text excluded); slabs mark their layout only.
   Parts are GLB via tools/hb_geometry.ml (hb_geometry), gitignored.
   EXCLUDED (registered): all Bevy UI nodes/buttons/radio
   buttons/text/icons, splash/game screens' text.
   BLOCKED: state machine, button interaction, settings
   resources, AppExit -- no UI/input runtime offline. *)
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
  parts := (name, mat, r, g, b, bone) :: !parts

let project_header = {|
# Bevy examples/showcase/game_menu.rs (MIT/Apache upstream),
# humanoc form: pure-UI menu layout extruded to 3D slabs.
# CRIMSON (220,20,60) panel, title bar (text excluded),
# buttons New Game/Settings/Quit 200x65 (2.0x0.65 here),
# NORMAL srgb(0.15,0.15,0.15), first button PRESSED
# srgb(0.35,0.75,0.35), icon squares, splash logo disc
# above. Panel yaw-swings on a bone. gen.ml writes this
# file; GLB parts generated, gitignored.
# EXCLUDED: all UI nodes/buttons/text/icons, splash and
# game screens. BLOCKED: state machine, interaction,
# DisplayQuality/Volume settings, AppExit.
# Regenerate: (cd examples/showcase_game_menu && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/showcase_game_menu/showcase_game_menu.humanoc \
#     --out build/examples/showcase_game_menu --fast --size 854x480 \
#     --frames 150 --fps 30 --render showcase_game_menu.gif
|}

let () =
  let panel = new_mesh () in
  add_box panel (0., 0., -0.2) (4.6, 0.25, 5.2);
  write_mesh "panel.glb" panel;
  part "panel" "matte" (0.863, 0.078, 0.235) (Some "menu");
  let title = new_mesh () in
  add_box title (0., -0.2, 1.55) (3.6, 0.18, 0.62);
  write_mesh "title_bar.glb" title;
  part "title_bar" "matte" (0.863, 0.078, 0.235) (Some "menu");
  let button_z = [ 0.55; -0.55; -1.65 ] in
  List.iteri (fun k z ->
    let b = new_mesh () in
    add_box b (0., -0.22, z) (2.6, 0.22, 0.72);
    let name = Printf.sprintf "button_%d" k in
    write_mesh (name ^ ".glb") b;
    let color =
      if k = 0 then (0.35, 0.75, 0.35) else (0.15, 0.15, 0.15) in
    part name "matte" color (Some "menu");
    let icon = new_mesh () in
    add_box icon (-1.0, -0.36, z) (0.4, 0.1, 0.4);
    let iname = Printf.sprintf "button_icon_%d" k in
    write_mesh (iname ^ ".glb") icon;
    part iname "ceramic" (0.9, 0.9, 0.9) (Some "menu")) button_z;
  let logo = new_mesh () in
  add_ellipsoid logo (0., -0.1, 3.15) (0.62, 0.16, 0.62);
  write_mesh "splash_logo.glb" logo;
  part "splash_logo" "matte" (0.07, 0.08, 0.13) (Some "menu");
  let label name mat (r, g, b) bone (x, y, z) s str =
    let before = Stroke_scene.count () in
    Stroke_scene.text name (x, y, z) (s, 0., 0.) (0., 0., s)
      (s *. 0.16) str;
    for i = before + 1 to Stroke_scene.count () do
      part (Printf.sprintf "%s_%d" name i) mat (r, g, b) bone
    done in
  label "lbl" "matte" (0.9, 0.9, 0.9) (Some "menu")
    (-1.03, -0.42, 1.32) 0.42 "BEVY";
  label "lbl" "matte" (0.9, 0.9, 0.9) (Some "menu")
    (-0.75, -0.42, 0.45) 0.2 "NEW GAME";
  label "lbl" "matte" (0.9, 0.9, 0.9) (Some "menu")
    (-0.75, -0.42, -0.65) 0.2 "SETTINGS";
  label "lbl" "matte" (0.9, 0.9, 0.9) (Some "menu")
    (-0.2, -0.42, -1.75) 0.2 "QUIT";
  let oc = open_out (Filename.concat dir "showcase_game_menu.humanoc") in
  let line fmt = Printf.fprintf oc (fmt ^^ "\n") in
  output_string oc
    (String.sub project_header 1 (String.length project_header - 1));
  line "schema=humanoc-project/1";
  line "character_id=610";
  line "topology=bevy-showcase-game-menu/1";
  line "params_hash=showcase_game_menu";
  line "height=1";
  line "rig=custom";
  line "ground=false";
  line "background=0.02,0.02,0.02";
  line "bone=menu:-:0,0,-2.8:0,0,2.8";
  line "clip=menu";
  line "clipdecl=menu:5";
  line "clippose=menu:menu:0,0,-8:0,0,8";
  line "camera=0,-7.6,0.5:0,0,0.3:45";
  line "light=area:0,-7,5:0,0,0:1,1,1:650:7,5";
  line "light=point:-4,-5,4:1,1,1:300:0.1";
  List.iter (fun (name, mat, r, g, b, bone) ->
    match bone with
    | None -> line "part=%s:%s.glb:%s:%.4g,%.4g,%.4g" name name mat r g b
    | Some bn ->
        line "part=%s:%s.glb:%s:%.4g,%.4g,%.4g:%s" name name mat r g b bn)
    (List.rev !parts);
  close_out oc;
  Printf.printf "showcase_game_menu: %d parts + humanoc written\n"
    (List.length !parts)
