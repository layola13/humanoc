(* Bevy examples/showcase/desk_toy.rs semantic copy (MIT/Apache
   upstream): "Bevy logo as a desk toy using transparent windows!
   Now with Googly Eyes!" Upstream constants copied:
   BEVY_LOGO_RADIUS 128, BIRDS_EYES (17,72,r12) (70,41,r10)
   (94,-12,r8) in logo space, pupil_radius = 0.6*radius,
   highlight radius/offset = 0.3*radius, eye outline black
   radius+2 at y-1, sclera white, pupil srgb(0.2,0.2,0.2),
   highlight srgba(1,1,1,0.2), WINDOW_CLEAR_COLOR srgb(0.2,0.2,
   0.2), logo sprite branding/icon.png, instructions Text2d at
   y=-300. humanoc form: logo disc (r=2, /64 scale) extruded to
   a flattened 3D solid with wing/beak prisms (icon.png not
   vendored, parametric approximation), three googly eyes as
   outline/sclera/pupil/highlight solids on the front face,
   pupils on bones swinging (cursor-chasing pupil physics
   approximated). Parts are GLB via tools/glb.ml, gitignored.
   EXCLUDED (registered): transparent/always-on-top window,
   click-through, drag-and-drop, instructions Text2d (UI/2D/
   window).
   BLOCKED: cursor tracking, pupil velocity physics, space/
   right-click window toggling -- no input/window runtime. *)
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


(* prism: convex polygon in xz plane extruded along y *)
let add_prism m pts y0 y1 =
  let mark = piece_begin m in
  (* normalise to CCW in xz so winding/volume are outward *)
  let area =
    let rec go acc = function
      | (x1, z1) :: ((x2, z2) :: _ as rest) ->
          go (acc +. x1 *. z2 -. x2 *. z1) rest
      | [ (x1, z1) ] ->
          let (x2, z2) = List.hd pts in
          acc +. x1 *. z2 -. x2 *. z1
      | [] -> acc in
    go 0. pts in
  let pts = if area < 0. then List.rev pts else pts in
  let n = List.length pts in
  let pa = Array.of_list pts in
  let front = Array.map (fun (x, z) -> (x, y0, z)) pa in
  let back = Array.map (fun (x, z) -> (x, y1, z)) pa in
  let fn = norm (cross (sub front.(1) front.(0)) (sub front.(2) front.(0))) in
  let fids = Array.map (fun p -> vert m p fn) front in
  let bids = Array.map (fun p -> vert m p (scale (-1.) fn)) back in
  for i = 1 to n - 2 do
    tri m fids.(0) fids.(i) fids.(i + 1);
    tri m bids.(0) bids.(i + 1) bids.(i)
  done;
  for i = 0 to n - 1 do
    let j = (i + 1) mod n in
    let sn = norm (cross (sub back.(i) front.(i))
                     (sub front.(j) front.(i))) in
    let a = vert m front.(i) sn and b = vert m back.(i) sn in
    let c = vert m back.(j) sn and d = vert m front.(j) sn in
    quad m a b c d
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
# Bevy examples/showcase/desk_toy.rs (MIT/Apache upstream),
# humanoc form: Bevy logo disc r=2 (BEVY_LOGO_RADIUS 128,
# /64) as a flattened 3D solid, wing/beak prisms, three
# googly eyes at logo-space (17,72,r12) (70,41,r10)
# (94,-12,r8) scaled /64: black outline r+2, white sclera,
# pupil 0.6r srgb 0.2 grey, highlight 0.3r. Pupils swing
# on bones (cursor chase approximated). Clear colour
# srgb(0.2,0.2,0.2) as background. gen.ml writes this
# file; GLB parts generated, gitignored.
# EXCLUDED: transparent/always-on-top window, click-
# through, drag-and-drop, instructions Text2d.
# BLOCKED: cursor tracking, pupil physics, window toggle.
# Regenerate: (cd examples/showcase_desk_toy && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/showcase_desk_toy/showcase_desk_toy.humanoc \
#     --out build/examples/showcase_desk_toy --fast --size 854x480 \
#     --frames 150 --fps 30 --render showcase_desk_toy.gif
|}

let () =
  let s = 1. /. 64. in
  let logo = new_mesh () in
  add_ellipsoid logo (0., 0., 0.) (2., 0.22, 2.);
  write_mesh "logo.glb" logo;
  part "logo" "plastic" (0.07, 0.08, 0.13) (Some "scene");
  let wing = new_mesh () in
  add_prism wing
    [ (-1.5, -0.9); (-0.2, 0.5); (0.9, 0.9); (0.4, -0.2); (-0.6, -1.2) ]
    (-0.3) (-0.2);
  write_mesh "wing.glb" wing;
  part "wing" "plastic" (0.3, 0.42, 0.62) (Some "scene");
  let beak = new_mesh () in
  add_prism beak [ (1.15, -0.55); (2.05, -0.95); (1.2, -1.25) ]
    (-0.3) (-0.18);
  write_mesh "beak.glb" beak;
  part "beak" "plastic" (0.95, 0.55, 0.15) (Some "scene");
  let eyes = [ (17., 72., 12.); (70., 41., 10.); (94., -12., 8.) ] in
  let bones = ref [] in
  List.iteri (fun k (ex, ez, er) ->
    let x = ex *. s and z = ez *. s and r = er *. s in
    let outline = new_mesh () in
    add_ellipsoid outline (x, -0.24, z -. s) (r +. 2. *. s, 0.1, r +. 2. *. s);
    let oname = Printf.sprintf "eye_outline_%d" k in
    write_mesh (oname ^ ".glb") outline;
    part oname "matte" (0.02, 0.02, 0.02) (Some "scene");
    let sclera = new_mesh () in
    add_ellipsoid sclera (x, -0.3, z) (r, 0.12, r);
    let sname = Printf.sprintf "eye_sclera_%d" k in
    write_mesh (sname ^ ".glb") sclera;
    part sname "ceramic" (1., 1., 1.) (Some "scene");
    let pupil = new_mesh () in
    add_ellipsoid pupil (x +. 0.35 *. r, -0.42, z -. 0.2 *. r)
      (0.6 *. r, 0.08, 0.6 *. r);
    add_ellipsoid pupil
      (x +. 0.35 *. r -. 0.3 *. r, -0.5, z -. 0.2 *. r +. 0.3 *. r)
      (0.3 *. r, 0.05, 0.3 *. r);
    let pname = Printf.sprintf "pupil_%d" k in
    write_mesh (pname ^ ".glb") pupil;
    part pname "matte" (0.2, 0.2, 0.2) (Some pname);
    bones := (pname, x, z) :: !bones) eyes;
  let oc = open_out (Filename.concat dir "showcase_desk_toy.humanoc") in
  let line fmt = Printf.fprintf oc (fmt ^^ "\n") in
  output_string oc
    (String.sub project_header 1 (String.length project_header - 1));
  line "schema=humanoc-project/1";
  line "character_id=609";
  line "topology=bevy-showcase-desk-toy/1";
  line "params_hash=showcase_desk_toy";
  line "height=1";
  line "rig=custom";
  line "ground=false";
  line "background=0.2,0.2,0.2";
  line "bone=scene:-:0,0,-1:0,0,0";
  List.iter (fun (name, x, z) ->
    line "bone=%s:scene:%.4g,-0.3,%.4g:%.4g,0.7,%.4g" name x z x z)
    (List.rev !bones);
  line "clip=googly";
  line "clipdecl=googly:5";
  List.iter (fun (name, _, _) ->
    line "clippose=googly:%s:0,-70,0:0,70,0" name) (List.rev !bones);
  line "camera=0.4,-7.5,0.5:0.2,0,0:45";
  line "light=area:0,-6,4:0,0,0:1,1,1:450:6,4";
  line "light=point:3,-4,3:1,1,1:250:0.1";
  List.iter (fun (name, mat, r, g, b, bone) ->
    match bone with
    | None -> line "part=%s:%s.glb:%s:%.4g,%.4g,%.4g" name name mat r g b
    | Some bn ->
        line "part=%s:%s.glb:%s:%.4g,%.4g,%.4g:%s" name name mat r g b bn)
    (List.rev !parts);
  close_out oc;
  Printf.printf "showcase_desk_toy: %d parts + humanoc written\n"
    (List.length !parts)
