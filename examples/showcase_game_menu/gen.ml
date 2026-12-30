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
   Parts are GLB via tools/glb.ml, gitignored.
   EXCLUDED (registered): all Bevy UI nodes/buttons/radio
   buttons/text/icons, splash/game screens' text.
   BLOCKED: state machine, button interaction, settings
   resources, AppExit -- no UI/input runtime offline. *)
#use "../../tools/glb.ml";;

let dir = Filename.dirname Sys.argv.(0)
let pi = 4.0 *. atan 1.0

type vec = float * float * float
type mesh = { mutable verts : (vec * vec) list;
              mutable tris : (int * int * int) list;
              mutable n : int }

let new_mesh () = { verts = []; tris = []; n = 0 }
let vert m p nrm =
  let i = m.n in m.n <- i + 1; m.verts <- (p, nrm) :: m.verts; i
let tri m a b c = m.tris <- (a, b, c) :: m.tris
let quad m a b c d = tri m a b c; tri m a c d
let write_mesh file m =
  Glb.write (Filename.concat dir file)
    (List.rev m.verts) (List.rev m.tris)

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
    match ids with [ a; b; c; d ] -> quad m a b c d | _ -> ()) faces

let add_ellipsoid m (cx, cy, cz) (rx, ry, rz) =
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
  done

let add_cylinder m (cx, cy, cz) r h =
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
  done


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
  part "title_bar" "matte" (0.9, 0.9, 0.9) (Some "menu");
  let button_z = [ 0.55; -0.55; -1.65 ] in
  List.iteri (fun k z ->
    let b = new_mesh () in
    add_box b (0., -0.22, z) (2.6, 0.22, 0.72);
    let name = Printf.sprintf "button_%d" k in
    write_mesh (name ^ ".glb") b;
    let color =
      if k = 0 then (0.35, 0.75, 0.35) else (0.15, 0.15, 0.15) in
    part name "plastic" color (Some "menu");
    let icon = new_mesh () in
    add_box icon (-1.0, -0.36, z) (0.4, 0.1, 0.4);
    let iname = Printf.sprintf "button_icon_%d" k in
    write_mesh (iname ^ ".glb") icon;
    part iname "ceramic" (0.9, 0.9, 0.9) (Some "menu")) button_z;
  let logo = new_mesh () in
  add_ellipsoid logo (0., -0.1, 3.15) (0.62, 0.16, 0.62);
  write_mesh "splash_logo.glb" logo;
  part "splash_logo" "plastic" (0.07, 0.08, 0.13) (Some "menu");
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
  line "background=0.05,0.05,0.07";
  line "bone=menu:-:0,0,-2.8:0,0,2.8";
  line "clip=menu";
  line "clipdecl=menu:5";
  line "clippose=menu:menu:0,0,-8:0,0,8";
  line "camera=0,-10.5,0.8:0,0,0.3:45";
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
