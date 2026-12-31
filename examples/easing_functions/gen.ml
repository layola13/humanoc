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
   Parts are GLB via hb_geometry (tools/hb_geometry.ml ->
   hb_cli geometry ribbon/frame); run with cwd = this
   directory; generated .glb parts are gitignored. This
   script also writes easing_functions.humanoc. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/texture_png.ml";;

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

(* One GLB per component: verify requires each part to
   be a single watertight piece, so frame/curve/bar/dot/
   marker are separate parts (same colour) per plot.
   Geometry is hb_geometry ribbon/frame (profile.rt): the
   curve one continuous ribbon, the frame one square ring
   prism, bar/dot/marker two-point ribbon prisms. *)
let write_plot base cx cz f =
  let h = 0.4 in (* PLOT_SIZE/2 at 1 unit = 100 px *)
  let emit suffix write =
    write (Filename.concat dir (base ^ suffix ^ ".glb")) in
  emit "_frame" (fun out ->
    Hb_geometry.frame_scene out (cx, 0., cz) h 0.008 0.01);
  (* curve, 64 samples (upstream gizmo: 100; bob weld
     tolerance merges closer ribbon vertices, so sample
     spacing stays >0.012) *)
  let samples = 64 in
  let points = List.init (samples + 1) (fun i ->
      let t = float i /. float samples in
      (cx -. h +. t *. 2. *. h, cz -. h +. f t *. 2. *. h)) in
  emit "_curve" (fun out ->
    Hb_geometry.ribbon_scene out points 0.011 (-0.01) 0.01);
  (* progress at now=0.5: bar behind, dots in front *)
  let y = f 0.5 *. 2. *. h in
  emit "_bar" (fun out ->
    Hb_geometry.ribbon_scene out
      [ (cx -. h, cz -. h +. y); (cx +. h, cz -. h +. y) ]
      0.006 0.012 0.028);
  emit "_dot" (fun out ->
    Hb_geometry.ribbon_scene out
      [ (cx -. 0.02, cz -. h +. y); (cx +. 0.02, cz -. h +. y) ]
      0.02 (-0.04) (-0.012));
  emit "_marker" (fun out ->
    Hb_geometry.ribbon_scene out
      [ (cx +. h +. 0.025, cz -. h +. y);
        (cx +. h +. 0.075, cz -. h +. y) ]
      0.025 (-0.04) (-0.012))

(* Text2d label stand-in (blocked surface, geometry
   compensation): each plot name rendered as a 5x7 pixel
   font texture on a thin plate below the plot, text in
   the column colour on ClearColor ground, mirroring
   upstream Text2d at (0,-half-15px) 10px. Generated
   label PNGs are gitignored, regenerated each run. *)

let glyphs =
  [ ('A', [".#.";"#.#";"###";"#.#";"#.#";"#.#";"#.#"]);
    ('B', ["##.";"#.#";"##.";"#.#";"#.#";"#.#";"##."]);
    ('C', [".##";"#..";"#..";"#..";"#..";"#..";".##"]);
    ('D', ["##.";"#.#";"#.#";"#.#";"#.#";"#.#";"##."]);
    ('E', ["###";"#..";"##.";"#..";"#..";"#..";"###"]);
    ('F', ["###";"#..";"##.";"#..";"#..";"#..";"#.."]);
    ('G', [".##";"#..";"#..";"#.##";"#.#";"#.#";".#."]);
    ('H', ["#.#";"#.#";"###";"#.#";"#.#";"#.#";"#.#"]);
    ('I', ["###";".#.";".#.";".#.";".#.";".#.";"###"]);
    ('L', ["#..";"#..";"#..";"#..";"#..";"#..";"###"]);
    ('M', ["#.#";"###";"###";"#.#";"#.#";"#.#";"#.#"]);
    ('N', ["#.#";"###";"###";"#.#";"#.#";"#.#";"#.#"]);
    ('O', [".#.";"#.#";"#.#";"#.#";"#.#";"#.#";".#."]);
    ('P', ["##.";"#.#";"##.";"#..";"#..";"#..";"#.."]);
    ('Q', [".#.";"#.#";"#.#";"#.#";"#.##";".##";"..#"]);
    ('R', ["##.";"#.#";"##.";"#.#";"#.#";"#.#";"#.#"]);
    ('S', [".##";"#..";".#.";"..#";"..#";"#.#";".#."]);
    ('T', ["###";".#.";".#.";".#.";".#.";".#.";".#."]);
    ('U', ["#.#";"#.#";"#.#";"#.#";"#.#";"#.#";".#."]);
    ('X', ["#.#";"#.#";".#.";".#.";".#.";"#.#";"#.#"]);
    ('a', ["...";"...";".##";"..#";".##";"#.#";".##"]);
    ('b', ["#..";"#..";"##.";"#.#";"#.#";"#.#";"##."]);
    ('c', ["...";"...";".##";"#..";"#..";"#..";".##"]);
    ('d', ["..#";"..#";".##";"#.#";"#.#";"#.#";".##"]);
    ('e', ["...";"...";".#.";"###";"#..";"#..";".##"]);
    ('f', ["..#";".#.";"###";".#.";".#.";".#.";".#."]);
    ('g', ["...";".##";"#.#";"#.#";".##";"..#";".#."]);
    ('h', ["#..";"#..";"##.";"#.#";"#.#";"#.#";"#.#"]);
    ('i', [".#.";"...";"##.";".#.";".#.";".#.";"###"]);
    ('k', ["#..";"#..";"#.#";"##.";"#.#";"#.#";"#.#"]);
    ('l', ["##.";".#.";".#.";".#.";".#.";".#.";"###"]);
    ('m', ["...";"...";"###";"###";"#.#";"#.#";"#.#"]);
    ('n', ["...";"...";"##.";"#.#";"#.#";"#.#";"#.#"]);
    ('o', ["...";"...";".#.";"#.#";"#.#";"#.#";".#."]);
    ('p', ["...";"...";"##.";"#.#";"##.";"#..";"#.."]);
    ('r', ["...";"...";"#.##";"##..";"#...";"#...";"#..."]);
    ('s', ["...";"...";".##";"#..";".#.";"..#";"##."]);
    ('t', [".#.";".#.";"###";".#.";".#.";".#";"..#"]);
    ('u', ["...";"...";"#.#";"#.#";"#.#";"#.##";".##"]);
    ('x', ["...";"...";"#.#";".#.";".#.";"#.#";"#.#"]);
    ('4', ["..#";".##";"#.#";"###";"..#";"..#";"..#"]);
    ('5', ["###";"#..";"##.";"..#";"..#";"#.#";".#."]);
    ('0', [".#.";"#.#";"#.##";"##.#";"#.#";"#.#";".#."]);
    ('(', ["..#";".#.";"#..";"#..";"#..";".#.";"..#"]);
    (')', ["#..";".#.";"..#";"..#";"..#";".#.";"#.."]);
    (',', ["...";"...";"...";"...";"...";".#.";"#.."]);
    (' ', ["...";"...";"...";"...";"...";"...";"..."]) ]

let label_text name =
  match name with
  | "steps_end" -> "Steps(4,End)"
  | "steps_start" -> "Steps(4,Start)"
  | "steps_both" -> "Steps(4,Both)"
  | "steps_none" -> "Steps(4,None)"
  | "elastic_50" -> "Elastic(50)"
  | _ ->
      String.concat ""
        (List.map
           (fun w ->
             if w = "" then ""
             else
               String.make 1 (Char.uppercase_ascii w.[0])
               ^ String.sub w 1 (String.length w - 1))
           (String.split_on_char '_' name))

let write_label part name cx cz (r, g, b) =
  let text = label_text name in
  let w = 288 and h = 288 in
  let fg =
    (int_of_float (r *. 255.), int_of_float (g *. 255.),
     int_of_float (b *. 255.)) in
  let cell = 4 in
  let tw = String.length text * cell * 4 - cell in
  let x0 = (w - tw) / 2 and y0 = 196 in
  Texture_png.write_png
    (Filename.concat dir (part ^ "_label.png")) w h
    (fun xp y ->
      let x = w - 1 - xp in
      let gx = (x - x0) / cell and gy = (y - y0) / cell in
      if x < x0 || y < y0 || gy > 6 then (58, 60, 66)
      else
        let ci = gx / 4 and px = gx mod 4 in
        if ci >= String.length text || px > 2 then (58, 60, 66)
        else
          match List.assoc_opt text.[ci] glyphs with
          | Some rows ->
              let row = List.nth rows gy in
              if px < String.length row && row.[px] = '#' then fg
              else (58, 60, 66)
          | None -> (58, 60, 66));
  Hb_geometry.obox_scene
    (Filename.concat dir (part ^ "_label.glb"))
    (cx, 0.03, cz -. 0.56)
    ((-1., 0., 0.), (0., 0., -1.), (0., -1., 0.))
    (0.46, 0.46, 0.01)

let header = {|
# Bevy examples/animation/easing_functions.rs copy
# (MIT/Apache bevy): 42 EaseFunction plots, 12 cols,
# EXTENT 1172x520, PLOT_SIZE 80, colour
# Hsla(col/12*360,0.8,0.75), box + curve + progress
# dot/marker/bar. Scale 1 unit = 100 px, bob z-up;
# formulas are Bevy's, geometry baked at now=0.5.
# BLOCKED: gizmo lines/UI progress text (ribbon
# geometry; Text2d labels as pixel-font texture plates
# below each plot, geometry compensation), progress-dot animation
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
background=0.169,0.173,0.184:0.9
camera=0,-30,-0.2:0,0,-0.2:15.2
light=area:0,-8,0:0,0,0:1,1,1:420:14,8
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
  List.iteri (fun idx (name, _) ->
      let row = idx / 12 and col = idx mod 12 in
      let cx = -5.86 +. 11.72 /. 11. *. float col in
      let cz = 2.6 -. 5.2 /. 3. *. float row in
      let part = Printf.sprintf "plot_%s" name in
      write_label part name cx cz
        (hsl_rgb (float col /. 12. *. 360.));
      Printf.fprintf oc
        "part=%s_label:%s_label.glb:matte:1,1,1\n\
         texture=%s_label;file=%s_label.png;tscale=1;uv=true\n"
        part part part part)
    functions;
  close_out oc;
  print_endline
    "easing_functions: 210 glb parts + 42 label plates + humanoc written"
