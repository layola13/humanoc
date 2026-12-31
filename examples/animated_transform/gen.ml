(* Bevy examples/animation/animated_transform.rs
   semantic copy (MIT/Apache upstream): code-defined
   AnimationClip on Transform fields, 4 s repeat.
   Planet (Sphere r=0.5, srgb 0.8,0.7,0.6) translation
   curve through (1,0,1),(-1,0,1),(-1,0,-1),(1,0,-1),
   back to (1,0,1) at 1 s steps; child orbit_controller
   rotation about Y in quarter turns; its child
   satellite (Cuboid 0.5, srgb 0.3,0.9,0.3) at local
   (1.5,0,0) with scale pulsing 0.8<->1.2 every 0.5 s
   and its own Y rotation in quarter turns. Camera3d
   (-2,2.5,5) -> origin, PointLight (0,2.5,0)
   intensity 500000, ambient white 150.

   humanoc form: the entity hierarchy becomes a declared
   custom skeleton (rig=custom): orbit bone (vertical
   axis at origin) -> planet bone at radius sqrt(2) ->
   orbit_controller bone -> satellite bone at +1.5 x.
   Own clip "orbit" (4 s upstream; bob stretches it
   over the 150 render frames, one cycle per 5 s
   video, gif loops it)
   swings each bone about Z (bob up = Bevy Y): orbit
   0->180 deg, controller 0->180, satellite 0->180, so
   planet and satellite really travel/rotate via bob
   pose()/bind() every frame. A swing is
   a+(b-a)*(0.5-0.5cos(2pi t/seconds)): it eases to b
   at half period and back, so rotation reverses
   instead of continuing through 360 deg. Bevy Y-up ->
   bob Z-up (x,y,z)->(x,-z,y) for camera/light; planet
   starts at bob (sqrt2,0,0). Parts are GLB via
   tools/hb_geometry.ml (sphere = ellipsoid segment at a point,
   cube = write_box); generated .glb are gitignored.
   Run with cwd = this directory.

   BLOCKED / approximation (registered, not faked):
   - Translation curve (square path, UnevenSampleAuto-
     Curve interpolation): no translation-curve surface;
     planet orbits on a circle of radius sqrt(2) (the
     square's corner radius) driven by bone rotation.
   - Scale curve 0.8<->1.2 pulse: no scale surface in
     pose()/bind(); satellite keeps scale 1.
   - Continuous 360 deg rotation / seamless loop: swing
     eases there-and-back (180 deg and return), so
     direction reverses at half period; curve keyframe
     timing (1 s steps) becomes cosine easing.
   - animated_field!/AnimationTargetId/BlendGraph/
     AnimationPlayer: no such surface offline; bone
     names + clip= select the targets/clip directly.
   - Ambient 150 / point intensity units: area fill +
     bob-watt point stand in.
   - animated_ui.rs: UI, excluded per AGENTS.md, not
     implemented (registered here only). *)
#use "../../tools/hb_geometry.ml";;

let dir = Filename.dirname Sys.argv.(0)

(* Scene composition (bones/clip/camera/parts) lives in
   main.rt (Rattle ECS); geometry through hb_geometry:
   ellipsoid segments + disc + box primitives. *)
let write_segment file a b r =
  Hb_geometry.segment_scene (Filename.concat dir file) a b r 28 20

let write_disc file r =
  Hb_geometry.disc_scene (Filename.concat dir file)
    (0., 0., -0.01) r 0.02 40
let pi = 4.0 *. atan 1.0

type vec = float * float * float

let () =
  let r = sqrt 2. in
  (* planet sphere r=0.5 at (sqrt2,0,0); satellite cube
     0.5 at planet + (1.5,0,0) *)
  write_segment "planet.glb" (r, 0., 0.) (r, 0., 0.) 0.5;
  Hb_geometry.box_scene (Filename.concat dir "satellite.glb")
    (r +. 1.5, 0., 0.) (0.5, 0.5, 0.5) 0.;
  print_endline "animated_transform: glb parts written (scene in main.rt)"
