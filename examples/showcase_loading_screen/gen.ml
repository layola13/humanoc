(* Bevy examples/showcase/loading_screen.rs semantic copy
   (MIT/Apache upstream): loading screen waits for assets +
   pipeline compilation (PipelinesReadyPlugin, confirmation
   frames target 5). Upstream facts copied: prompt Text "Press
   1 or 2 to load a new scene." 42px, loading screen black UI
   node + "Loading..." 67px on Camera2d order 1, level 1 =
   models/animated/Fox.glb, Camera3d (155,155,155) looking at
   (0,40,0), DirectionalLight at (3,3,2) looking at origin
   shadows; level 2 = models/FlightHelmet/FlightHelmet.gltf,
   Camera3d (1,1,1) looking at (0,0.2,0), same light.
   humanoc form: both levels' subjects rebuilt parametrically
   side by side (fox left on a ground disc, flight helmet
   right on a stand) with a loading-bar slab pair below
   (track + fill), fox tail bone wagging, helmet bone slowly
   yaw-swinging; camera follows level-1 direction scaled.
   Upstream glTF models are not vendored. Parts are GLB via
   tools/hb_geometry.ml (hb_geometry), gitignored.
   EXCLUDED (registered): loading-screen UI node/text, prompt
   text, Camera2d overlay.
   BLOCKED: asset loading/pipeline-ready tracking, level
   selection keys, one-level-at-a-time switching (both shown
   for acceptance), fox skeletal animation. *)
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
# Bevy examples/showcase/loading_screen.rs (MIT/Apache
# upstream), humanoc form: level subjects parametric --
# Fox.glb (level 1, camera (155,155,155)->(0,40,0)) left,
# FlightHelmet.gltf (level 2) right, directional light
# (3,3,2)->origin as sun, loading bar track+fill below
# (loading UI/text excluded). Both levels shown side by
# side (upstream switches; registered deviation). Fox
# tail wags, helmet yaw-swings on bones. gen.ml writes
# this file; GLB parts generated, gitignored.
# EXCLUDED: loading-screen UI/text, prompt text.
# BLOCKED: asset/pipeline tracking, level keys, fox rig.
# Regenerate: (cd examples/showcase_loading_screen && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/showcase_loading_screen/showcase_loading_screen.humanoc \
#     --out build/examples/showcase_loading_screen --fast --size 854x480 \
#     --frames 150 --fps 30 --render showcase_loading_screen.gif
|}

let () =
  (* ground disc under fox *)
  let ground = new_mesh () in
  add_cylinder ground (-1.9, 0., -0.06) 1.7 0.12;
  write_mesh "ground.glb" ground;
  part "ground" "matte" (0.25, 0.28, 0.25) (Some "scene");
  (* fox, facing camera-left *)
  let fx = -1.9 in
  let body = new_mesh () in
  add_ellipsoid body (fx, 0., 0.85) (0.95, 0.42, 0.45);
  add_ellipsoid body (fx -. 1.05, 0., 1.25) (0.42, 0.36, 0.4);
  add_ellipsoid body (fx -. 1.45, 0., 1.05) (0.34, 0.2, 0.2);
  List.iter (fun (lx, ly) ->
    add_ellipsoid body (fx +. lx, ly, 0.35) (0.13, 0.13, 0.38))
    [ (-0.65, -0.25); (-0.65, 0.25); (0.65, -0.25); (0.65, 0.25) ];
  write_mesh "fox_body.glb" body;
  part "fox_body" "plastic" (0.9, 0.45, 0.15) (Some "scene");
  let cream = new_mesh () in
  add_ellipsoid cream (fx -. 1.62, 0., 0.98) (0.18, 0.16, 0.14);
  add_ellipsoid cream (fx -. 0.2, -0.3, 0.7) (0.7, 0.2, 0.32);
  List.iter (fun (lx, ly) ->
    add_ellipsoid cream (fx +. lx, ly, 0.08) (0.14, 0.14, 0.1))
    [ (-0.65, -0.25); (-0.65, 0.25); (0.65, -0.25); (0.65, 0.25) ];
  write_mesh "fox_cream.glb" cream;
  part "fox_cream" "matte" (0.97, 0.93, 0.85) (Some "scene");
  let ears = new_mesh () in
  add_ellipsoid ears (fx -. 1.2, -0.22, 1.72) (0.14, 0.1, 0.3);
  add_ellipsoid ears (fx -. 1.2, 0.22, 1.72) (0.14, 0.1, 0.3);
  add_ellipsoid ears (fx -. 1.78, 0., 1.08) (0.09, 0.09, 0.09);
  write_mesh "fox_ears.glb" ears;
  part "fox_ears" "matte" (0.15, 0.1, 0.1) (Some "scene");
  let tail = new_mesh () in
  add_ellipsoid tail (fx +. 1.35, 0., 1.05) (0.55, 0.3, 0.34);
  write_mesh "fox_tail.glb" tail;
  part "fox_tail" "plastic" (0.9, 0.45, 0.15) (Some "tail");
  let tail_tip = new_mesh () in
  add_ellipsoid tail_tip (fx +. 1.85, 0., 1.2) (0.26, 0.24, 0.26);
  write_mesh "fox_tail_tip.glb" tail_tip;
  part "fox_tail_tip" "matte" (0.97, 0.93, 0.85) (Some "tail");
  (* flight helmet on a stand *)
  let hx = 2.1 in
  let stand = new_mesh () in
  add_cylinder stand (hx, 0., 0.35) 0.16 0.7;
  add_cylinder stand (hx, 0., 0.04) 0.55 0.08;
  write_mesh "helmet_stand.glb" stand;
  part "helmet_stand" "steel" (0.5, 0.52, 0.55) (Some "scene");
  let shell = new_mesh () in
  add_ellipsoid shell (hx, 0., 1.45) (0.78, 0.82, 0.85);
  write_mesh "helmet_shell.glb" shell;
  part "helmet_shell" "ceramic" (0.92, 0.92, 0.94) (Some "helmet");
  let visor = new_mesh () in
  add_ellipsoid visor (hx, -0.55, 1.5) (0.58, 0.42, 0.5);
  write_mesh "helmet_visor.glb" visor;
  part "helmet_visor" "glass" (0.15, 0.25, 0.35) (Some "helmet");
  let trim = new_mesh () in
  add_box trim (hx, -0.72, 0.95) (0.7, 0.25, 0.22);
  add_ellipsoid trim (hx -. 0.8, 0., 1.35) (0.16, 0.3, 0.34);
  add_ellipsoid trim (hx +. 0.8, 0., 1.35) (0.16, 0.3, 0.34);
  write_mesh "helmet_trim.glb" trim;
  part "helmet_trim" "plastic" (0.75, 0.2, 0.15) (Some "helmet");
  (* loading bar *)
  let track = new_mesh () in
  add_box track (0., -0.4, -0.75) (5.6, 0.18, 0.34);
  write_mesh "loading_track.glb" track;
  part "loading_track" "matte" (0.25, 0.25, 0.28) (Some "scene");
  let fill = new_mesh () in
  add_box fill (-1.05, -0.52, -0.75) (3.5, 0.1, 0.22);
  write_mesh "loading_fill.glb" fill;
  part "loading_fill" "neon" (0.35, 0.85, 0.45) (Some "scene");
  let label name mat (r, g, b) bone (x, y, z) s str =
    let before = Stroke_scene.count () in
    Stroke_scene.text name (x, y, z) (s, 0., 0.) (0., 0., s)
      (s *. 0.16) str;
    for i = before + 1 to Stroke_scene.count () do
      part (Printf.sprintf "%s_%d" name i) mat (r, g, b) bone
    done in
  label "lbl" "matte" (0.9, 0.9, 0.9) (Some "scene")
    (-1.32, -0.7, -1.55) 0.3 "LOADING";
  let oc = open_out (Filename.concat dir
    "showcase_loading_screen.humanoc") in
  let line fmt = Printf.fprintf oc (fmt ^^ "\n") in
  output_string oc
    (String.sub project_header 1 (String.length project_header - 1));
  line "schema=humanoc-project/1";
  line "character_id=611";
  line "topology=bevy-showcase-loading-screen/1";
  line "params_hash=showcase_loading_screen";
  line "height=1";
  line "rig=custom";
  line "ground=false";
  line "background=0.169,0.173,0.184:1.4";
  line "bone=scene:-:0,0,-1:0,0,0";
  line "bone=tail:scene:%.4g,0,0.9:%.4g,0,1.9" (fx +. 0.85) (fx +. 0.85);
  line "bone=helmet:scene:%.4g,0,0.6:%.4g,0,2.3" hx hx;
  line "clip=loading";
  line "clipdecl=loading:5";
  line "clippose=loading:tail:0,0,-22:0,0,22";
  line "clippose=loading:helmet:0,0,-30:0,0,30";
  line "camera=2.6,-6.8,2.6:0,0,0.7:45";
  line "light=sun:-0.55,0.55,-0.62:1,1,1:10";
  line "light=area:-3,-7,5:0,0,0.8:1,1,1:60:7,4";
  List.iter (fun (name, mat, r, g, b, bone) ->
    match bone with
    | None -> line "part=%s:%s.glb:%s:%.4g,%.4g,%.4g" name name mat r g b
    | Some bn ->
        line "part=%s:%s.glb:%s:%.4g,%.4g,%.4g:%s" name name mat r g b bn)
    (List.rev !parts);
  close_out oc;
  Printf.printf "showcase_loading_screen: %d parts + humanoc written\n"
    (List.length !parts)
