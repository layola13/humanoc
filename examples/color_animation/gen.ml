(* Bevy examples/animation/color_animation.rs -> GLB parts
   (MIT/Apache upstream). Semantics copied: Camera2d; six
   75x75 sprites at x animated 600*(t-0.5),
   t=(sin(elapsed)+1)/2, rows y=275,175,75,-75,-175,-275.
   Top three rows sample a CubicBezier curve through
   [WHITE, yellow(1,1,0), RED, BLACK] in LinearRgba, Xyza
   and Oklaba; bottom three mix piecewise through the same
   colours converted to Hsla, Srgba and Oklcha. Colours
   below are computed in those spaces at t=0.5 (x=0) with
   the standard sRGB/XYZ(D65)/Oklab conversions Bevy uses.
   Scene scale 1 unit = 100 px: panels 0.75, rows
   z=2.75..-2.75, x travel -3..3 (bob z-up, camera front).
   Motion: clippose bone swings only, so each panel hangs
   on a 12-long pendulum pivot and swings ry +-asin(3/12)
   deg (x -3..3, arc drop ~0.38, panel tilt at extremes),
   cosine ease over the 5 s clip.
   BLOCKED / approximation (registered, not faked):
   - Per-frame sprite colour animation: no material/colour
     animation surface in bob/project form; t=0.5 colours
     baked, panels move but colours hold.
   - True translation + sin(elapsed) timing (period 2pi s):
     pendulum arc/tilt and 5 s cosine clip stand in.
   - Camera2d orthographic + unlit sprites: telephoto
     perspective camera and matte panels under an even
     frontal area light stand in; 2D excluded (AGENTS.md).
   Parts are GLB via tools/glb.ml; run with cwd = this
   directory; generated .glb parts are gitignored. This
   script also writes color_animation.humanoc. *)
#use "../../tools/glb.ml";;

let dir = Filename.dirname Sys.argv.(0)
let pi = 4.0 *. atan 1.0

type rgb = float * float * float
let clamp01 v = max 0. (min 1. v)
let srgb_to_lin v =
  if v <= 0.04045 then v /. 12.92
  else ((v +. 0.055) /. 1.055) ** 2.4
let lin_to_srgb v =
  let v = max 0. v in
  if v <= 0.0031308 then 12.92 *. v
  else 1.055 *. (v ** (1. /. 2.4)) -. 0.055
let map3 f (a, b, c) : rgb = (f a, f b, f c)
let to_lin c = map3 srgb_to_lin c
let to_srgb c = map3 (fun v -> clamp01 (lin_to_srgb v)) c

(* linear sRGB <-> CIE XYZ D65 *)
let lin_to_xyz (r, g, b) : rgb =
  (0.4124564 *. r +. 0.3575761 *. g +. 0.1804375 *. b,
   0.2126729 *. r +. 0.7151522 *. g +. 0.0721750 *. b,
   0.0193339 *. r +. 0.1191920 *. g +. 0.9503041 *. b)
let xyz_to_lin (x, y, z) : rgb =
  (3.2404542 *. x -. 1.5371385 *. y -. 0.4985314 *. z,
   -0.9692660 *. x +. 1.8760108 *. y +. 0.0415560 *. z,
   0.0556434 *. x -. 0.2040259 *. y +. 1.0572252 *. z)

(* linear sRGB <-> Oklab *)
let cbrt v = if v >= 0. then v ** (1. /. 3.) else -.((-.v) ** (1. /. 3.))
let lin_to_oklab (r, g, b) : rgb =
  let l = cbrt (0.4122214708 *. r +. 0.5363325363 *. g
                +. 0.0514459929 *. b) in
  let m = cbrt (0.2119034982 *. r +. 0.6806995451 *. g
                +. 0.1073969566 *. b) in
  let s = cbrt (0.0883024619 *. r +. 0.2817188376 *. g
                +. 0.6299787005 *. b) in
  (0.2104542553 *. l +. 0.7936177850 *. m -. 0.0040720468 *. s,
   1.9779984951 *. l -. 2.4285922050 *. m +. 0.4505937099 *. s,
   0.0259040371 *. l +. 0.7827717662 *. m -. 0.8086757660 *. s)
let oklab_to_lin (lab_l, a, b) : rgb =
  let l = (lab_l +. 0.3963377774 *. a +. 0.2158037573 *. b) ** 3. in
  let m = (lab_l -. 0.1055613458 *. a -. 0.0638541728 *. b) ** 3. in
  let s = (lab_l -. 0.0894841775 *. a -. 1.2914855480 *. b) ** 3. in
  (4.0767416621 *. l -. 3.3077115913 *. m +. 0.2309699292 *. s,
   -1.2684380046 *. l +. 2.6097574011 *. m -. 0.3413193965 *. s,
   -0.0041960863 *. l -. 0.7034186147 *. m +. 1.7076147010 *. s)

(* cubic bezier at t=0.5: weights 1,3,3,1 over 8 *)
let bezier_mid (a : rgb) (b : rgb) (c : rgb) (d : rgb) : rgb =
  let (a1, a2, a3) = a and (b1, b2, b3) = b in
  let (c1, c2, c3) = c and (d1, d2, d3) = d in
  ((a1 +. 3. *. b1 +. 3. *. c1 +. d1) /. 8.,
   (a2 +. 3. *. b2 +. 3. *. c2 +. d2) /. 8.,
   (a3 +. 3. *. b3 +. 3. *. c3 +. d3) /. 8.)

let mix_mid (a : rgb) (b : rgb) : rgb =
  let (a1, a2, a3) = a and (b1, b2, b3) = b in
  ((a1 +. b1) /. 2., (a2 +. b2) /. 2., (a3 +. b3) /. 2.)

(* control colours: WHITE, yellow, RED, BLACK (sRGB) *)
let ctrl = [ (1., 1., 1.); (1., 1., 0.); (1., 0., 0.); (0., 0., 0.) ]
let ctrl_lin = List.map to_lin ctrl

let curve_colour conv back =
  match List.map conv ctrl_lin with
  | [ a; b; c; d ] -> to_srgb (back (bezier_mid a b c d))
  | _ -> failwith "color_animation gen: control colours"

(* mixed rows at t=0.5 sit halfway yellow -> red *)
let yellow = (1., 1., 0.) and red = (1., 0., 0.)

let hsl_to_rgb h s l : rgb =
  let c = (1. -. abs_float (2. *. l -. 1.)) *. s in
  let x = c *. (1. -. abs_float (mod_float (h /. 60.) 2. -. 1.)) in
  let m = l -. c /. 2. in
  let (r, g, b) =
    if h < 60. then (c, x, 0.) else if h < 120. then (x, c, 0.)
    else if h < 180. then (0., c, x) else if h < 240. then (0., x, c)
    else if h < 300. then (x, 0., c) else (c, 0., x) in
  (r +. m, g +. m, b +. m)

let rows =
  [ ("linear_rgba_curve", 2.75,
     curve_colour (fun c -> c) (fun c -> c));
    ("xyza_curve", 1.75,
     curve_colour lin_to_xyz xyz_to_lin);
    ("oklaba_curve", 0.75,
     curve_colour lin_to_oklab oklab_to_lin);
    (* Hsla: yellow hsl(60,1,0.5), red hsl(0,1,0.5), hue mix 30 *)
    ("hsla_mixed", -0.75, hsl_to_rgb 30. 1. 0.5);
    ("srgba_mixed", -1.75, mix_mid yellow red);
    ("oklcha_mixed", -2.75,
     (let (ly, ay, by) = lin_to_oklab (to_lin yellow) in
      let (lr, ar, br) = lin_to_oklab (to_lin red) in
      let cy = sqrt (ay *. ay +. by *. by) in
      let cr = sqrt (ar *. ar +. br *. br) in
      let hy = atan2 by ay and hr = atan2 br ar in
      let dh = hr -. hy in
      let dh = if dh > pi then dh -. 2. *. pi
               else if dh < -.pi then dh +. 2. *. pi else dh in
      let l = (ly +. lr) /. 2. and c = (cy +. cr) /. 2. in
      let h = hy +. dh /. 2. in
      to_srgb (oklab_to_lin (l, c *. cos h, c *. sin h)))) ]

let header = {|
# Bevy examples/animation/color_animation.rs semantic copy
# (MIT/Apache bevy): Camera2d, six 75x75 sprites, x =
# 600*(t-0.5), t=(sin(elapsed)+1)/2, rows y 275..-275;
# curve rows CubicBezier [WHITE,yellow,RED,BLACK] in
# LinearRgba/Xyza/Oklaba, mixed rows piecewise in
# Hsla/Srgba/Oklcha. Scale 1 unit = 100 px, bob z-up.
# Colours computed in each space at t=0.5 by gen.ml.
# Motion: 12-long pendulum pivots, ry +-14.48 deg
# (x -3..3, arc drop ~0.38 + tilt), cosine 5 s clip.
# BLOCKED: per-frame colour animation (no material
# animation surface; t=0.5 colours baked), true
# translation + sin timing, Camera2d ortho/unlit sprite
# (telephoto + matte panels under area light stand in).
# Regenerate: (cd examples/color_animation && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/color_animation/color_animation.humanoc \
#     --out build/examples/color_animation --fast --size 854x480 \
#     --frames 150 --fps 30 --render color_animation.gif
schema=humanoc-project/1
character_id=82
topology=bevy-color-animation/1
params_hash=color_animation
rig=custom
bone=root:-:0,0,-4:0,0,4
|}

let () =
  let swing = asin (3. /. 12.) *. 180. /. pi in
  let oc = open_out (Filename.concat dir "color_animation.humanoc") in
  output_string oc (String.sub header 1 (String.length header - 1));
  List.iter (fun (name, z, _) ->
      Printf.fprintf oc "bone=pivot_%s:root:0,0,%.4f:0,0,%.4f\n"
        name (z -. 12.) z) rows;
  Printf.fprintf oc "clip=slide\nclipdecl=slide:5\n";
  List.iter (fun (name, _, _) ->
      Printf.fprintf oc "clippose=slide:pivot_%s:0,%.4f,0:0,%.4f,0\n"
        name (-.swing) swing) rows;
  Printf.fprintf oc "ground=false\n";
  Printf.fprintf oc "background=0.12,0.12,0.14:0.5\n";
  Printf.fprintf oc "camera=0,-30,0:0,0,0:12.9\n";
  Printf.fprintf oc "light=area:0,-8,0:0,0,0:1,1,1:900:12,8\n";
  List.iter (fun (name, z, (r, g, b)) ->
      Glb.write_box (Filename.concat dir (name ^ ".glb"))
        (0., 0., z) (0.75, 0.05, 0.75) 0.;
      Printf.fprintf oc "part=%s:%s.glb:matte:%.4f,%.4f,%.4f:pivot_%s\n"
        name name r g b name) rows;
  close_out oc;
  print_endline "color_animation: 6 glb parts + humanoc written"
