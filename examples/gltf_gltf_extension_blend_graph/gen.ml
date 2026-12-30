(* Bevy examples/gltf/gltf_extension_blend_graph.rs
   semantic copy (MIT/Apache upstream): duplicates
   animated_mesh via the GltfExtensionHandler API -- a
   handler's on_gltf_node records animation-root nodes,
   on_scene_completed builds a BlendGraph from the
   desired clip (Fox.glb animation 2, "run"), stores it
   as a labeled asset and inserts an AnimationToPlay
   component on the animation root; playback then plays
   the clip on repeat on the skinned fox. Green ground
   circle, directional light + ambient, Camera3d scaled
   like animated_mesh (100,100,150)->(0,20,0).

   humanoc form: procedural quadruped (fox) on a custom
   skeleton over a green ground disc, one baked run clip
   (diagonal leg swing, spine/head/tail sway) really
   driving bob pose()/bind(); camera/light scaled 1/100
   from upstream. Bevy Y-up -> bob Z-up (x,y,z)->(x,-z,y),
   fox faces -Y. Parts GLB via tools/glb.ml, generated
   .glb gitignored, cwd = this directory.

   BLOCKED / approximation (registered, not faked):
   - GltfExtensionHandler hooks (on_gltf_node /
     on_scene_completed), labeled BlendGraph asset,
     AnimationToPlay insertion: no glTF-extension or
     asset surface offline; the resulting single-clip
     blend graph is baked as clip=run.
   - Fox.glb skinned mesh + baked run clip: asset not
     vendored; own rig/clip, gait authored.
   - Ambient/cascade shadows: area fill + sun stand in. *)
#use "../../tools/glb.ml";;

let dir = Filename.dirname Sys.argv.(0)
let pi = 4.0 *. atan 1.0
let path f = Filename.concat dir f

type vec = float * float * float

let sub (a, b, c) (d, e, f) : vec = (a -. d, b -. e, c -. f)
let add (a, b, c) (d, e, f) : vec = (a +. d, b +. e, c +. f)
let scale s (a, b, c) : vec = (s *. a, s *. b, s *. c)
let dot (a, b, c) (d, e, f) = a *. d +. b *. e +. c *. f
let cross (a, b, c) (d, e, f) : vec =
  (b *. f -. c *. e, c *. d -. a *. f, a *. e -. b *. d)
let norm v =
  let l = sqrt (dot v v) in
  if l < 1e-12 then failwith "degenerate segment axis"
  else scale (1. /. l) v
let mid a b = scale 0.5 (add a b)

(* Ellipsoid segment a->b radius r (a = b gives a sphere). *)
let write_segment file a b r =
  let centre = mid a b in
  let axis = sub b a in
  let half = sqrt (dot axis axis) /. 2. in
  let u = if half < 1e-9 then (0., 0., 1.) else norm axis in
  let seed =
    if abs_float (dot u (0., 0., 1.)) > 0.9 then (1., 0., 0.)
    else (0., 0., 1.)
  in
  let v = norm (cross seed u) in
  let w = cross u v in
  let axial = if half < 1e-9 then r else half +. r *. 0.7 in
  let rings = 14 and segs = 20 in
  let vertex i j =
    let t = pi *. float i /. float rings in
    let s = 2. *. pi *. float j /. float segs in
    let radial = add (scale (cos s) v) (scale (sin s) w) in
    let pos =
      add centre
        (add (scale (cos t *. axial) u) (scale (sin t *. r) radial))
    in
    let normal =
      norm
        (add (scale (cos t /. axial) u) (scale (sin t /. r) radial))
    in
    (pos, normal)
  in
  let vertices =
    List.concat_map
      (fun i -> List.init segs (fun j -> vertex i j))
      (List.init (rings + 1) (fun i -> i))
  in
  let idx i j = i * segs + (j mod segs) in
  let triangles =
    List.concat_map
      (fun i ->
         List.concat_map
           (fun j ->
              [ (idx i j, idx (i + 1) j, idx (i + 1) (j + 1));
                (idx i j, idx (i + 1) (j + 1), idx i (j + 1)) ])
           (List.init segs (fun j -> j)))
      (List.init rings (fun i -> i))
  in
  Glb.write (path file) vertices triangles

(* Flat ground disc (cylinder, axis Z). *)
let write_disc file centre radius thick =
  let (cx, cy, cz) = centre in
  let segs = 36 in
  let rim i z =
    let t = 2. *. pi *. float i /. float segs in
    (cx +. radius *. cos t, cy +. radius *. sin t, z)
  in
  let top = cz +. thick /. 2. and bot = cz -. thick /. 2. in
  let vertices =
    ((cx, cy, top), (0., 0., 1.)) :: ((cx, cy, bot), (0., 0., -1.))
    :: List.concat_map
         (fun i ->
            let t = 2. *. pi *. float i /. float segs in
            let n = (cos t, sin t, 0.) in
            [ (rim i top, (0., 0., 1.)); (rim i bot, (0., 0., -1.));
              (rim i top, n); (rim i bot, n) ])
         (List.init segs (fun i -> i))
  in
  let top_i i = 2 + 4 * (i mod segs) in
  let bot_i i = 3 + 4 * (i mod segs) in
  let side_t i = 4 + 4 * (i mod segs) in
  let side_b i = 5 + 4 * (i mod segs) in
  let triangles =
    List.concat_map
      (fun i ->
         [ (0, top_i i, top_i (i + 1));
           (1, bot_i (i + 1), bot_i i);
           (side_b i, side_b (i + 1), side_t (i + 1));
           (side_b i, side_t (i + 1), side_t i) ])
      (List.init segs (fun i -> i))
  in
  Glb.write (path file) vertices triangles

let header = {|
# Bevy examples/gltf/gltf_extension_blend_graph.rs
# (MIT/Apache upstream): animated_mesh duplicated via
# GltfExtensionHandler -- on_gltf_node records animation
# roots, on_scene_completed builds BlendGraph from Fox
# clip 2 (run), labeled asset + AnimationToPlay on root,
# plays on repeat; green ground, dir light + ambient.
# humanoc form: procedural fox on custom skeleton, baked
# run clip (diagonal swing) via bob pose()/bind(), green
# ground disc; camera/light 1/100 upstream. Bevy Y-up ->
# bob Z-up (x,y,z)->(x,-z,y), fox faces -Y.
# BLOCKED: extension-handler hooks/labeled asset/
# AnimationToPlay (single-clip graph baked as clip=run),
# Fox.glb asset/clip (own rig, authored gait), ambient/
# cascades (area+sun stand in).
# Regenerate: (cd examples/gltf_gltf_extension_blend_graph && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/gltf_gltf_extension_blend_graph/gltf_gltf_extension_blend_graph.humanoc \
#     --out build/examples/gltf_gltf_extension_blend_graph --fast --size 854x480 \
#     --frames 150 --fps 30 --render gltf_gltf_extension_blend_graph.gif
|}

let () =
  write_disc "ground.glb" (0., 0., -0.03) 2.6 0.06;
  (* torso along Y, head at -Y *)
  write_segment "torso.glb" (0., 0.45, 0.62) (0., -0.30, 0.66) 0.30;
  write_segment "belly.glb" (0., 0.30, 0.48) (0., -0.20, 0.50) 0.26;
  write_segment "neck.glb" (0., -0.32, 0.66) (0., -0.52, 0.82) 0.20;
  write_segment "head.glb" (0., -0.55, 0.86) (0., -0.72, 0.88) 0.21;
  write_segment "snout.glb" (0., -0.74, 0.82) (0., -0.92, 0.78) 0.11;
  write_segment "nose.glb" (0., -0.96, 0.78) (0., -0.96, 0.78) 0.055;
  write_segment "ear_l.glb" (-0.13, -0.58, 1.02) (-0.16, -0.58, 1.20) 0.07;
  write_segment "ear_r.glb" (0.13, -0.58, 1.02) (0.16, -0.58, 1.20) 0.07;
  write_segment "tail1.glb" (0., 0.52, 0.66) (0., 0.78, 0.72) 0.13;
  write_segment "tail2.glb" (0., 0.78, 0.72) (0., 1.02, 0.62) 0.15;
  write_segment "tail3.glb" (0., 1.02, 0.62) (0., 1.18, 0.52) 0.11;
  let leg prefix x y =
    write_segment (prefix ^ "_upper.glb")
      (x, y, 0.55) (x, y, 0.30) 0.10;
    write_segment (prefix ^ "_lower.glb")
      (x, y, 0.30) (x, y -. 0.03, 0.08) 0.07;
    write_segment (prefix ^ "_paw.glb")
      (x, y -. 0.03, 0.05) (x, y -. 0.13, 0.04) 0.055
  in
  leg "fl" (-0.16) (-0.28);
  leg "fr" 0.16 (-0.28);
  leg "bl" (-0.17) 0.38;
  leg "br" 0.17 0.38;
  let oc =
    open_out (path "gltf_gltf_extension_blend_graph.humanoc")
  in
  output_string oc (String.sub header 1 (String.length header - 1));
  let line s = output_string oc (s ^ "\n") in
  List.iter line
    [ "schema=humanoc-project/1";
      "character_id=612";
      "topology=bevy-gltf-gltf-extension-blend-graph/1";
      "params_hash=gltf_gltf_extension_blend_graph";
      "height=1";
      "rig=custom";
      "ground=false";
      "background=0.12,0.12,0.14:0.5";
      "bone=root:-:0,0.45,0.55:0,0.25,0.58";
      "bone=spine:root:0,0.25,0.58:0,-0.05,0.62";
      "bone=chest:spine:0,-0.05,0.62:0,-0.32,0.64";
      "bone=neck:chest:0,-0.32,0.64:0,-0.52,0.82";
      "bone=head:neck:0,-0.52,0.82:0,-0.72,0.88";
      "bone=tail1:root:0,0.45,0.55:0,0.78,0.72";
      "bone=tail2:tail1:0,0.78,0.72:0,1.10,0.58";
      "bone=fl_upper:chest:-0.16,-0.28,0.55:-0.16,-0.28,0.30";
      "bone=fl_lower:fl_upper:-0.16,-0.28,0.30:-0.16,-0.31,0.08";
      "bone=fr_upper:chest:0.16,-0.28,0.55:0.16,-0.28,0.30";
      "bone=fr_lower:fr_upper:0.16,-0.28,0.30:0.16,-0.31,0.08";
      "bone=bl_upper:root:-0.17,0.38,0.55:-0.17,0.38,0.30";
      "bone=bl_lower:bl_upper:-0.17,0.38,0.30:-0.17,0.35,0.08";
      "bone=br_upper:root:0.17,0.38,0.55:0.17,0.38,0.30";
      "bone=br_lower:br_upper:0.17,0.38,0.30:0.17,0.35,0.08";
      "clip=run";
      "clipdecl=run:5";
      "clippose=run:fl_upper:-38,0,0:38,0,0";
      "clippose=run:br_upper:-38,0,0:38,0,0";
      "clippose=run:fr_upper:38,0,0:-38,0,0";
      "clippose=run:bl_upper:38,0,0:-38,0,0";
      "clippose=run:fl_lower:8,0,0:48,0,0";
      "clippose=run:br_lower:8,0,0:48,0,0";
      "clippose=run:fr_lower:48,0,0:8,0,0";
      "clippose=run:bl_lower:48,0,0:8,0,0";
      "clippose=run:spine:-5,0,0:5,0,0";
      "clippose=run:head:7,0,0:-7,0,0";
      "clippose=run:tail1:0,0,-14:0,0,14";
      "clippose=run:tail2:0,0,-20:0,0,20";
      "camera=1.35,-2.05,1.20:0,0,0.35:45";
      "light=sun:0.55,-0.45,-0.7:1,0.97,0.92:2.6";
      "light=area:0.6,-2.2,1.8:0,0,0.3:1,1,1:140:2.6,1.8";
      "part=ground:ground.glb:matte:0.3,0.5,0.3:root";
      "part=torso:torso.glb::0.85,0.42,0.13:spine";
      "part=belly:belly.glb::0.95,0.88,0.75:spine";
      "part=neck:neck.glb::0.85,0.42,0.13:neck";
      "part=head:head.glb::0.85,0.42,0.13:head";
      "part=snout:snout.glb::0.95,0.88,0.75:head";
      "part=nose:nose.glb::0.16,0.12,0.10:head";
      "part=ear_l:ear_l.glb::0.85,0.42,0.13:head";
      "part=ear_r:ear_r.glb::0.85,0.42,0.13:head";
      "part=tail1:tail1.glb::0.85,0.42,0.13:tail1";
      "part=tail2:tail2.glb::0.85,0.42,0.13:tail2";
      "part=tail3:tail3.glb::0.95,0.88,0.75:tail2";
      "part=fl_upper:fl_upper.glb::0.85,0.42,0.13:fl_upper";
      "part=fl_lower:fl_lower.glb::0.85,0.42,0.13:fl_lower";
      "part=fl_paw:fl_paw.glb::0.16,0.12,0.10:fl_lower";
      "part=fr_upper:fr_upper.glb::0.85,0.42,0.13:fr_upper";
      "part=fr_lower:fr_lower.glb::0.85,0.42,0.13:fr_lower";
      "part=fr_paw:fr_paw.glb::0.16,0.12,0.10:fr_lower";
      "part=bl_upper:bl_upper.glb::0.85,0.42,0.13:bl_upper";
      "part=bl_lower:bl_lower.glb::0.85,0.42,0.13:bl_lower";
      "part=bl_paw:bl_paw.glb::0.16,0.12,0.10:bl_lower";
      "part=br_upper:br_upper.glb::0.85,0.42,0.13:br_upper";
      "part=br_lower:br_lower.glb::0.85,0.42,0.13:br_lower";
      "part=br_paw:br_paw.glb::0.16,0.12,0.10:br_lower" ];
  close_out oc;
  print_endline "gltf_gltf_extension_blend_graph: parts + humanoc written"
