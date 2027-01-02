(* Bevy examples/audio/decodable.rs -> GLB parts (MIT/Apache upstream).
   custom audio source via the Decodable trait
   Semantics: Sampled sine points/bars (custom Decodable source generating samples) feed a decoder box, then speaker + arcs: source -> decode -> sink pipeline.
   BLOCKED: bob/project form has NO audio surface -- no Decodable trait, no sample generation/iteration, no sink; nothing is heard. Silent visualisation only.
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
  for i = 0 to 23 do
    let x = -4.6 +. float i *. 0.19 in
    let s = sin (float i *. 0.85) in
    (* i=0 sample is exactly 0: no bar (zero-length), as committed *)
    if abs_float s > 1e-9 then
      bar "cyan" (x,0.,1.7) (x,0.,1.7 +. 0.95*.s) 0.035;
    box "yellow" (x,0.,1.7 +. 0.95*.s) (0.14,0.14,0.14)
  done;
  arrow "white" (-0.1,0.,1.7) (0.75,0.,1.7) 0.05 0.16;
  box "panel" (1.75,0.,1.7) (1.7,0.9,1.7);
  text "green" (1.25,-0.5,1.45) (0.2,0.,0.) (0.,0.,0.3) 0.025 "DEC";
  arrow "white" (2.75,0.,1.7) (3.55,0.,1.7) 0.05 0.16;
  cone "green" (3.7,0.,1.7) (4.6,0.,1.7) 0.7;
  List.iter (fun r ->
    arc "green" (4.65,0.,1.7) r (1.,0.,0.) (0.,0.,1.)
      (-.pi/.3.) (pi/.3.) 0.04) [0.55;0.95];
  text "white" (-3.4,0.,3.6) (0.34,0.,0.) (0.,0.,0.48) 0.032
    "DECODABLE";
  Printf.printf "audio_decodable: %d glb parts written\n" (count ())
