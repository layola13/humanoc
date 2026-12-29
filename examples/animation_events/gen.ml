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
   tools/glb.ml; generated .glb are gitignored. Run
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
     bloom 0.4 is the real bob bloom knob, its blur/
     threshold is bob's own algorithm.
   - animated_ui.rs: UI, excluded per AGENTS.md, not
     implemented (registered here only). *)
#use "../../tools/glb.ml";;

let dir = Filename.dirname Sys.argv.(0)

let project_header = {|
# Bevy examples/animation/animation_events.rs semantic
# copy (MIT/Apache bevy): 2s clip, SetMessage events
# at 0s HELLO/ALICE_BLUE and 1s BYE/CRIMSON, repeat;
# observer sets Text2d+colour, opacity fades by dt,
# Camera2d black clear, Bloom 0.4 NATURAL. humanoc
# form: text/2D excluded per AGENTS.md; two emissive
# panels (alice-blue left = HELLO, crimson right =
# BYE) on black, bloom=0.4, each bound to a bone in a
# custom skeleton, own clip message (stretched over
# 150 frames: one cycle per 5 s, spacing 2.5 s)
# swinging them
# in antiphase (event spacing 1s) really driving bob
# pose()/bind(). gen.ml writes this file.
# BLOCKED / approximation (registered, not faked):
# - Text2d glyphs/font: no text surface; panels stand
#   in, no letters rendered.
# - AnimationEvent observer: no event surface; swing
#   phase mirrors event spacing only.
# - Opacity fade: no material animation surface;
#   emissive constant.
# - Camera2d: front 3D camera stands in; bloom knob
#   is real, blur/threshold is bob's own.
# - animated_ui.rs: UI, excluded, registered only.
# Regenerate: (cd examples/animation_events && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/animation_events/animation_events.humanoc \
#     --out build/examples/animation_events --fast --size 854x480 \
#     --frames 150 --fps 30 --render animation_events.gif
|}

let () =
  Glb.write_box (Filename.concat dir "hello.glb")
    (-0.85, 0., 0.1) (1.4, 0.08, 0.7) 0.;
  Glb.write_box (Filename.concat dir "bye.glb")
    (0.85, 0., 0.1) (1.4, 0.08, 0.7) 0.;
  let oc =
    open_out (Filename.concat dir "animation_events.humanoc")
  in
  let line fmt = Printf.fprintf oc (fmt ^^ "\n") in
  output_string oc
    (String.sub project_header 1
       (String.length project_header - 1));
  line "schema=humanoc-project/1";
  line "character_id=75";
  line "topology=bevy-animation-events/1";
  line "params_hash=animation_events";
  line "height=1";
  line "rig=custom";
  line "ground=false";
  line "background=0,0,0";
  line "bloom=0.4";
  line "bone=root:-:0,0,-0.25:0,0,0.45";
  line "bone=hello:root:-0.85,0,-0.25:-0.85,0,0.45";
  line "bone=bye:root:0.85,0,-0.25:0.85,0,0.45";
  line "clip=message";
  line "clipdecl=message:2";
  line "clippose=message:hello:-25,0,0:25,0,0";
  line "clippose=message:bye:25,0,0:-25,0,0";
  line "camera=0,-4.4,0.35:0,0,0.1:45";
  line "light=area:0,-3,2:0,0,0:1,1,1:60:3,2";
  line "mat=hello;emissive=0.94,0.97,1;emission=2.2";
  line "mat=bye;emissive=0.86,0.08,0.24;emission=2.2";
  line "part=hello:hello.glb::0.94,0.97,1:hello";
  line "part=bye:bye.glb::0.86,0.08,0.24:bye";
  close_out oc;
  print_endline "animation_events: 2 parts + humanoc written"
