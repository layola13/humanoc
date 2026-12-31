(* Bevy examples/audio/audio.rs -> GLB parts (MIT/Apache upstream).
   load and play an audio file (AudioPlayer + PlaybackSettings::LOOP)
   Semantics: Speaker source, expanding sound arcs, equalizer bars and a loop ring visualise the looping AudioPlayer entity; waveform = decoded file content.
   BLOCKED: bob/project form has NO audio surface at all -- no AudioPlayer/AudioSink, no ogg decode, no playback, no sound is produced. This is a silent visualisation only, never claimed as audible. Asset file (sounds/Windless Slopes.ogg) not copied; UI text upstream not copied.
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
  box "ground" (0., 0.8, -0.06) (11., 5., 0.12);
  box "dark" (-2.6,0.,1.5) (1.6,1.2,3.0);
  cone "cyan" (-1.7,0.,1.5) (-0.6,0.,1.5) 0.85;
  sphere "yellow" (-1.55,0.,1.5) 0.26;
  List.iteri (fun i r ->
    arc "cyan" (-0.5,0.,1.5) r (1.,0.,0.) (0.,0.,1.)
      (-.pi/.3.) (pi/.3.) 0.045) [0.7;1.15;1.6];
  for i = 0 to 11 do
    let x = 1.6 +. float i *. 0.32 in
    let hgt = 0.5 +. 1.5 *. abs_float (sin (float i *. 1.7)) in
    box "green" (x,0.,hgt/.2.) (0.2,0.2,hgt)
  done;
  circle "yellow" (3.4,0.,3.1) 0.55 (1.,0.,0.) (0.,0.,1.) 0.04;
  arrow "yellow" (3.95,0.,3.1) (3.95,0.,3.75) 0.04 0.14;
  text "white" (-1.5,0.,4.0) (0.42,0.,0.) (0.,0.,0.6) 0.035 "AUDIO";
  text "white" (2.80,0.,2.14) (0.22,0.,0.) (0.,0.,0.32) 0.03 "LOOP";
  Printf.printf "audio_audio: %d glb parts written\n" (count ())
