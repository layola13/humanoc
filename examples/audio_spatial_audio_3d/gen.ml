(* Bevy examples/audio/spatial_audio_3d.rs -> GLB parts (MIT/Apache upstream).
   spatial audio with moving emitter in 3D
   Semantics: Upstream semantics: SpatialListener gap=4 (ear indicator cubes), emitter sphere r=0.2 scaled up for legibility on a 3D orbit ring around the listener head, LOOP+spatial playback.
   BLOCKED: bob/project form has NO audio surface -- no SpatialListener/SpatialAudioSink, no 3D panning/attenuation, nothing is heard; emitter motion is a static orbit ring (no animation surface), keyboard movement/UI upstream not copied. Silent visualisation only.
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
  sphere "skin" (0.,0.,1.6) 0.75;
  box "green" (-2.,0.,1.6) (0.4,0.4,0.4);
  box "red" (2.,0.,1.6) (0.4,0.4,0.4);
  bar "cyan" (-2.,0.,1.6) (2.,0.,1.6) 0.03;
  text "green" (-2.25,0.,2.35) (0.3,0.,0.) (0.,0.,0.42) 0.03 "L";
  text "red" (1.95,0.,2.35) (0.3,0.,0.) (0.,0.,0.42) 0.03 "R";
  (* tilted orbit ring around listener *)
  let u = normalize (1.,0.,0.35) and v = normalize (0.,1.,-0.2) in
  circle "yellow" (0.,0.,1.6) 3.6 u v 0.04;
  let a = 0.9 in
  let e = add (0.,0.,1.6)
    (add (scale (3.6*.cos a) u) (scale (3.6*.sin a) v)) in
  sphere "yellow" e 0.34;
  bar "yellow" (0.,0.,1.6) e 0.03;
  List.iter (fun r ->
    circle "cyan" e r (1.,0.,0.) (0.,0.,1.) 0.03) [0.6;0.95];
  text "white" (-3.2,0.,4.6) (0.34,0.,0.) (0.,0.,0.48) 0.032
    "SPATIAL 3D";
  Printf.printf "audio_spatial_audio_3d: %d glb parts written\n" (count ())
