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
   tools/glb.ml (sphere = ellipsoid segment at a point,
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
#use "../../tools/glb.ml";;

let dir = Filename.dirname Sys.argv.(0)
let pi = 4.0 *. atan 1.0

type vec = float * float * float

let sub (a, b, c) (d, e, f) : vec = (a -. d, b -. e, c -. f)
let add (a, b, c) (d, e, f) : vec = (a +. d, b +. e, c +. f)
let scale s (a, b, c) : vec = (s *. a, s *. b, s *. c)
let dot (a, b, c) (d, e, f) = a *. d +. b *. e +. c *. f
let cross (a, b, c) (d, e, f) : vec =
  (b *. f -. c *. e, c *. d -. a *. f, a *. e -. b *. d)
let norm v =
  let l = sqrt (dot v v) in
  if l < 1e-12 then failwith "degenerate segment axis"
  else scale (1. /. l) v
let mid a b = scale 0.5 (add a b)

(* ellipsoid segment (human_rig form); a = b gives a sphere *)
let write_segment file a b r =
  let centre = mid a b in
  let axis = sub b a in
  let half = sqrt (dot axis axis) /. 2. in
  let u = if half < 1e-9 then (0., 0., 1.) else norm axis in
  let seed = if abs_float (dot u (0., 0., 1.)) > 0.9
    then (1., 0., 0.) else (0., 0., 1.) in
  let v = norm (cross seed u) in
  let w = cross u v in
  let axial = if half < 1e-9 then r else half +. r *. 0.7 in
  let rings = 16 and segs = 24 in
  let vertex i j =
    let t = pi *. float i /. float rings in
    let s = 2. *. pi *. float j /. float segs in
    let radial = add (scale (cos s) v) (scale (sin s) w) in
    let pos =
      add centre
        (add (scale (cos t *. axial) u)
           (scale (sin t *. r) radial))
    in
    let normal =
      norm (add (scale (cos t /. axial) u)
              (scale (sin t /. r) radial))
    in
    (pos, normal)
  in
  let vertices =
    List.concat_map
      (fun i -> List.init segs (fun j -> vertex i j))
      (List.init (rings + 1) (fun i -> i))
  in
  let idx i j = i * segs + (j mod segs) in
  let triangles =
    List.concat_map
      (fun i ->
         List.concat_map
           (fun j ->
              [ (idx i j, idx (i + 1) j, idx (i + 1) (j + 1));
                (idx i j, idx (i + 1) (j + 1), idx i (j + 1)) ])
           (List.init segs (fun j -> j)))
      (List.init rings (fun i -> i))
  in
  Glb.write (Filename.concat dir file) vertices triangles

let project_header = {|
# Bevy examples/animation/animated_transform.rs
# semantic copy (MIT/Apache bevy): 4s code-defined clip
# on Transform fields, repeat. Planet sphere r=0.5
# srgb(0.8,0.7,0.6) translation square (1,0,1)->
# (-1,0,1)->(-1,0,-1)->(1,0,-1)->(1,0,1); child
# orbit_controller Y rotation quarter turns; satellite
# cuboid 0.5 srgb(0.3,0.9,0.3) at local (1.5,0,0),
# scale 0.8<->1.2 every 0.5s + own Y rotation.
# Camera3d (-2,2.5,5)->origin fov 45, point light
# (0,2.5,0), ambient 150. humanoc form: hierarchy as
# custom skeleton orbit->planet->orbit_controller->
# satellite, own clip orbit (stretched over 150
# frames: one cycle per 5 s video) swinging each bone
# 0->180deg about bob Z (=Bevy Y), really driving
# pose()/bind(). Bevy Y-up -> bob Z-up (x,y,z)->
# (x,-z,y). gen.ml writes this file.
# BLOCKED / approximation (registered, not faked):
# - Translation square path: no translation-curve
#   surface; planet circles at radius sqrt(2) (corner
#   radius) via bone rotation.
# - Scale pulse 0.8<->1.2: no scale surface; scale 1.
# - Continuous 360deg/seamless loop: swing eases
#   there-and-back, direction reverses at half period;
#   1s keyframe steps become cosine easing.
# - animated_field/TargetId/BlendGraph/Player: no
#   surface offline; bones + clip= select directly.
# - Ambient 150 / point units: area fill + bob point.
# - ground=false: upstream clear colour only.
# - animated_ui.rs: UI, excluded, registered only.
# Regenerate: (cd examples/animated_transform && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/animated_transform/animated_transform.humanoc \
#     --out build/examples/animated_transform --fast --size 854x480 \
#     --frames 150 --fps 30 --render animated_transform.gif
|}

let () =
  let r = sqrt 2. in
  (* planet sphere r=0.5 at (sqrt2,0,0); satellite cube
     0.5 at planet + (1.5,0,0) *)
  write_segment "planet.glb" (r, 0., 0.) (r, 0., 0.) 0.5;
  Glb.write_box (Filename.concat dir "satellite.glb")
    (r +. 1.5, 0., 0.) (0.5, 0.5, 0.5) 0.;
  let oc =
    open_out (Filename.concat dir "animated_transform.humanoc")
  in
  let line fmt = Printf.fprintf oc (fmt ^^ "\n") in
  output_string oc
    (String.sub project_header 1
       (String.length project_header - 1));
  line "schema=humanoc-project/1";
  line "character_id=74";
  line "topology=bevy-animated-transform/1";
  line "params_hash=animated_transform";
  line "height=1";
  line "rig=custom";
  line "ground=false";
  line "bone=orbit:-:0,0,-0.5:0,0,0.5";
  line "bone=planet:orbit:%.6g,0,-0.5:%.6g,0,0.5" r r;
  line "bone=orbit_controller:planet:%.6g,0,-0.5:%.6g,0,0.5"
    r r;
  line "bone=satellite:orbit_controller:%.6g,0,-0.5:%.6g,0,0.5"
    (r +. 1.5) (r +. 1.5);
  line "clip=orbit";
  line "clipdecl=orbit:4";
  line "clippose=orbit:orbit:0,0,0:0,0,180";
  line "clippose=orbit:orbit_controller:0,0,0:0,0,180";
  line "clippose=orbit:satellite:0,0,0:0,0,180";
  line "camera=-2,-5,2.5:0,0,0:45";
  line "light=point:0,0,2.5:1,1,1:90:0.05";
  line "light=area:-1,-4,3:0,0,0:1,1,1:160:4,3";
  line "part=planet:planet.glb::0.8,0.7,0.6:planet";
  line "part=satellite:satellite.glb::0.3,0.9,0.3:satellite";
  close_out oc;
  print_endline
    "animated_transform: 2 parts + humanoc written"
