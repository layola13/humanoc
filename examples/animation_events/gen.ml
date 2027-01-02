(* Bevy examples/animation/animation_events.rs semantic
   copy (MIT/Apache upstream): a 2 s AnimationClip with
   SetMessage animation events at 0.0 s ("HELLO",
   ALICE_BLUE) and 1.0 s ("BYE", CRIMSON), played on
   repeat; an observer sets a Text2d (font 119 px) and
   its colour, a system fades text opacity by dt each
   frame, Camera2d with black clear colour and Bloom
   intensity 0.4 (NATURAL).

   humanoc form: text/2D is UI-class and excluded per
   AGENTS.md, so the message becomes two emissive 3D
   panels on a black background with bloom=0.4: alice-
   blue panel left (HELLO), crimson panel right (BYE),
   each bound to its own bone in a declared custom
   skeleton. Own clip "message" (2 s = upstream clip
   duration; bob stretches it over the 150 frames, so
   one alternation cycle fills the 5 s video and the
   event spacing stretches to 2.5 s) swings the
   panels in antiphase about X (hello -25->25 deg, bye
   25->-25), so the alternation timing of the two
   events (1 s apart) is really driven by bob
   pose()/bind() every frame. Panels are GLB boxes via
   tools/hb_geometry.ml (hb_geometry cuboid); generated .glb are gitignored. Run
   with cwd = this directory.

   BLOCKED / approximation (registered, not faked):
   - Text2d glyphs "HELLO"/"BYE" + font: text/UI
     excluded, no text surface; coloured panels stand
     in for the two messages, no letters are rendered.
   - AnimationEvent/SetMessage observer: no event
     surface offline; nothing fires at 0/1 s, the swing
     phase only mirrors the event spacing.
   - Opacity fade (alpha -= dt): no per-frame material
     animation surface; emissive strength is constant.
   - Camera2d: approximated by a front 3D camera;
     bloom 0.8 is the real bob bloom knob, its blur/
     threshold is bob's own algorithm.
   - animated_ui.rs: UI, excluded per AGENTS.md, not
     implemented (registered here only). *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;

(* Scene composition (bones/clip/camera/parts) lives in
   main.rt (Rattle ECS); this script only generates the two
   panel GLBs through hb_geometry. *)
let dir = Filename.dirname Sys.argv.(0)

let () =
  (* Detail-pool batch A (2026-12-31): one centred message as
     upstream (t=0 HELLO frame); no panels, no BYE. Stroke
     letters (Text2d glyphs blocked) centred on origin:
     5 glyphs x 0.42 step, height 0.65. *)
  ignore dir;
  Stroke_scene.text "hellotxt" (-1.3, -0.07, -0.325) (0.42, 0., 0.) (0., 0., 0.65) 0.04 "HELLO";
  print_endline "animation_events: HELLO stroke parts written"
