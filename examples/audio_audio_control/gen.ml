(* Bevy examples/audio/audio_control.rs -> GLB parts (MIT/Apache upstream).
   play audio and control it (AudioSink pause/mute/volume/speed/position)
   Semantics: Waveform with playhead, play triangle, pause bars, volume slider with knob, speed gauge with needle and mute cross visualise the AudioSink controls.
   BLOCKED: bob/project form has NO audio surface -- no AudioSink, pause/mute/volume/speed/position cannot act on any sound; keyboard control and UI text upstream not copied. Silent visualisation only.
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
  box "panel" (0.,0.4,1.7) (9.6,0.25,3.6);
  wave "cyan" (-4.2) 4.2 0.1 2.5 0.55 6. 0.04;
  bar "yellow" (-1.2,0.,1.8) (-1.2,0.,3.2) 0.045;
  sphere "yellow" (-1.2,0.,3.35) 0.13;
  polyline "green" [(-4.2,0.,0.55);(-4.2,0.,1.45);(-3.5,0.,1.0);
                    (-4.2,0.,0.55)] 0.05;
  box "white" (-2.75,0.,1.0) (0.22,0.15,0.9);
  box "white" (-2.35,0.,1.0) (0.22,0.15,0.9);
  bar "gray" (-1.5,0.,1.0) (1.5,0.,1.0) 0.05;
  bar "green" (-1.5,0.,1.0) (0.7,0.,1.0) 0.075;
  sphere "yellow" (0.7,0.,1.0) 0.17;
  arc "gray" (3.1,0.,0.75) 0.62 (1.,0.,0.) (0.,0.,1.) 0. pi 0.04;
  arrow "red" (3.1,0.,0.75) (3.55,0.,1.2) 0.04 0.12;
  bar "red" (4.25,0.,0.6) (4.75,0.,1.1) 0.05;
  bar "red" (4.25,0.,1.1) (4.75,0.,0.6) 0.05;
  text "white" (-4.4,0.,3.85) (0.3,0.,0.) (0.,0.,0.42) 0.03
    "AUDIO CONTROL";
  Printf.printf "audio_audio_control: %d glb parts written\n" (count ())
