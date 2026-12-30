(* Bevy examples/math/cubic_splines.rs (MIT/Apache upstream)
   -> GLB parts + math_cubic_splines.humanoc.
   Upstream semantics: cubic Bezier curve construction modes
   drawn with gizmos on Camera2d. Default control points
   (-500,-200), (-250,250), (250,250), (500,-200) with
   tangents (0,200), (200,0), (0,-200), (-200,0). SplineMode
   (S cycles, default Hermite): Hermite = CubicHermite(points,
   tangents), Cardinal = CubicCardinalSpline::new_catmull_rom
   (points), B = CubicBSpline(points). CyclingMode (C
   toggles, default NotCyclic): to_curve() vs
   to_curve_cyclic(). Curve drawn WHITE linestrip at
   resolution 100*segments; control points GREEN circles r10;
   in Hermite mode tangent arrows RED. Mouse click-drag adds
   a control point + tangent (preview circle/arrow in
   srgb(0,1,0.7)/(1,0,0.7)), R removes the last point. UI
   text: instructions + "Spline: <mode>" + cycling mode.
   Humanoc form: gen.ml evaluates the same three spline
   constructions on the default points (1 unit = 250px,
   vertical panel): Hermite WHITE at depth 0 (upstream
   default), Cardinal cyan and B-spline magenta offset in
   depth (upstream shows one mode at a time), cyclic Hermite
   YELLOW behind; GREEN control-point spheres, RED tangent
   arrows. Hermite uses the exact cubic Hermite basis;
   Cardinal is Catmull-Rom (tension 0.5, duplicated
   endpoints); B-spline is the uniform cubic B-spline basis
   over sliding control-point windows (does not interpolate
   endpoints, as upstream).
   BLOCKED / approximation (registered, not faked):
   - Camera2d/gizmos/UI text: 2D/UI excluded per AGENTS.md;
     curves shown as 3D tubes on a panel.
   - Mouse editing, R/S/C keys, mode text: no input surface;
     all modes shown at once, depth-offset.
   - Cardinal endpoint tangent convention and B-spline
     segment trimming approximated (duplicated endpoints /
     sliding windows) vs bevy_math internals.
   Parts are GLB (AGENTS.md default, not OBJ) via
   hb_geometry primitives via tools/hb_geometry.ml (hb_cli geometry); run cwd=this dir:
   (cd examples/math_cubic_splines && ocaml gen.ml)
   Generated .glb are gitignored, regenerated every render. *)
#use "../../tools/hb_geometry.ml";;

let pi = 4.0 *. atan 1.0
type v3 = float * float * float
let add (a, b, c) (d, e, f) : v3 = (a +. d, b +. e, c +. f)
let sub (a, b, c) (d, e, f) : v3 = (a -. d, b -. e, c -. f)
let scale k (a, b, c) : v3 = (k *. a, k *. b, k *. c)
let dot (a, b, c) (d, e, f) = a *. d +. b *. e +. c *. f
let cross (a, b, c) (d, e, f) : v3 =
  (b *. f -. c *. e, c *. d -. a *. f, a *. e -. b *. d)
let len v = sqrt (dot v v)
let norm v = scale (1. /. len v) v
let bob (x, y, z) : v3 = (x, -.z, y)

(* A part geometry is a writer: file name -> GLB via
   hb_geometry primitives (hb_cli geometry). *)
type writer = string -> unit

let fmt f = Printf.sprintf "%.9g" f
let tube_writer pts radii segs closed : writer =
  let pts = if closed then pts @ [ List.hd pts ] else pts in
  let radii =
    if closed then radii @ [ List.hd radii ] else radii in
  let points =
    String.concat "|"
      (List.map
         (fun p ->
            let (x, y, z) = Hb_geometry.to_bevy p in
            fmt x ^ ":" ^ fmt y ^ ":" ^ fmt z)
         pts) in
  let radii_s = String.concat "|" (List.map fmt radii) in
  fun out ->
    Hb_geometry.geometry "tube-round" out
      (Some
         (Printf.sprintf "points=%s,radii=%s,resolution=%d"
            points radii_s segs))
      (0., 0., 0.) []
let tube pts radius segs closed =
  tube_writer pts (List.map (fun _ -> radius) pts) segs closed
let lathe (cx, cy, cz) profile segs : writer =
  fun out ->
    Hb_geometry.lathe_scene out (cx, cy)
      (List.map (fun (r, h) -> (r, cz +. h)) profile) segs
let sphere centre r : writer =
  fun out -> Hb_geometry.sphere_scene out centre r 20 14

let parts : string list ref = ref []
let part name mat colour =
  parts := Printf.sprintf "part=%s:%s.glb:%s:%s" name name mat colour
           :: !parts
let box_part name centre size mat colour =
  Hb_geometry.box_scene (name ^ ".glb") centre size 0.0;
  part name mat colour
let mesh_part name (w : writer) mat colour =
  w (name ^ ".glb"); part name mat colour


let s = 1. /. 250.
let panel depth (x, y) : v3 = (x *. s, depth, y *. s)
(* cubic tube call sites pass per-point radii *)
let tube pts radii segs closed = tube_writer pts radii segs closed

let header = {|# Bevy examples/math/cubic_splines.rs (MIT/Apache upstream),
# humanoc form: default control points (-500,-200),(-250,250),
# (250,250),(500,-200) + tangents (0,200),(200,0),(0,-200),
# (-200,0), 1 unit = 250px panel. Hermite WHITE (upstream
# default mode), Cardinal/Catmull-Rom cyan, B-spline magenta,
# cyclic Hermite YELLOW behind; GREEN control points, RED
# tangent arrows (Hermite mode upstream). gen.ml evaluates
# the spline bases on the default points.
# BLOCKED / approximation (registered, not faked):
# - Camera2d/gizmos/UI text: 2D/UI excluded; 3D tubes instead.
# - Mouse add-point editing, R/S/C keys: no input surface;
#   all modes shown at once depth-offset (upstream one at a
#   time).
# - Cardinal endpoint tangents / B-spline trimming
#   approximated vs bevy_math internals.
# Regenerate: (cd examples/math_cubic_splines && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/math_cubic_splines/math_cubic_splines.humanoc \
#     --out build/examples/math_cubic_splines --fast --size 854x480 \
#     --frames 150 --fps 30 --render math_cubic_splines.gif
schema=humanoc-project/1
character_id=706
topology=bevy-math-cubic-splines/1
params_hash=math_cubic_splines
rig=none
ground=false
background=0.08,0.09,0.11:0.6
camera=0,-7.5,0.9:0,0,0.1:42
light=area:0,-6,4:0,0,0:1,1,1:800:10,6
light=point:3,-3,5:1,1,1:400:0
|}

let points : v2 list =
  [ (-500., -200.); (-250., 250.); (250., 250.); (500., -200.) ]
let tangents : v2 list =
  [ (0., 200.); (200., 0.); (0., -200.); (-200., 0.) ]

let add2 (a, b) (c, d) : v2 = (a +. c, b +. d)
let sub2 (a, b) (c, d) : v2 = (a -. c, b -. d)
let scale2 k (a, b) : v2 = (k *. a, k *. b)

(* cubic Hermite segment p0,m0 -> p1,m1 *)
let hermite_seg p0 m0 p1 m1 t : v2 =
  let t2 = t *. t and t3 = t *. t *. t in
  let h00 = 2. *. t3 -. 3. *. t2 +. 1. in
  let h10 = t3 -. 2. *. t2 +. t in
  let h01 = -2. *. t3 +. 3. *. t2 in
  let h11 = t3 -. t2 in
  add2 (add2 (scale2 h00 p0) (scale2 h10 m0))
       (add2 (scale2 h01 p1) (scale2 h11 m1))

let sample_segments seg_fn nseg per =
  List.concat_map (fun i ->
    List.init per (fun j ->
      seg_fn i (float j /. float per))) (List.init nseg (fun i -> i))
  @ [ seg_fn (nseg - 1) 1. ]

let hermite_curve cyclic =
  let p = Array.of_list points and m = Array.of_list tangents in
  let nseg = if cyclic then 4 else 3 in
  sample_segments (fun i t ->
    hermite_seg p.(i) m.(i) p.((i + 1) mod 4) m.((i + 1) mod 4) t)
    nseg 40

let cardinal_curve () =
  (* Catmull-Rom: tangent_i = 0.5 (p_{i+1} - p_{i-1}),
     duplicated endpoints (registered approximation) *)
  let p = Array.of_list points in
  let tangent i =
    let a = p.(max 0 (i - 1)) and b = p.(min 3 (i + 1)) in
    scale2 0.5 (sub2 b a) in
  sample_segments (fun i t ->
    hermite_seg p.(i) (tangent i) p.(i + 1) (tangent (i + 1)) t) 3 40

let bspline_curve () =
  (* uniform cubic B-spline over sliding windows of 4 *)
  let p = Array.of_list points in
  (* one window only for 4 points; extend with duplicated
     ends to show the full span (registered approximation) *)
  let ext = [| p.(0); p.(0); p.(1); p.(2); p.(3); p.(3) |] in
  let seg_ext i t =
    let t2 = t *. t in
    let t3 = t2 *. t in
    let b0 = (1. -. t) ** 3. /. 6. in
    let b1 = (3. *. t3 -. 6. *. t2 +. 4.) /. 6. in
    let b2 = (-3. *. t3 +. 3. *. t2 +. 3. *. t +. 1.) /. 6. in
    let b3 = t3 /. 6. in
    add2 (add2 (scale2 b0 ext.(i)) (scale2 b1 ext.(i + 1)))
         (add2 (scale2 b2 ext.(i + 2)) (scale2 b3 ext.(i + 3))) in
  sample_segments seg_ext 3 40

let curve_part name depth colour pts closed =
  let pts3 = List.map (panel depth) pts in
  let radii = List.map (fun _ -> 0.022) pts3 in
  mesh_part name (tube pts3 radii 10 closed) "neon" colour

let () =
  box_part "base" (0., 0.5, -1.55) (5.6, 1.8, 0.3)
    "matte" "0.16,0.17,0.20";
  box_part "panel" (0., 0.62, 0.05) (5.2, 0.25, 3.0)
    "matte" "0.13,0.14,0.17";
  curve_part "curve_bspline" 0.38 "0.95,0.35,0.85" (bspline_curve ()) false;
  curve_part "curve_cyclic" 0.20 "1.0,0.85,0.25" (hermite_curve true) true;
  curve_part "curve_cardinal" (-0.20) "0.25,0.85,0.95"
    (cardinal_curve ()) false;
  curve_part "curve_hermite" 0.0 "1.0,1.0,1.0" (hermite_curve false) false;
  List.iteri (fun i p ->
    mesh_part (Printf.sprintf "control_point_%d" i)
      (sphere (panel 0. p) 0.055) "neon" "0.0,1.0,0.0") points;
  List.iteri (fun i (p, t) ->
    let tip = add2 p t in
    let mid = add2 p (scale2 0.82 t) in
    mesh_part (Printf.sprintf "tangent_arrow_%d" i)
      (tube [ panel 0. p; panel 0. mid; panel 0. mid; panel 0. tip ]
         [ 0.018; 0.018; 0.055; 0.004 ] 10 false)
      "neon" "1.0,0.0,0.0") (List.combine points tangents);
  let oc = open_out "math_cubic_splines.humanoc" in
  output_string oc header;
  List.iter (fun l -> output_string oc (l ^ "\n")) (List.rev !parts);
  close_out oc;
  Printf.printf "math_cubic_splines: %d glb parts written\n"
    (List.length !parts)
