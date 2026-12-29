(* Bevy examples/animation/easing_functions.rs -> GLB
   parts (MIT/Apache upstream). Semantics copied: 42
   EaseFunction plots in a 12-column grid (rows In, Out,
   InOut, Other incl. Linear, Steps(4,End/Start/Both/
   None), Elastic(50)), EXTENT 1172x520 px, PLOT_SIZE 80,
   colour Hsla(col/12*360,0.8,0.75); each plot draws a
   box, the easing curve (100 gizmo samples), a progress
   dot on the curve + right-edge marker + horizontal bar
   at now=((elapsed mod 3.5)-0.5)/2.5 clamped, and a
   Text2d label; UI progress text top-left. Easing
   formulas below are Bevy's (bevy_curve easing.rs).
   Scale 1 unit = 100 px, bob z-up, camera front: plot
   centres x=-5.86+11.72/11*col, z=2.6-5.2/3*row, plot
   size 0.8. Curve/box/bar/dots are ribbon geometry in
   five GLB parts per plot (frame/curve/bar/dot/marker, one watertight piece each for verify), baked at now=0.5.
   BLOCKED / approximation (registered, not faked):
   - Gizmo line rendering + Text2d labels + UI progress
     text: gizmo/text/UI surfaces excluded or absent;
     labels omitted, curve is solid ribbon geometry.
   - Progress-dot animation over the 3.5 s cycle: no
     per-part translation surface; dots/bar baked at
     now=0.5, the 5 s video holds that frame.
   - Frame/bar darker shades of the plot colour: one
     colour per part, whole plot uses the column colour.
   - Camera2d orthographic/unlit: telephoto perspective
     + matte ribbons under frontal area light stand in.
   Parts are GLB via tools/glb.ml; run with cwd = this
   directory; generated .glb parts are gitignored. This
   script also writes easing_functions.humanoc. *)
#use "../../tools/glb.ml";;

let dir = Filename.dirname Sys.argv.(0)
let pi = 4.0 *. atan 1.0

(* Bevy easing formulas (bevy_curve/src/easing.rs) *)
let sq t = t *. t
let cu t = t *. t *. t
let bounce_out t =
  if t < 4. /. 11. then 121. *. sq t /. 16.
  else if t < 8. /. 11. then
    363. /. 40. *. sq t -. 99. /. 10. *. t +. 17. /. 5.
  else if t < 9. /. 10. then
    4356. /. 361. *. sq t -. 35442. /. 1805. *. t
    +. 16061. /. 1805.
  else 54. /. 5. *. sq t -. 513. /. 25. *. t +. 268. /. 25.
let steps n a b t =
  let cur = floor (t *. float n) +. a in
  let size = max 1. (float n +. b) in
  max 0. (min 1. (cur /. size))
let exp_in t = 2. ** (10. *. t -. 9.998590429745329)
               -. 0.000977517106549365
let exp_out t = 1.0009775171065494
                -. 2. ** (-10. *. t -. (9.998590429745329 -. 10.))
let back_c = 1.70158

let functions : (string * (float -> float)) list =
  [ (* In row *)
    ("sine_in", fun t -> 1. -. cos (t *. pi /. 2.));
    ("quadratic_in", sq);
    ("cubic_in", cu);
    ("quartic_in", fun t -> sq (sq t));
    ("quintic_in", fun t -> sq (sq t) *. t);
    ("smooth_step_in", fun t -> (1.5 -. 0.5 *. t) *. sq t);
    ("smoother_step_in",
     fun t -> (2.5 +. (-1.875 +. 0.375 *. t) *. t) *. sq (sq t));
    ("circular_in", fun t -> 1. -. sqrt (1. -. sq t));
    ("exponential_in", exp_in);
    ("elastic_in",
     fun t -> -. (2. ** (10. *. t -. 10.))
              *. sin ((t *. 10. -. 10.75) *. 2. *. pi /. 3.));
    ("back_in", fun t -> (back_c +. 1.) *. cu t -. back_c *. sq t);
    ("bounce_in", fun t -> 1. -. bounce_out (1. -. t));
    (* Out row *)
    ("sine_out", fun t -> sin (t *. pi /. 2.));
    ("quadratic_out", fun t -> 1. -. sq (1. -. t));
    ("cubic_out", fun t -> 1. -. cu (1. -. t));
    ("quartic_out", fun t -> 1. -. sq (sq (1. -. t)));
    ("quintic_out", fun t -> 1. -. sq (sq (1. -. t)) *. (1. -. t));
    ("smooth_step_out", fun t -> (1.5 -. 0.5 *. sq t) *. t);
    ("smoother_step_out",
     fun t -> (1.875 +. ((-1.25 +. 0.375 *. sq t) *. t) *. t) *. t);
    ("circular_out", fun t -> sqrt (1. -. sq (t -. 1.)));
    ("exponential_out", exp_out);
    ("elastic_out",
     fun t -> 2. ** (-10. *. t)
              *. sin ((t *. 10. -. 0.75) *. 2. *. pi /. 3.) +. 1.);
    ("back_out",
     fun t -> 1. +. (back_c +. 1.) *. cu (t -. 1.)
              +. back_c *. sq (t -. 1.));
    ("bounce_out", bounce_out);
    (* InOut row *)
    ("sine_in_out", fun t -> -. (cos (pi *. t) -. 1.) /. 2.);
    ("quadratic_in_out",
     fun t -> if t < 0.5 then 2. *. sq t
              else 1. -. sq (-2. *. t +. 2.) /. 2.);
    ("cubic_in_out",
     fun t -> if t < 0.5 then 4. *. cu t
              else 1. -. cu (-2. *. t +. 2.) /. 2.);
    ("quartic_in_out",
     fun t -> if t < 0.5 then 8. *. sq (sq t)
              else 1. -. sq (sq (-2. *. t +. 2.)) /. 2.);
    ("quintic_in_out",
     fun t -> if t < 0.5 then 16. *. sq (sq t) *. t
              else 1. -. sq (sq (-2. *. t +. 2.))
                   *. (-2. *. t +. 2.) /. 2.);
    ("smooth_step", fun t -> (3. -. 2. *. t) *. sq t);
    ("smoother_step",
     fun t -> (10. +. (-15. +. 6. *. t) *. t) *. cu t);
    ("circular_in_out",
     fun t -> if t < 0.5 then (1. -. sqrt (1. -. sq (2. *. t))) /. 2.
              else (sqrt (1. -. sq (-2. *. t +. 2.)) +. 1.) /. 2.);
    ("exponential_in_out",
     fun t -> if t < 0.5 then
                2. ** (20. *. t -. 10.998590429745329)
                -. 0.000977517106549365 /. 2.
              else 1.0009775171065494 /. 2. +. 0.5
                   -. 2. ** (-20. *. t
                             -. (9.998590429745329 -. 19.)));
    ("elastic_in_out",
     fun t -> let c = 2. *. pi /. 4.5 in
              if t < 0.5 then
                -. (2. ** (20. *. t -. 10.))
                *. sin ((t *. 20. -. 11.125) *. c) /. 2.
              else 2. ** (-20. *. t +. 10.)
                   *. sin ((t *. 20. -. 11.125) *. c) /. 2. +. 1.);
    ("back_in_out",
     fun t -> let c2 = back_c +. 1.525 in
              if t < 0.5 then
                sq (2. *. t) *. ((c2 +. 1.) *. 2. *. t -. c2) /. 2.
              else (sq (2. *. t -. 2.)
                    *. ((c2 +. 1.) *. (2. *. t -. 2.) +. c2)
                    +. 2.) /. 2.);
    ("bounce_in_out",
     fun t -> if t < 0.5 then (1. -. bounce_out (1. -. 2. *. t)) /. 2.
              else (1. +. bounce_out (2. *. t -. 1.)) /. 2.);
    (* Other row *)
    ("linear", fun t -> t);
    ("steps_end", steps 4 0. 0.);
    ("steps_start", steps 4 1. 0.);
    ("steps_both", steps 4 1. 1.);
    ("steps_none", steps 4 0. (-1.));
    ("elastic_50",
     fun t -> 1. -. sq (1. -. t)
              *. (2. *. sin (50. *. t) /. 50. +. cos (50. *. t))) ]

(* Hsla(h,0.8,0.75) -> sRGB *)
let hsl_rgb h =
  let s = 0.8 and l = 0.75 in
  let c = (1. -. abs_float (2. *. l -. 1.)) *. s in
  let x = c *. (1. -. abs_float (mod_float (h /. 60.) 2. -. 1.)) in
  let m = l -. c /. 2. in
  let (r, g, b) =
    if h < 60. then (c, x, 0.) else if h < 120. then (x, c, 0.)
    else if h < 180. then (0., c, x) else if h < 240. then (0., x, c)
    else if h < 300. then (x, 0., c) else (c, 0., x) in
  (r +. m, g +. m, b +. m)

(* Ribbon geometry in the x-z plane, thickness in y.
   Each plot is a few watertight components with no
   coincident edges (verify fail-closes on non-manifold
   joins): the curve is one continuous indexed ribbon,
   the frame one rectangular ring prism, the progress
   bar a prism behind the ribbon, dots prisms in front. *)
type builder = { mutable verts : ((float * float * float)
                                   * (float * float * float)) list;
                 mutable tris : (int * int * int) list;
                 mutable count : int }
let new_builder () = { verts = []; tris = []; count = 0 }
let add_vertex b v =
  let i = b.count in
  b.count <- i + 1;
  b.verts <- v :: b.verts;
  i
let tri b a c d = b.tris <- (a, c, d) :: b.tris
let quad_idx b a c d e = tri b a c d; tri b a d e
let quad b normal p1 p2 p3 p4 =
  let a = add_vertex b (p1, normal) in
  let c = add_vertex b (p2, normal) in
  let d = add_vertex b (p3, normal) in
  let e = add_vertex b (p4, normal) in
  quad_idx b a c d e

(* thick segment prism (x1,z1)->(x2,z2), half-width w,
   y in [yf,yb], with end caps *)
let segment b w yf yb (x1, z1) (x2, z2) =
  let dx = x2 -. x1 and dz = z2 -. z1 in
  let len = sqrt (dx *. dx +. dz *. dz) in
  if len > 1e-9 then begin
    let nx = -.dz /. len *. w and nz = dx /. len *. w in
    quad b (0., -1., 0.)
      (x1 -. nx, yf, z1 -. nz) (x2 -. nx, yf, z2 -. nz)
      (x2 +. nx, yf, z2 +. nz) (x1 +. nx, yf, z1 +. nz);
    quad b (0., 1., 0.)
      (x2 -. nx, yb, z2 -. nz) (x1 -. nx, yb, z1 -. nz)
      (x1 +. nx, yb, z1 +. nz) (x2 +. nx, yb, z2 +. nz);
    quad b (nx /. w, 0., nz /. w)
      (x1 +. nx, yf, z1 +. nz) (x2 +. nx, yf, z2 +. nz)
      (x2 +. nx, yb, z2 +. nz) (x1 +. nx, yb, z1 +. nz);
    quad b (-.nx /. w, 0., -.nz /. w)
      (x2 -. nx, yf, z2 -. nz) (x1 -. nx, yf, z1 -. nz)
      (x1 -. nx, yb, z1 -. nz) (x2 -. nx, yb, z2 -. nz);
    let ux = dx /. len and uz = dz /. len in
    quad b (-.ux, 0., -.uz)
      (x1 -. nx, yf, z1 -. nz) (x1 +. nx, yf, z1 +. nz)
      (x1 +. nx, yb, z1 +. nz) (x1 -. nx, yb, z1 -. nz);
    quad b (ux, 0., uz)
      (x2 +. nx, yf, z2 +. nz) (x2 -. nx, yf, z2 -. nz)
      (x2 -. nx, yb, z2 -. nz) (x2 +. nx, yb, z2 +. nz)
  end

(* continuous ribbon along points, half-width w, y +-0.01;
   shared indexed vertices, caps only at the two ends *)
let ribbon b w points =
  let n = Array.length points in
  let normal_at i =
    let (x0, z0) = points.(max 0 (i - 1)) in
    let (x1, z1) = points.(min (n - 1) (i + 1)) in
    let dx = x1 -. x0 and dz = z1 -. z0 in
    let len = sqrt (dx *. dx +. dz *. dz) in
    if len < 1e-12 then (0., w)
    else (-.dz /. len *. w, dx /. len *. w) in
  (* per point: front-left, front-right, back-left, back-right *)
  let idx = Array.init n (fun i ->
      let (x, z) = points.(i) in
      let (nx, nz) = normal_at i in
      let fl = add_vertex b ((x -. nx, -0.01, z -. nz), (0., -1., 0.)) in
      let fr = add_vertex b ((x +. nx, -0.01, z +. nz), (0., -1., 0.)) in
      let bl = add_vertex b ((x -. nx, 0.01, z -. nz), (0., 1., 0.)) in
      let br = add_vertex b ((x +. nx, 0.01, z +. nz), (0., 1., 0.)) in
      (fl, fr, bl, br)) in
  for i = 0 to n - 2 do
    let (fl0, fr0, bl0, br0) = idx.(i) in
    let (fl1, fr1, bl1, br1) = idx.(i + 1) in
    quad_idx b fl0 fl1 fr1 fr0;   (* front *)
    quad_idx b bl1 bl0 br0 br1;   (* back *)
    quad_idx b fl0 bl0 bl1 fl1;   (* left wall *)
    quad_idx b br0 fr0 fr1 br1    (* right wall *)
  done;
  let (fl0, fr0, bl0, br0) = idx.(0) in
  let (fl1, fr1, bl1, br1) = idx.(n - 1) in
  quad_idx b fl0 fr0 br0 bl0;
  quad_idx b fr1 fl1 bl1 br1

(* rectangular ring prism: frame line at half h, width
   2*d, y +-0.01, one watertight component *)
let frame_ring b cx cz h d =
  let corner half sx sz = (cx +. sx *. half, cz +. sz *. half) in
  let signs = [ (-1., -1.); (1., -1.); (1., 1.); (-1., 1.) ] in
  let ring half y normal =
    List.map (fun (sx, sz) ->
        let (x, z) = corner half sx sz in
        add_vertex b ((x, y, z), normal)) signs in
  let ofr = ring (h +. d) (-0.01) (0., -1., 0.) in
  let ifr = ring (h -. d) (-0.01) (0., -1., 0.) in
  let obk = ring (h +. d) 0.01 (0., 1., 0.) in
  let ibk = ring (h -. d) 0.01 (0., 1., 0.) in
  let nth l i = List.nth l (i mod 4) in
  for i = 0 to 3 do
    quad_idx b (nth ofr i) (nth ofr (i + 1))
      (nth ifr (i + 1)) (nth ifr i);
    quad_idx b (nth obk (i + 1)) (nth obk i)
      (nth ibk i) (nth ibk (i + 1));
    quad_idx b (nth ofr i) (nth obk i)
      (nth obk (i + 1)) (nth ofr (i + 1));
    quad_idx b (nth ifr (i + 1)) (nth ibk (i + 1))
      (nth ibk i) (nth ifr i)
  done

(* One GLB per component: verify requires each part to
   be a single watertight piece, so frame/curve/bar/dot/
   marker are separate parts (same colour) per plot. *)
let write_plot base cx cz f =
  let h = 0.4 in (* PLOT_SIZE/2 at 1 unit = 100 px *)
  let emit suffix build =
    let b = new_builder () in
    build b;
    Glb.write (Filename.concat dir (base ^ suffix ^ ".glb"))
      (List.rev b.verts) (List.rev b.tris) in
  emit "_frame" (fun b -> frame_ring b cx cz h 0.008);
  (* curve, 64 samples (upstream gizmo: 100; bob weld
     tolerance merges closer ribbon vertices, so sample
     spacing stays >0.012) *)
  let samples = 64 in
  let points = Array.init (samples + 1) (fun i ->
      let t = float i /. float samples in
      (cx -. h +. t *. 2. *. h, cz -. h +. f t *. 2. *. h)) in
  emit "_curve" (fun b -> ribbon b 0.011 points);
  (* progress at now=0.5: bar behind, dots in front *)
  let y = f 0.5 *. 2. *. h in
  emit "_bar" (fun b ->
      segment b 0.006 0.012 0.028
        (cx -. h, cz -. h +. y) (cx +. h, cz -. h +. y));
  emit "_dot" (fun b ->
      segment b 0.02 (-0.04) (-0.012)
        (cx -. 0.02, cz -. h +. y) (cx +. 0.02, cz -. h +. y));
  emit "_marker" (fun b ->
      segment b 0.025 (-0.04) (-0.012)
        (cx +. h +. 0.025, cz -. h +. y)
        (cx +. h +. 0.075, cz -. h +. y))

let header = {|
# Bevy examples/animation/easing_functions.rs copy
# (MIT/Apache bevy): 42 EaseFunction plots, 12 cols,
# EXTENT 1172x520, PLOT_SIZE 80, colour
# Hsla(col/12*360,0.8,0.75), box + curve + progress
# dot/marker/bar. Scale 1 unit = 100 px, bob z-up;
# formulas are Bevy's, geometry baked at now=0.5.
# BLOCKED: gizmo lines/Text2d labels/UI progress text
# (ribbon geometry, no labels), progress-dot animation
# over the 3.5 s cycle (baked now=0.5, video holds),
# darker frame/bar shades (one colour per part),
# Camera2d ortho/unlit (telephoto + matte + area light).
# Regenerate: (cd examples/easing_functions && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/easing_functions/easing_functions.humanoc \
#     --out build/examples/easing_functions --fast --size 854x480 \
#     --frames 150 --fps 30 --render easing_functions.gif
schema=humanoc-project/1
character_id=85
topology=bevy-easing-functions/1
params_hash=easing_functions
rig=none
ground=false
background=0.12,0.12,0.14:0.5
camera=0,-30,0:0,0,0:14
light=area:0,-8,0:0,0,0:1,1,1:1100:14,8
|}

let () =
  if List.length functions <> 42 then
    failwith "easing_functions gen: want 42 functions";
  let oc = open_out (Filename.concat dir "easing_functions.humanoc") in
  output_string oc (String.sub header 1 (String.length header - 1));
  List.iteri (fun idx (name, f) ->
      let row = idx / 12 and col = idx mod 12 in
      let cx = -5.86 +. 11.72 /. 11. *. float col in
      let cz = 2.6 -. 5.2 /. 3. *. float row in
      let part = Printf.sprintf "plot_%s" name in
      write_plot part cx cz f;
      let (r, g, b) = hsl_rgb (float col /. 12. *. 360.) in
      Printf.fprintf oc "# %s (row %d col %d)\n" name row col;
      List.iter (fun suffix ->
          Printf.fprintf oc "part=%s%s:%s%s.glb:matte:%.4f,%.4f,%.4f\n"
            part suffix part suffix r g b)
        [ "_frame"; "_curve"; "_bar"; "_dot"; "_marker" ])
    functions;
  close_out oc;
  print_endline "easing_functions: 210 glb parts (42 plots x 5) + humanoc written"
