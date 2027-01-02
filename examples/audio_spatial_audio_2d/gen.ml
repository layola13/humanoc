(* Bevy examples/audio/spatial_audio_2d.rs -> GLB parts (MIT/Apache upstream).
   spatial audio with moving emitter in 2D
   Semantics: Top-down plane: listener at centre with L/R ear markers (SpatialListener gap), emitter on its orbit path, distance rings show attenuation/pan geometry. Upstream 2D scene shown as a ground plane in 3D.
   BLOCKED: bob/project form has NO audio surface -- no SpatialListener/SpatialAudioSink, no panning/attenuation, nothing is heard; emitter motion is a static orbit path (project form has no animation surface), keyboard movement + 2D sprite/UI upstream not copied (2D excluded). Silent visualisation only.
   Parts are GLB (AGENTS.md default, not OBJ) via hb_geometry;
   each primitive is its own part (intersecting components in
   one part fail bob verify: negative genus). gen.ml also
   scene/part list lives in main.rt.
   Run with cwd = this directory (tools/humanoc.ml does that
   on every build/render); generated .glb parts are gitignored.
   Scene coords are bob Z-up; static example -- 5 s video holds
   the frame (project form has no camera-move/animation key,
   so no motion is faked). *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;

(* Scene composition (camera/parts/palette) lives in
   main.rt (Rattle ECS); geometry through hb_geometry via
   the shared Stroke_scene vocabulary (one part per
   primitive, <colour>_<counter>.glb as committed). *)
open Stroke_scene

let () =
  ground_plate ();
  grid "gray" (0.,0.,0.02) 5. 3.5 1. 0.018;
  List.iter (fun r ->
    circle "cyan" (0.,0.,0.06) r (1.,0.,0.) (0.,1.,0.) 0.03)
    [1.4;2.4;3.4];
  sphere "white" (0.,0.,0.35) 0.38;
  box "green" (-0.85,0.,0.3) (0.34,0.34,0.34);
  box "red" (0.85,0.,0.3) (0.34,0.34,0.34);
  text "green" (-1.05,-1.15,0.05) (0.3,0.,0.) (0.,0.42,0.) 0.03 "L";
  text "red" (0.75,-1.15,0.05) (0.3,0.,0.) (0.,0.42,0.) 0.03 "R";
  circle "yellow" (0.,0.,0.1) 2.9 (1.,0.,0.) (0.,1.,0.) 0.04;
  let a = 0.7 in
  let e = (2.9*.cos a, 2.9*.sin a, 0.35) in
  sphere "yellow" e 0.34;
  bar "yellow" (0.,0.,0.35) e 0.03;
  text "white" (-3.2,3.9,0.05) (0.34,0.,0.) (0.,0.48,0.) 0.032
    "SPATIAL 2D";
  Printf.printf "audio_spatial_audio_2d: %d glb parts written\n" (count ())
