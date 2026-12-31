(* Bevy examples/audio/pitch.rs -> GLB parts (MIT/Apache upstream).
   play a simple Pitch tone directly
   Semantics: Four sine waves of doubling frequency (220/440/880/1760 Hz rows) with log-height bars visualise Pitch::new(freq, duration) tones.
   BLOCKED: bob/project form has NO audio surface -- no Pitch asset, no tone synthesis, nothing is heard; key-triggered playback upstream not copied. Silent visualisation only.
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
  let rows = [("cyan",3.,"220"); ("green",6.,"440");
              ("yellow",12.,"880"); ("magenta",24.,"1760")] in
  List.iteri (fun i (name,cycles,label) ->
    let z = 0.8 +. float i *. 1.05 in
    wave name (-3.6) 2.6 0. z 0.34 cycles 0.035;
    text "white" (3.0,0.,z -. 0.22) (0.26,0.,0.) (0.,0.,0.4) 0.03 label;
    box name (-4.3,0.,z) (0.35,0.35,0.35)) rows;
  text "white" (-1.4,0.,4.72) (0.42,0.,0.) (0.,0.,0.6) 0.035 "PITCH";
  Printf.printf "audio_pitch: %d glb parts written\n" (count ())
