(* Bevy examples/audio/play_sound_effect.rs -> GLB parts (MIT/Apache upstream).
   play a sound effect in response to an event
   Semantics: Event trigger button, impact starburst and expanding rings at the emitter, speaker: event -> one-shot SFX spawn semantics.
   BLOCKED: bob/project form has NO audio surface -- no event-driven AudioPlayer spawn, no one-shot playback, nothing is heard; input event upstream not copied. Silent visualisation only.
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
  box "panel" (-3.6,0.,0.55) (1.8,1.4,1.1);
  sphere "red" (-3.6,0.,1.35) 0.42;
  arrow "white" (-2.5,0.,1.5) (-1.3,0.,1.9) 0.05 0.17;
  text "yellow" (-4.35,0.,2.5) (0.3,0.,0.) (0.,0.,0.42) 0.03 "EVENT";
  for i = 0 to 11 do
    let t = float i *. pi /. 6. in
    let r0 = 0.35 and r1 = if i mod 2 = 0 then 1.35 else 0.85 in
    bar "yellow" (0.2+.r0*.cos t, 0., 1.9+.r0*.sin t)
                 (0.2+.r1*.cos t, 0., 1.9+.r1*.sin t) 0.045
  done;
  sphere "red" (0.2,0.,1.9) 0.3;
  List.iter (fun r ->
    circle "cyan" (0.2,0.,1.9) r (1.,0.,0.) (0.,0.,1.) 0.035)
    [1.7;2.15];
  cone "cyan" (3.3,0.,1.9) (4.2,0.,1.9) 0.65;
  text "white" (2.9,0.,3.4) (0.42,0.,0.) (0.,0.,0.6) 0.035 "SFX";
  Printf.printf "audio_play_sound_effect: %d glb parts written\n" (count ())
