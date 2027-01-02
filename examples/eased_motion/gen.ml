(* Bevy examples/animation/eased_motion.rs -> GLB parts
   (MIT/Apache upstream). Semantics copied: Cuboid length 2,
   CSS ORANGE, starting at (-6,2,0); AnimationClip with an
   EasingCurve translation (-6,2,0)->(6,2,0) CubicInOut over
   3 s ping-pong, plus rotation identity->Quat Y 90 deg
   ElasticInOut over 4 s, played repeat; PointLight
   (8,16,8) intensity 1e7 range 100 shadows; Plane3d 50x50
   CSS SILVER; Camera3d (0,6,12) looking at (0,1.5,0).
   Bevy y-up -> bob z-up: (x,y,z)->(x,-z,y); cube centre is
   scene (0,0,2) at rest, bevy rotation Y = bob rotation Z.
   Motion surface: the .humanoc clip form only swings bone
   rotations (clippose, cosine ease from->to->from over the
   clip seconds). Translation is approximated by a long
   pendulum: pivot bone head 30 below the cube centre,
   swinging ry -asin(6/30)..+asin(6/30) deg so the cube
   travels x -6..+6 on a shallow arc (height drops ~0.6 at
   the extremes, cube tilts with the pendulum); a child
   spin bone at the cube centre swings rz 0..90 deg.
   BLOCKED / approximation (registered, not faked):
   - CubicInOut translation ease + 3 s leg ping-pong and
     ElasticInOut rotation over 4 s: clip form has one
     cosine ease and one 5 s duration for both swings; no
     elastic overshoot, no separate leg durations.
   - True translation: pendulum arc + tilt stand in (above).
   - PointLight intensity/range/shadow-map flags: bob point
     watts tuned for this scale, shadows are bob's own.
   Parts are GLB via hb_geometry (tools/hb_geometry.ml ->
   hb_cli geometry cuboid); run with cwd = this
   directory; generated .glb parts are gitignored. This
   script also writes eased_motion.humanoc. *)
#use "../../tools/hb_geometry.ml";;

let dir = Filename.dirname Sys.argv.(0)
let pi = 4.0 *. atan 1.0

let header = {|
# Bevy examples/animation/eased_motion.rs semantic copy
# (MIT/Apache bevy): Cuboid(2) CSS ORANGE, translation
# easing (-6,2,0)->(6,2,0) CubicInOut 3 s ping-pong +
# rotation Y 90 deg ElasticInOut 4 s, repeat; PointLight
# (8,16,8) 1e7; Plane3d 50x50 SILVER; Camera3d (0,6,12)
# ->(0,1.5,0). Bevy Y-up -> bob Z-up (x,y,z)->(x,-z,y).
# Motion: clippose bone swings only (cosine ease, 5 s).
# Translation approximated by a 30-long pendulum pivot
# under the cube (ry +-11.54 deg = x -6..6, arc drop ~0.6
# and tilt at extremes); child spin bone rz 0..90 deg.
# BLOCKED: CubicInOut/ElasticInOut eases and the separate
# 3 s/4 s leg durations (one cosine ease, one duration);
# true translation surface; point 10020 W = 1e7 lm/998, background ClearColor strength 2.2.
# Regenerate: (cd examples/eased_motion && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/eased_motion/eased_motion.humanoc \
#     --out build/examples/eased_motion --fast --size 854x480 \
#     --frames 150 --fps 30 --render eased_motion.gif
schema=humanoc-project/1
character_id=84
topology=bevy-eased-motion/1
params_hash=eased_motion
rig=custom
bone=root:-:0,0,0:0,0,1
bone=pivot:root:0,0,-28:0,0,2
bone=spin:pivot:0,0,2:0,0,3
clip=eased
clipdecl=eased:5
|}

let () =
  Hb_geometry.box_scene (Filename.concat dir "cube.glb")
    (0., 0., 2.) (2., 2., 2.) 0.;
  Hb_geometry.box_scene (Filename.concat dir "plane.glb")
    (0., 0., -0.01) (50., 50., 0.02) 0.;
  let swing = asin (6. /. 30.) *. 180. /. pi in
  let oc = open_out (Filename.concat dir "eased_motion.humanoc") in
  output_string oc (String.sub header 1 (String.length header - 1));
  Printf.fprintf oc "clippose=eased:pivot:0,%.4f,0:0,%.4f,0\n" (-.swing /. 2.) (swing /. 2.);
  Printf.fprintf oc "clippose=eased:spin:0,0,0:0,0,90\n";
  Printf.fprintf oc "ground=false\n";
  Printf.fprintf oc "camera=-3,-8.5,4.2:-3,0,1.2:45\n";
  Printf.fprintf oc "light=point:8,-8,16:1,1,1:10020:0\n";
  Printf.fprintf oc "light=area:-3,-8,6:-3,0,1:1,0.98,0.94:250:6,4\n";
  Printf.fprintf oc "background=0.169,0.173,0.184:2.2\nexposure=0\n";
  Printf.fprintf oc "part=plane:plane.glb:matte:0.753,0.753,0.753:root\n";
  Printf.fprintf oc "part=cube:cube.glb:matte:1,0.647,0:spin\n";
  close_out oc;
  print_endline "eased_motion: 2 glb parts + humanoc written"
