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
   Parts are GLB via tools/hb_geometry.ml; run with cwd = this
   directory; generated .glb parts are gitignored. This
   script also writes blend_graph.humanoc. *)
#use "../../tools/hb_geometry.ml";;

let dir = Filename.dirname Sys.argv.(0)

(* Scene composition (bones/clip/camera/parts) lives in
   main.rt (Rattle ECS); geometry through hb_geometry:
   ellipsoid segments + disc + box primitives. *)
let write_segment file a b r =
  Hb_geometry.segment_scene (Filename.concat dir file) a b r 16 12

let write_disc file r =
  Hb_geometry.disc_scene (Filename.concat dir file)
    (0., 0., -0.01) r 0.02 40
let pi = 4.0 *. atan 1.0
let s = 2.0 (* substitute fox scale, see header *)

type vec = float * float * float
let pt (x, y, z) : vec = (s *. x, s *. y, s *. z)

(* ellipsoid segment a->b, cross radius r (human_rig form) *)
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
  print_endline "blend_graph: glb parts written (scene in main.rt)"
