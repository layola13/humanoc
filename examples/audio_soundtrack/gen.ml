(* Bevy examples/audio/soundtrack.rs -> GLB parts (MIT/Apache upstream).
   different soundtracks per game state with crossfade
   Semantics: Two state tracks (calm/battle waveforms) with opposite fade envelopes crossing in the middle visualise state-driven soundtrack crossfade.
   BLOCKED: bob/project form has NO audio surface -- no state-driven AudioPlayer, no volume fade in/out, nothing is heard; game-state input/UI upstream not copied. Silent visualisation only.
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
  box "panel" (-3.4,0.3,3.0) (3.4,0.25,1.5);
  box "panel" (3.4,0.3,3.0) (3.4,0.25,1.5);
  text "cyan" (-4.55,0.,2.8) (0.3,0.,0.) (0.,0.,0.42) 0.03 "CALM";
  text "red" (2.35,0.,2.8) (0.3,0.,0.) (0.,0.,0.42) 0.03 "BATTLE";
  wave "cyan" (-4.8) 4.8 0. 1.55 0.5 5. 0.04;
  wave "red" (-4.8) 4.8 0. 0.75 0.32 14. 0.035;
  (* fade envelopes: calm down, battle up, crossing at centre *)
  polyline "cyan" [(-4.8,0.,2.25);(-1.2,0.,2.25);(1.2,0.,0.35);
                   (4.8,0.,0.35)] 0.04;
  polyline "red" [(-4.8,0.,0.35);(-1.2,0.,0.35);(1.2,0.,2.25);
                  (4.8,0.,2.25)] 0.04;
  bar "yellow" (0.,0.,0.25) (0.,0.,2.4) 0.04;
  sphere "yellow" (0.,0.,1.3) 0.14;
  text "white" (-2.6,0.,4.25) (0.34,0.,0.) (0.,0.,0.48) 0.032
    "SOUNDTRACK";
  Printf.printf "audio_soundtrack: %d glb parts written\n" (count ())
