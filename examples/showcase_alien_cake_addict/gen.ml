(* Bevy examples/showcase/alien_cake_addict.rs semantic copy
   (MIT/Apache upstream): "Eat the cakes. Eat them all." 3D game.
   Upstream constants copied: board 14 (i) x 21 (j), tile height
   rng -0.1..0.1, player starts (7,10), move cooldown 0.3 s,
   bonus cake every 5 s at a random cell, score +2 eat / -3
   missed, game over at score <= -5, cake rotate_y 1 rad/s with
   scale pulse 1+|score/10*sin t|, camera Bevy (-7,14,10) looking
   at reset focus (7,0,10), point light Bevy (4,10,4) intensity
   2000000 range 30 shadows, cake child point light yellow
   (1,1,0) intensity 500000 range 10 at +2 y. Assets upstream are
   models/AlienCake/{tile,alien,cakeBirthday}.glb.
   humanoc form: board recentred (bob x = bevy x-6.5, bob y =
   bevy z-10, bob z = bevy y), 294 tiles merged into two checker
   GLB meshes with deterministic seeded heights (same -0.1..0.1
   range), alien and birthday cake rebuilt parametrically as GLB
   parts (upstream glTF models are not in this repo), alien bone
   swings yaw (facing turns), cake bone swings spin (rotate_bonus
   approximated: swing there-and-back, no continuous rotation or
   scale pulse surface). Parts are GLB via tools/glb.ml;
   generated .glb are gitignored. Run with cwd = this directory.
   BLOCKED / excluded (registered, not faked):
   - Scoreboard Text UI ("Sugar Rush: N", srgb 0.5,0.5,1) and
     game-over text: UI/text excluded per AGENTS.md.
   - Keyboard movement, cake spawn/eat/score state machine,
     camera focus lerp: no input/ECS runtime offline; one frozen
     mid-game frame (player centre, cake at cell 10,14) with
     bone-swing motion only.
   - Upstream tile/alien/cake glTF models: not vendored; shapes
     and colours are parametric approximations. *)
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
# Bevy examples/showcase/alien_cake_addict.rs (MIT/Apache
# upstream), humanoc form: 14x21 tile board, seeded tile
# heights -0.1..0.1, alien at player cell (7,10), birthday
# cake at cell (10,14) with yellow point light above it,
# camera Bevy (-7,14,10)->focus (7,0,10) mapped to bob
# z-up recentred, point light Bevy (4,10,4). Alien yaw and
# cake spin are bone swings (rotate_bonus 1 rad/s upstream;
# swing reverses, scale pulse has no surface). gen.ml
# writes this file; parts are GLB, generated, gitignored.
# EXCLUDED: scoreboard/game-over Text UI (UI/text).
# BLOCKED: keyboard movement, spawn/eat/score/game-over
# state machine, camera focus lerp, upstream AlienCake
# glTF models (parametric approximations instead).
# Regenerate: (cd examples/showcase_alien_cake_addict && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/showcase_alien_cake_addict/showcase_alien_cake_addict.humanoc \
#     --out build/examples/showcase_alien_cake_addict --fast --size 854x480 \
#     --frames 150 --fps 30 --render showcase_alien_cake_addict.gif
|}

let () =
  Random.init 19878367;
  (* board: 14 x 21 tiles, checker two merged meshes *)
  let board_a = new_mesh () and board_b = new_mesh () in
  let heights = Array.make_matrix 21 14 0. in
  for j = 0 to 20 do
    for i = 0 to 13 do
      let h = Random.float 0.2 -. 0.1 in
      heights.(j).(i) <- h;
      let m = if (i + j) mod 2 = 0 then board_a else board_b in
      add_box m (float i -. 6.5, float j -. 10., h -. 0.3)
        (0.94, 0.94, 0.4)
    done
  done;
  write_mesh "board_a.glb" board_a;
  write_mesh "board_b.glb" board_b;
  part "board_a" "matte" (0.85, 0.82, 0.70) (Some "scene");
  part "board_b" "matte" (0.45, 0.72, 0.62) (Some "scene");
  (* alien at player cell (7,10) -> bob (0.5, 0) *)
  let ax = 0.5 and ay = 0. in
  let az = heights.(10).(7) -. 0.1 in
  let body = new_mesh () in
  add_ellipsoid body (ax, ay, az +. 0.55) (0.34, 0.28, 0.5);
  add_ellipsoid body (ax, ay, az +. 1.25) (0.42, 0.36, 0.4);
  add_ellipsoid body (ax -. 0.45, ay, az +. 0.6) (0.13, 0.13, 0.34);
  add_ellipsoid body (ax +. 0.45, ay, az +. 0.6) (0.13, 0.13, 0.34);
  add_ellipsoid body (ax -. 0.18, ay, az +. 0.08) (0.16, 0.2, 0.1);
  add_ellipsoid body (ax +. 0.18, ay, az +. 0.08) (0.16, 0.2, 0.1);
  add_ellipsoid body (ax -. 0.22, ay, az +. 1.78) (0.05, 0.05, 0.22);
  add_ellipsoid body (ax +. 0.22, ay, az +. 1.78) (0.05, 0.05, 0.22);
  write_mesh "alien_body.glb" body;
  part "alien_body" "plastic" (0.35, 0.85, 0.45) (Some "alien");
  let tips = new_mesh () in
  add_ellipsoid tips (ax -. 0.22, ay, az +. 2.02) (0.11, 0.11, 0.11);
  add_ellipsoid tips (ax +. 0.22, ay, az +. 2.02) (0.11, 0.11, 0.11);
  write_mesh "alien_tips.glb" tips;
  part "alien_tips" "neon" (0.6, 1.0, 0.5) (Some "alien");
  let eyes = new_mesh () in
  add_ellipsoid eyes (ax -. 0.17, ay -. 0.3, az +. 1.35) (0.13, 0.1, 0.17);
  add_ellipsoid eyes (ax +. 0.17, ay -. 0.3, az +. 1.35) (0.13, 0.1, 0.17);
  write_mesh "alien_eyes.glb" eyes;
  part "alien_eyes" "ceramic" (0.97, 0.97, 0.97) (Some "alien");
  let pupils = new_mesh () in
  add_ellipsoid pupils (ax -. 0.17, ay -. 0.39, az +. 1.35) (0.06, 0.04, 0.09);
  add_ellipsoid pupils (ax +. 0.17, ay -. 0.39, az +. 1.35) (0.06, 0.04, 0.09);
  write_mesh "alien_pupils.glb" pupils;
  part "alien_pupils" "matte" (0.05, 0.05, 0.08) (Some "alien");
  (* birthday cake at cell (10,14) -> bob (3.5, 4) *)
  let kx = 3.5 and ky = 4. in
  let kz = heights.(14).(10) -. 0.1 in
  let cake_low = new_mesh () in
  add_cylinder cake_low (kx, ky, kz +. 0.22) 0.42 0.44;
  write_mesh "cake_low.glb" cake_low;
  part "cake_low" "plastic" (0.95, 0.55, 0.65) (Some "cake");
  let cake_top = new_mesh () in
  add_cylinder cake_top (kx, ky, kz +. 0.58) 0.3 0.3;
  add_cylinder cake_top (kx, ky, kz +. 0.76) 0.31 0.07;
  write_mesh "cake_top.glb" cake_top;
  part "cake_top" "ceramic" (0.98, 0.95, 0.9) (Some "cake");
  let cherries = new_mesh () in
  for k = 0 to 5 do
    let s = 2. *. pi *. float k /. 6. in
    add_ellipsoid cherries
      (kx +. 0.2 *. cos s, ky +. 0.2 *. sin s, kz +. 0.85)
      (0.07, 0.07, 0.07)
  done;
  add_ellipsoid cherries (kx, ky, kz +. 0.88) (0.08, 0.08, 0.08);
  write_mesh "cake_cherries.glb" cherries;
  part "cake_cherries" "plastic" (0.85, 0.1, 0.2) (Some "cake");
  let candle = new_mesh () in
  add_cylinder candle (kx +. 0.12, ky, kz +. 0.95) 0.035 0.3;
  write_mesh "cake_candle.glb" candle;
  part "cake_candle" "neon" (1.0, 0.8, 0.3) (Some "cake");
  (* write project *)
  let oc = open_out (Filename.concat dir
    "showcase_alien_cake_addict.humanoc") in
  let line fmt = Printf.fprintf oc (fmt ^^ "\n") in
  output_string oc
    (String.sub project_header 1 (String.length project_header - 1));
  line "schema=humanoc-project/1";
  line "character_id=606";
  line "topology=bevy-showcase-alien-cake-addict/1";
  line "params_hash=showcase_alien_cake_addict";
  line "height=1";
  line "rig=custom";
  line "ground=false";
  line "background=0.55,0.75,0.9";
  line "bone=scene:-:0,0,-1:0,0,0";
  line "bone=alien:scene:%.4g,%.4g,%.4g:%.4g,%.4g,%.4g"
    ax ay az ax ay (az +. 1.);
  line "bone=cake:scene:%.4g,%.4g,%.4g:%.4g,%.4g,%.4g"
    kx ky kz kx ky (kz +. 1.);
  line "clip=play";
  line "clipdecl=play:5";
  line "clippose=play:alien:0,0,-35:0,0,35";
  line "clippose=play:cake:0,0,0:0,0,180";
  line "camera=-13.5,0,14:0.5,0,0:45";
  line "light=point:-2.5,-6,10:1,1,1:4000:0.1";
  line "light=point:%.4g,%.4g,%.4g:1,1,0:300:0.05" kx ky (kz +. 2.2);
  line "light=area:-6,-8,10:0,0,0:1,1,1:800:8,6";
  List.iter (fun (name, mat, r, g, b, bone) ->
    match bone with
    | None -> line "part=%s:%s.glb:%s:%.4g,%.4g,%.4g" name name mat r g b
    | Some bn ->
        line "part=%s:%s.glb:%s:%.4g,%.4g,%.4g:%s" name name mat r g b bn)
    (List.rev !parts);
  close_out oc;
  Printf.printf "showcase_alien_cake_addict: %d parts + humanoc written\n"
    (List.length !parts)
