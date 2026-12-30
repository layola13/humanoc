(* Bevy examples/showcase/contributors.rs semantic copy
   (MIT/Apache upstream): "Displays each contributor as a bouncy
   bevy-ball!" Upstream constants copied: GRAVITY 9.821*100,
   SPRITE_SIZE 75, SELECTED hsl(0,0.9,0.7) / DESELECTED
   hsla(0,0.3,0.2,0.92) with per-name hue, SELECTED_Z_OFFSET 100,
   SHOWCASE_TIMER_SECS 3, spawn x -400..400 y 0..400, vx dir*500,
   rotation -dir*5, bounce height 0.4..1.0 of (window_h-150),
   sprite branding/icon.png, fallback list ["Carter Anderson",
   "And Many More"] cycled to 1000. humanoc form: 24 bevy-balls
   (spheres d=0.75, /100 scale, arena 12.8x7.2) with seeded
   positions/hues, one selected bright ball in front, each ball
   on a long-arm bone swinging (bounce approximation; no
   translation/gravity surface, all swings share clip phase).
   Parts are GLB via tools/glb.ml, gitignored.
   EXCLUDED (registered): "Contributor showcase" Text UI with
   name/commit count, icon.png sprite texture (2D).
   BLOCKED: git-log contributor list, gravity/collision/selection
   runtime, sprite flip/rotation -- frozen seeded frame. *)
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

let hsl h s l =
  let h = mod_float h 360. /. 60. in
  let c = (1. -. abs_float (2. *. l -. 1.)) *. s in
  let x = c *. (1. -. abs_float (mod_float h 2. -. 1.)) in
  let m = l -. c /. 2. in
  let (r, g, b) =
    if h < 1. then (c, x, 0.) else if h < 2. then (x, c, 0.)
    else if h < 3. then (0., c, x) else if h < 4. then (0., x, c)
    else if h < 5. then (x, 0., c) else (c, 0., x) in
  (r +. m, g +. m, b +. m)

let project_header = {|
# Bevy examples/showcase/contributors.rs (MIT/Apache
# upstream), humanoc form: 24 bouncy bevy-balls d=0.75
# (SPRITE_SIZE 75, /100) in a 12.8x7.2 arena, seeded
# positions, per-ball hue, deselected hsl(h,0.3,0.2), one
# selected hsl(h,0.9,0.7) ball in front (z-offset 100
# upstream). Long-arm bone swings approximate the bounce
# (GRAVITY 982.1 upstream; no translation surface).
# gen.ml writes this file; GLB parts generated, gitignored.
# EXCLUDED: contributor name/commit Text UI, icon sprite.
# BLOCKED: git-log list, gravity/collision/selection
# runtime (3 s showcase timer), sprite flip/rotation.
# Regenerate: (cd examples/showcase_contributors && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/showcase_contributors/showcase_contributors.humanoc \
#     --out build/examples/showcase_contributors --fast --size 854x480 \
#     --frames 150 --fps 30 --render showcase_contributors.gif
|}

let () =
  Random.init 10223163;
  let nballs = 24 in
  let bones = ref [] in
  for k = 0 to nballs - 1 do
    let x = -5.6 +. Random.float 11.2 in
    let z = -2.6 +. Random.float 5.4 in
    let hue = Random.float 360. in
    let selected = k = 0 in
    let y = if selected then -0.7 else Random.float 0.8 -. 0.4 in
    let name = Printf.sprintf "ball_%02d" k in
    let m = new_mesh () in
    add_ellipsoid m (x, y, z) (0.375, 0.375, 0.375);
    (* bevy-ball beak nub so the sphere reads as the logo bird *)
    add_ellipsoid m (x +. 0.34, y -. 0.1, z +. 0.08) (0.16, 0.12, 0.1);
    write_mesh (name ^ ".glb") m;
    let color =
      if selected then hsl hue 0.9 0.7 else hsl hue 0.3 0.2 in
    part name "plastic" color (Some name);
    let amp = 4. +. Random.float 5. in
    let amp = if k mod 2 = 0 then amp else -.amp in
    bones := (name, x, z, amp) :: !bones
  done;
  let oc = open_out (Filename.concat dir
    "showcase_contributors.humanoc") in
  let line fmt = Printf.fprintf oc (fmt ^^ "\n") in
  output_string oc
    (String.sub project_header 1 (String.length project_header - 1));
  line "schema=humanoc-project/1";
  line "character_id=608";
  line "topology=bevy-showcase-contributors/1";
  line "params_hash=showcase_contributors";
  line "height=1";
  line "rig=custom";
  line "ground=false";
  line "background=0.12,0.12,0.16";
  line "bone=scene:-:0,0,-1:0,0,0";
  List.iter (fun (name, x, z, _) ->
    line "bone=%s:scene:%.4g,0,%.4g:%.4g,1,%.4g"
      name (x +. 8.) z (x +. 8.) z) (List.rev !bones);
  line "clip=bounce";
  line "clipdecl=bounce:5";
  List.iter (fun (name, _, _, amp) ->
    line "clippose=bounce:%s:0,%.4g,0:0,%.4g,0" name (-.amp) amp)
    (List.rev !bones);
  line "camera=0,-11.5,0.6:0,0,0.2:45";
  line "light=area:0,-7,5:0,0,0:1,1,1:700:9,5";
  line "light=point:-4,-5,4:1,1,1:400:0.1";
  List.iter (fun (name, mat, r, g, b, bone) ->
    match bone with
    | None -> line "part=%s:%s.glb:%s:%.4g,%.4g,%.4g" name name mat r g b
    | Some bn ->
        line "part=%s:%s.glb:%s:%.4g,%.4g,%.4g:%s" name name mat r g b bn)
    (List.rev !parts);
  close_out oc;
  Printf.printf "showcase_contributors: %d parts + humanoc written\n"
    (List.length !parts)
