(* Bevy examples/math/bounding_2d.rs (MIT/Apache upstream)
   -> GLB parts + math_bounding_2d.humanoc.
   EXCLUDED: this is a 2D example (Camera2d + gizmos), so per
   AGENTS.md it is registered as excluded and no 5 s video is
   required; the visualisation below only records the
   semantics in 3D form (1 unit = 50px, shapes extruded thin
   on a vertical panel) and is renderable if asked.
   Upstream semantics: bounding-volume intersection tests.
   Six shapes on a grid (OFFSET_X 125, OFFSET_Y 75), each with
   a DesiredVolume (Aabb or Circle) recomputed from the shape
   via Bounded2d (aabb_2d / bounding_circle) whenever the
   transform changes; five of them Spin (rotation += dt/5
   about Z). Shapes: Circle r45 Aabb at (-125,75); Rectangle
   80x80 Spin Circle at (0,75); Triangle2d (-40,-40),(-20,40),
   (40,50) Spin Aabb at (125,75); Segment2d direction (1,0.3)
   length 90 Spin Circle at (-125,-75); Capsule2d r25
   half-length 50 Spin Aabb at (0,-75); RegularPolygon r50
   6 sides Spin Circle at (125,-75). Shapes drawn GRAY,
   volumes AQUA when intersecting else ORANGE_RED. Test state
   (Space cycles, default RayCast): AabbSweep (Aabb2d half 50
   moving on a Lissajous path, YELLOW), CircleSweep
   (BoundingCircle r50 same path), RayCast (ray from radius
   250 orbiting, max dist 150+|sin|*500, WHITE ray, FUCHSIA
   origin, LIME hit point), AabbCast (Aabb2d half 15 cast,
   LIME rect at hit; only vs Aabb volumes), CircleCast
   (BoundingCircle r15 cast, LIME circle at hit; only vs
   Circle volumes). UI text lists the tests.
   Humanoc form: gen.ml computes each volume with the same
   Bounded2d formulas at rotation 0 (t=0): AABB frames /
   bounding-circle rings in ORANGE_RED, gray shape extrusions,
   YELLOW sweep circle + WHITE ray with FUCHSIA origin and
   LIME hit marker for the default RayCast test.
   BLOCKED / excluded (registered, not faked):
   - 2D excluded per AGENTS.md: Camera2d/gizmos/UI text not
     copied; no video required for this example.
   - Spin, Space test cycling, per-frame intersection tests
     and volume recomputation: no runtime surface; volumes
     computed once at t=0 by gen.ml, one test state shown.
   Parts are GLB (AGENTS.md default, not OBJ) via
   tools/glb.ml; run cwd=this dir:
   (cd examples/math_bounding_2d && ocaml gen.ml)
   Generated .glb are gitignored, regenerated every render. *)
#use "../../tools/glb.ml";;

let pi = 4.0 *. atan 1.0
let s = 1. /. 50. (* px -> units *)

type v3 = float * float * float

let add (a, b, c) (d, e, f) : v3 = (a +. d, b +. e, c +. f)
let sub (a, b, c) (d, e, f) : v3 = (a -. d, b -. e, c -. f)
let scale k (a, b, c) : v3 = (k *. a, k *. b, k *. c)
let dot (a, b, c) (d, e, f) = a *. d +. b *. e +. c *. f
let cross (a, b, c) (d, e, f) : v3 =
  (b *. f -. c *. e, c *. d -. a *. f, a *. e -. b *. d)
let len v = sqrt (dot v v)
let norm v =
  let l = len v in
  if l < 1e-12 then failwith "degenerate vector" else scale (1. /. l) v
(* 2D panel point (px) -> bob (x, depth, z) *)
let panel depth (x, y) : v3 = (x *. s, depth, y *. s)

type mesh = { mutable verts : (v3 * v3) list;
              mutable tris : (int * int * int) list; mutable n : int }

let new_mesh () = { verts = []; tris = []; n = 0 }
let vert m p n =
  m.verts <- (p, n) :: m.verts; m.n <- m.n + 1; m.n - 1
let tri m a b c = m.tris <- (a, b, c) :: m.tris
let quad m a b c d = tri m a b c; tri m a c d

let write_mesh name m =
  let vs = Array.of_list (List.rev m.verts) in
  let vol = List.fold_left (fun acc (a, b, c) ->
    let (ax, ay, az) = fst vs.(a) and (bx, by, bz) = fst vs.(b)
    and (cx, cy, cz) = fst vs.(c) in
    acc +. (ax *. (by *. cz -. bz *. cy)
            -. ay *. (bx *. cz -. bz *. cx)
            +. az *. (bx *. cy -. by *. cx)) /. 6.) 0. m.tris in
  let tris = if vol < 0. then List.map (fun (a, b, c) -> (a, c, b)) m.tris
             else m.tris in
  Glb.write (name ^ ".glb") (Array.to_list vs) tris

let tube pts radius segs closed =
  let m = new_mesh () in
  let pts = Array.of_list pts in
  let np = Array.length pts in
  let tangent i =
    let a = if closed then pts.((i - 1 + np) mod np)
            else pts.(max 0 (i - 1)) in
    let b = if closed then pts.((i + 1) mod np)
            else pts.(min (np - 1) (i + 1)) in
    if len (sub b a) < 1e-9 then (1., 0., 0.) else norm (sub b a) in
  let t0 = tangent 0 in
  let seed = if abs_float (dot t0 (0., 1., 0.)) > 0.9
             then (1., 0., 0.) else (0., 1., 0.) in
  let normal = ref (norm (sub seed (scale (dot seed t0) t0))) in
  let rings = Array.init np (fun i ->
    let t = tangent i in
    let n = sub !normal (scale (dot !normal t) t) in
    if len n > 1e-9 then normal := norm n;
    let b = cross t !normal in
    Array.init segs (fun j ->
      let a = 2. *. pi *. float j /. float segs in
      let dir = add (scale (cos a) !normal) (scale (sin a) b) in
      vert m (add pts.(i) (scale radius dir)) dir)) in
  let last = if closed then np - 1 else np - 2 in
  for i = 0 to last do
    let i1 = (i + 1) mod np in
    for j = 0 to segs - 1 do
      let j1 = (j + 1) mod segs in
      quad m rings.(i).(j) rings.(i).(j1) rings.(i1).(j1) rings.(i1).(j)
    done
  done;
  if not closed then begin
    let cap i flip =
      let t = tangent i in
      let c = vert m pts.(i) (scale flip t) in
      for j = 0 to segs - 1 do
        let j1 = (j + 1) mod segs in
        if flip < 0. then tri m c rings.(i).(j1) rings.(i).(j)
        else tri m c rings.(i).(j) rings.(i).(j1)
      done in
    cap 0 (-1.); cap (np - 1) 1.
  end;
  m

(* thin prism of a CCW 2D polygon (px) on the panel *)
let prism poly depth thickness =
  let m = new_mesh () in
  let area2 = List.fold_left2 (fun acc (x1, y1) (x2, y2) ->
    acc +. (x1 *. y2 -. x2 *. y1)) 0. poly
    (List.tl poly @ [ List.hd poly ]) in
  let poly = if area2 < 0. then List.rev poly else poly in
  let n = List.length poly in
  let (cx, cy) = List.fold_left (fun (ax, ay) (x, y) ->
    (ax +. x /. float n, ay +. y /. float n)) (0., 0.) poly in
  let front = List.map (fun p ->
    vert m (panel (depth -. thickness /. 2.) p) (0., -1., 0.)) poly in
  let back = List.map (fun p ->
    vert m (panel (depth +. thickness /. 2.) p) (0., 1., 0.)) poly in
  let cf = vert m (panel (depth -. thickness /. 2.) (cx, cy)) (0., -1., 0.) in
  let cb = vert m (panel (depth +. thickness /. 2.) (cx, cy)) (0., 1., 0.) in
  let fa = Array.of_list front and ba = Array.of_list back in
  for i = 0 to n - 1 do
    let i1 = (i + 1) mod n in
    tri m cf fa.(i1) fa.(i);
    tri m cb ba.(i) ba.(i1);
    quad m fa.(i) fa.(i1) ba.(i1) ba.(i)
  done;
  m

let circle_poly (cx, cy) r segs =
  List.init segs (fun i ->
    let a = 2. *. pi *. float i /. float segs in
    (cx +. r *. cos a, cy +. r *. sin a))

let parts : string list ref = ref []
let part name mat colour =
  parts := Printf.sprintf "part=%s:%s.glb:%s:%s" name name mat colour
           :: !parts
let box_part name centre size mat colour =
  Glb.write_box (name ^ ".glb") centre size 0.0; part name mat colour
let mesh_part name m mat colour =
  write_mesh name m; part name mat colour

let header = {|# Bevy examples/math/bounding_2d.rs (MIT/Apache upstream),
# humanoc form: EXCLUDED 2D example (Camera2d + gizmos),
# registered per AGENTS.md, no 5 s video required. Semantics
# recorded as thin extrusions on a panel (1 unit = 50px):
# Circle r45/Aabb, Rectangle 80x80/Circle, Triangle2d/Aabb,
# Segment2d len90/Circle, Capsule2d r25 hl50/Aabb,
# RegularPolygon r50 6/Circle at (+/-125,0) x (+/-75) grid;
# GRAY shapes, ORANGE_RED volumes (AQUA = intersecting),
# YELLOW sweep circle, WHITE ray + FUCHSIA origin + LIME hit
# (default RayCast test). Volumes computed by gen.ml with
# Bounded2d formulas at rotation 0.
# BLOCKED / excluded (registered, not faked):
# - 2D excluded: Camera2d/gizmos/UI text not copied.
# - Spin (dt/5), Space cycling AabbSweep/CircleSweep/RayCast/
#   AabbCast/CircleCast, per-frame intersection tests and
#   volume recomputation: no runtime surface.
# Regenerate: (cd examples/math_bounding_2d && ocaml gen.ml)
# (Renderable if asked, not required:)
#   ocaml tools/humanoc.ml render --project examples/math_bounding_2d/math_bounding_2d.humanoc \
#     --out build/examples/math_bounding_2d --fast --size 854x480 \
#     --frames 150 --fps 30 --render math_bounding_2d.gif
schema=humanoc-project/1
character_id=705
topology=bevy-math-bounding-2d/1
params_hash=math_bounding_2d
rig=none
ground=false
background=0.08,0.09,0.11:0.6
camera=0,-11,0.6:0,0,0:42
light=area:0,-7,5:0,0,0:1,1,1:900:12,7
light=point:4,-4,6:1,1,1:500:0
|}

let gray = "0.5,0.5,0.5" (* css GRAY *)
let orange_red = "1.0,0.27,0.0" (* css ORANGE_RED *)

let aabb_frame name (cx, cy) (hx, hy) =
  let pts = [ (cx -. hx, cy -. hy); (cx +. hx, cy -. hy);
              (cx +. hx, cy +. hy); (cx -. hx, cy +. hy) ] in
  mesh_part name (tube (List.map (panel (-0.16)) pts) 0.035 8 true)
    "neon" orange_red

let circle_ring name centre r =
  mesh_part name
    (tube (List.map (panel (-0.16)) (circle_poly centre r 48)) 0.035 8 true)
    "neon" orange_red

let () =
  box_part "base" (0., 0.45, -2.75) (8.6, 1.6, 0.3)
    "matte" "0.16,0.17,0.20";
  box_part "panel" (0., 0.35, 0.) (8.2, 0.25, 5.2)
    "matte" "0.13,0.14,0.17";
  (* Circle r45 at (-125,75), DesiredVolume::Aabb: half (45,45) *)
  mesh_part "shape_circle"
    (prism (circle_poly (-125., 75.) 45. 40) 0. 0.18) "matte" gray;
  aabb_frame "volume_circle_aabb" (-125., 75.) (45., 45.);
  (* Rectangle 80x80 at (0,75), Spin, Circle: r = 40*sqrt2 *)
  mesh_part "shape_rectangle"
    (prism [ (-40., 35.); (40., 35.); (40., 115.); (-40., 115.) ]
       0. 0.18) "matte" gray;
  circle_ring "volume_rectangle_circle" (0., 75.) (40. *. sqrt 2.);
  (* Triangle2d at (125,75), Spin, Aabb: min/max of vertices *)
  let tri_pts = [ (85., 35.); (105., 115.); (165., 125.) ] in
  mesh_part "shape_triangle" (prism tri_pts 0. 0.18) "matte" gray;
  aabb_frame "volume_triangle_aabb" (125., 80.) (40., 45.);
  (* Segment2d dir (1,0.3) len 90 at (-125,-75), Spin, Circle r45 *)
  let d = norm (1., 0.3, 0.) in
  let (dx, dy, _) = scale 45. d in
  mesh_part "shape_segment"
    (tube [ panel 0. (-125. -. dx, -75. -. dy);
            panel 0. (-125. +. dx, -75. +. dy) ] 0.05 10 false)
    "matte" gray;
  circle_ring "volume_segment_circle" (-125., -75.) 45.;
  (* Capsule2d r25 half-length 50 at (0,-75), Spin, Aabb
     half (25, 75) *)
  let capsule =
    let arc cy a0 =
      List.init 17 (fun i ->
        let a = a0 +. pi *. float i /. 16. in
        (25. *. cos a, cy +. 25. *. sin a)) in
    arc (-25.) 0. @ arc (-125.) pi in
  mesh_part "shape_capsule" (prism capsule 0. 0.18) "matte" gray;
  aabb_frame "volume_capsule_aabb" (0., -75.) (25., 75.);
  (* RegularPolygon r50 6 sides at (125,-75), Spin, Circle r50 *)
  let hex = List.init 6 (fun i ->
    let a = 2. *. pi *. float i /. 6. +. pi /. 2. in
    (125. +. 50. *. cos a, -75. +. 50. *. sin a)) in
  mesh_part "shape_polygon" (prism hex 0. 0.18) "matte" gray;
  circle_ring "volume_polygon_circle" (125., -75.) 50.;
  (* sweep volume (CircleSweep r50 / AabbSweep half 50 share
     the Lissajous centre path): YELLOW circle at centre *)
  mesh_part "sweep_circle"
    (tube (List.map (panel (-0.30)) (circle_poly (0., 0.) 50. 48))
       0.035 8 true) "neon" "1.0,1.0,0.0";
  (* RayCast default: ray from radius 250 at angle 0.8 rad
     toward centre, FUCHSIA origin, LIME hit on sweep area *)
  let ang = 0.8 in
  let origin = (250. *. cos ang, 250. *. sin ang) in
  let hit = (60. *. cos ang, 60. *. sin ang) in
  mesh_part "ray"
    (tube [ panel (-0.30) origin; panel (-0.30) hit ] 0.03 8 false)
    "neon" "1.0,1.0,1.0";
  mesh_part "ray_origin"
    (prism (circle_poly origin 7. 20) (-0.30) 0.14) "neon" "1.0,0.0,1.0";
  mesh_part "ray_hit"
    (prism (circle_poly hit 7. 20) (-0.30) 0.14) "neon" "0.0,1.0,0.0";
  let oc = open_out "math_bounding_2d.humanoc" in
  output_string oc header;
  List.iter (fun l -> output_string oc (l ^ "\n")) (List.rev !parts);
  close_out oc;
  Printf.printf "math_bounding_2d: %d glb parts written (2D excluded)\n"
    (List.length !parts)
