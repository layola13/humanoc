(* Bevy examples/animation/blend_graph.rs -> GLB parts
   (MIT/Apache upstream). Semantics copied: BlendGraph with
   root blend node; clip 0 (Idle) weight 1.0 into root, a
   blend node weight 0.5 into root holding clip 1 (Walk)
   and clip 2 (Run) weight 1.0 each, all three playing
   repeat on the Fox glTF (scale 0.07); Circle radius 7
   srgb(0.3,0.5,0.3) ground; PointLight (-4,8,13)
   intensity 1e7 shadows; GlobalAmbientLight white 100;
   Camera3d (-10,5,13) looking at (0,1,0).
   Bevy y-up -> bob z-up: (x,y,z)->(x,-z,y).
   BLOCKED / approximation (registered, not faked):
   - Fox.glb asset + its Idle/Walk/Run clips are not in
     this repo and bob/project form has no blend-graph
     surface (one clip=, clippose swings only): a
     procedural quadruped (ellipsoid segments on a custom
     skeleton, facing +x, ~2x the scaled fox so the gait
     reads at this camera) plays ONE baked blended clip:
     diagonal leg swing amplitude 22 deg, between walk
     (~18) and run (~34) with idle sway folded in, i.e.
     the graph's default weights (1 / 0.5 / 1 / 1) baked
     to a single pose stream, cosine-eased over 5 s.
   - Feathers UI node widgets, drag-to-change weights,
     help text, serialized .blendgraph.ron load/save:
     UI excluded (AGENTS.md), no weight interaction.
   - Ambient/point intensities: bob area fill + point
     watts tuned for this scale.
   Parts are GLB via tools/glb.ml; run with cwd = this
   directory; generated .glb parts are gitignored. This
   script also writes blend_graph.humanoc. *)
#use "../../tools/glb.ml";;

let dir = Filename.dirname Sys.argv.(0)
let pi = 4.0 *. atan 1.0
let s = 2.0 (* substitute fox scale, see header *)

type vec = float * float * float
let sub (a, b, c) (d, e, f) : vec = (a -. d, b -. e, c -. f)
let add (a, b, c) (d, e, f) : vec = (a +. d, b +. e, c +. f)
let scale k (a, b, c) : vec = (k *. a, k *. b, k *. c)
let dot (a, b, c) (d, e, f) = a *. d +. b *. e +. c *. f
let cross (a, b, c) (d, e, f) : vec =
  (b *. f -. c *. e, c *. d -. a *. f, a *. e -. b *. d)
let norm v =
  let l = sqrt (dot v v) in
  if l < 1e-12 then failwith "blend_graph gen: degenerate axis"
  else scale (1. /. l) v
let mid a b = scale 0.5 (add a b)
let pt (x, y, z) : vec = (s *. x, s *. y, s *. z)

(* ellipsoid segment a->b, cross radius r (human_rig form) *)
let write_segment file a b r =
  let a = pt a and b = pt b and r = s *. r in
  let centre = mid a b in
  let axis = sub b a in
  let half = sqrt (dot axis axis) /. 2. in
  let u = if half < 1e-9 then (0., 0., 1.) else norm axis in
  let seed = if abs_float (dot u (0., 0., 1.)) > 0.9
    then (1., 0., 0.) else (0., 0., 1.) in
  let v = norm (cross seed u) in
  let w = cross u v in
  let axial = half +. r *. 0.7 in
  let rings = 12 and segs = 16 in
  let vertex i j =
    let t = pi *. float i /. float rings in
    let q = 2. *. pi *. float j /. float segs in
    let radial = add (scale (cos q) v) (scale (sin q) w) in
    (add centre (add (scale (cos t *. axial) u)
                   (scale (sin t *. r) radial)),
     norm (add (scale (cos t /. axial) u)
             (scale (sin t /. r) radial)))
  in
  let vertices =
    List.concat_map (fun i -> List.init segs (vertex i))
      (List.init (rings + 1) (fun i -> i)) in
  let idx i j = i * segs + (j mod segs) in
  let triangles =
    List.concat_map
      (fun i -> List.concat_map
          (fun j -> [ (idx i j, idx (i + 1) j, idx (i + 1) (j + 1));
                      (idx i j, idx (i + 1) (j + 1), idx i (j + 1)) ])
          (List.init segs (fun j -> j)))
      (List.init rings (fun i -> i)) in
  Glb.write (Filename.concat dir file) vertices triangles

(* disc radius 7, top at z=0 (upstream Circle ground);
   thin cylinder so the part is watertight for verify *)
let write_disc file radius =
  let segs = 48 in
  let rim z normal j =
    let q = 2. *. pi *. float j /. float segs in
    ((radius *. cos q, radius *. sin q, z), normal) in
  let vertices =
    ((0., 0., 0.), (0., 0., 1.)) :: List.init segs (rim 0. (0., 0., 1.))
    @ ((0., 0., -0.02), (0., 0., -1.))
      :: List.init segs (rim (-0.02) (0., 0., -1.)) in
  let top j = 1 + (j mod segs) in
  let bot j = 2 + segs + (j mod segs) in
  let triangles =
    List.concat_map (fun j ->
        [ (0, top j, top (j + 1));
          (1 + segs, bot (j + 1), bot j);
          (top j, bot j, bot (j + 1));
          (top j, bot (j + 1), top (j + 1)) ])
      (List.init segs (fun j -> j)) in
  Glb.write (Filename.concat dir file) vertices triangles

(* bones: name, parent, head, tail (unit fox, scaled on emit) *)
let bones =
  [ ("root", "-", (0., 0., 0.), (0., 0., 0.45));
    ("spine", "root", (-0.55, 0., 0.95), (0.45, 0., 0.98));
    ("neck", "spine", (0.45, 0., 0.98), (0.78, 0., 1.18));
    ("head", "neck", (0.78, 0., 1.18), (1.12, 0., 1.12));
    ("tail1", "spine", (-0.6, 0., 1.0), (-0.95, 0., 0.92));
    ("tail2", "tail1", (-0.95, 0., 0.92), (-1.3, 0., 0.78));
    ("legfl", "spine", (0.45, 0.18, 0.88), (0.45, 0.18, 0.45));
    ("shinfl", "legfl", (0.45, 0.18, 0.45), (0.48, 0.18, 0.06));
    ("legfr", "spine", (0.45, -0.18, 0.88), (0.45, -0.18, 0.45));
    ("shinfr", "legfr", (0.45, -0.18, 0.45), (0.48, -0.18, 0.06));
    ("legbl", "spine", (-0.45, 0.18, 0.88), (-0.45, 0.18, 0.45));
    ("shinbl", "legbl", (-0.45, 0.18, 0.45), (-0.42, 0.18, 0.06));
    ("legbr", "spine", (-0.45, -0.18, 0.88), (-0.45, -0.18, 0.45));
    ("shinbr", "legbr", (-0.45, -0.18, 0.45), (-0.42, -0.18, 0.06)) ]

let header = {|
# Bevy examples/animation/blend_graph.rs semantic copy
# (MIT/Apache bevy): BlendGraph root <- Idle w1.0 + blend
# node w0.5 <- Walk w1.0, Run w1.0, all repeat, on Fox
# glTF scale 0.07; Circle r7 srgb(0.3,0.5,0.3); PointLight
# (-4,8,13) 1e7; ambient white 100; Camera3d (-10,5,13)
# ->(0,1,0). Bevy Y-up -> bob Z-up (x,y,z)->(x,-z,y).
# BLOCKED: Fox.glb asset/clips absent and no blend-graph
# surface in bob/project form: procedural quadruped (~2x
# scaled fox) on a custom skeleton plays one baked
# blended clip (diagonal swing 22 deg between walk/run,
# idle sway folded in, default weights 1/0.5/1/1 baked,
# cosine ease 5 s). Feathers UI weight dragging, help
# text, .blendgraph.ron load/save excluded/blocked.
# Regenerate: (cd examples/blend_graph && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/blend_graph/blend_graph.humanoc \
#     --out build/examples/blend_graph --fast --size 854x480 \
#     --frames 150 --fps 30 --render blend_graph.gif
schema=humanoc-project/1
character_id=81
topology=bevy-blend-graph/1
params_hash=blend_graph
rig=custom
|}

let fmt (x, y, z) =
  let (x, y, z) = pt (x, y, z) in
  Printf.sprintf "%.6g,%.6g,%.6g" x y z

let () =
  write_disc "ground.glb" 7.;
  write_segment "torso.glb" (-0.55, 0., 0.95) (0.45, 0., 0.98) 0.34;
  write_segment "chest.glb" (0.3, 0., 0.82) (0.62, 0., 1.0) 0.24;
  write_segment "head.glb" (0.72, 0., 1.16) (1.02, 0., 1.14) 0.19;
  write_segment "snout.glb" (1.0, 0., 1.1) (1.24, 0., 1.06) 0.09;
  write_segment "nose.glb" (1.26, 0., 1.07) (1.26, 0., 1.07) 0.045;
  write_segment "ear_l.glb" (0.8, 0.11, 1.3) (0.78, 0.13, 1.52) 0.07;
  write_segment "ear_r.glb" (0.8, -0.11, 1.3) (0.78, -0.13, 1.52) 0.07;
  write_segment "tail1.glb" (-0.6, 0., 1.0) (-0.95, 0., 0.92) 0.13;
  write_segment "tail2.glb" (-0.95, 0., 0.92) (-1.3, 0., 0.78) 0.16;
  let leg tag x y =
    write_segment ("upper_" ^ tag ^ ".glb")
      (x, y, 0.88) (x, y, 0.45) 0.09;
    write_segment ("lower_" ^ tag ^ ".glb")
      (x, y, 0.45) (x +. 0.03, y, 0.06) 0.06 in
  leg "fl" 0.45 0.18; leg "fr" 0.45 (-0.18);
  leg "bl" (-0.45) 0.18; leg "br" (-0.45) (-0.18);
  let oc = open_out (Filename.concat dir "blend_graph.humanoc") in
  output_string oc (String.sub header 1 (String.length header - 1));
  List.iter (fun (name, parent, head, tail) ->
      Printf.fprintf oc "bone=%s:%s:%s:%s\n" name parent
        (fmt head) (fmt tail)) bones;
  Printf.fprintf oc "clip=blend\nclipdecl=blend:5\n";
  (* baked blend: diagonal pairs, walk/run amplitude mix *)
  let swing bone from_turn to_turn =
    Printf.fprintf oc "clippose=blend:%s:%s:%s\n" bone from_turn to_turn in
  swing "legfl" "0,-22,0" "0,22,0";
  swing "legbr" "0,-22,0" "0,22,0";
  swing "legfr" "0,22,0" "0,-22,0";
  swing "legbl" "0,22,0" "0,-22,0";
  swing "shinfl" "0,18,0" "0,-6,0";
  swing "shinbr" "0,18,0" "0,-6,0";
  swing "shinfr" "0,-6,0" "0,18,0";
  swing "shinbl" "0,-6,0" "0,18,0";
  swing "spine" "0,-3,0" "0,3,0";
  swing "head" "0,4,0" "0,-4,0";
  swing "tail1" "0,0,-12" "0,0,12";
  swing "tail2" "0,0,10" "0,0,-10";
  Printf.fprintf oc "ground=false\n";
  Printf.fprintf oc "camera=-10,-13,5:0,0,1:45\n";
  Printf.fprintf oc "light=point:-4,-13,8:1,1,1:9000:0\n";
  Printf.fprintf oc "light=area:0,-10,6:0,0,1:1,1,1:500:10,6\n";
  let part name preset colour bone =
    Printf.fprintf oc "part=%s:%s.glb:%s:%s:%s\n"
      name name preset colour bone in
  part "ground" "matte" "0.3,0.5,0.3" "root";
  part "torso" "" "0.85,0.45,0.15" "spine";
  part "chest" "" "0.95,0.92,0.88" "neck";
  part "head" "" "0.85,0.45,0.15" "head";
  part "snout" "" "0.95,0.92,0.88" "head";
  part "nose" "" "0.08,0.08,0.08" "head";
  part "ear_l" "" "0.6,0.3,0.1" "head";
  part "ear_r" "" "0.6,0.3,0.1" "head";
  part "tail1" "" "0.85,0.45,0.15" "tail1";
  part "tail2" "" "0.95,0.92,0.88" "tail2";
  List.iter (fun tag ->
      part ("upper_" ^ tag) "" "0.85,0.45,0.15" ("leg" ^ tag);
      part ("lower_" ^ tag) "" "0.25,0.18,0.12" ("shin" ^ tag))
    [ "fl"; "fr"; "bl"; "br" ];
  close_out oc;
  print_endline "blend_graph: 18 glb parts + humanoc written"
