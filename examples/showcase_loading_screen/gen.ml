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
   tools/glb.ml, gitignored.
   EXCLUDED (registered): loading-screen UI node/text, prompt
   text, Camera2d overlay.
   BLOCKED: asset loading/pipeline-ready tracking, level
   selection keys, one-level-at-a-time switching (both shown
   for acceptance), fox skeletal animation. *)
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
  part "ground" "matte" (0.35, 0.55, 0.35) (Some "scene");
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
  line "background=0.08,0.09,0.12";
  line "bone=scene:-:0,0,-1:0,0,0";
  line "bone=tail:scene:%.4g,0,0.9:%.4g,0,1.9" (fx +. 0.85) (fx +. 0.85);
  line "bone=helmet:scene:%.4g,0,0.6:%.4g,0,2.3" hx hx;
  line "clip=loading";
  line "clipdecl=loading:5";
  line "clippose=loading:tail:0,0,-22:0,0,22";
  line "clippose=loading:helmet:0,0,-30:0,0,30";
  line "camera=3.4,-8.5,3.4:0,0,0.7:45";
  line "light=sun:-0.55,0.55,-0.62:1,1,1:2.2";
  line "light=area:-3,-7,5:0,0,0.8:1,1,1:500:7,4";
  List.iter (fun (name, mat, r, g, b, bone) ->
    match bone with
    | None -> line "part=%s:%s.glb:%s:%.4g,%.4g,%.4g" name name mat r g b
    | Some bn ->
        line "part=%s:%s.glb:%s:%.4g,%.4g,%.4g:%s" name name mat r g b bn)
    (List.rev !parts);
  close_out oc;
  Printf.printf "showcase_loading_screen: %d parts + humanoc written\n"
    (List.length !parts)
