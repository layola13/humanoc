(* Bevy examples/3d/light_textures.rs -> GLB parts (MIT/Apache
   upstream). Semantics copied, default state: silver Cuboid
   3x3x3 at origin rotated rotate_y(pi/3) (rotating 0.02 rad/
   frame upstream), inside an inverted silver Cuboid 13x13x13
   room; camera bevy (0,2.5,9) -> origin; SpotLight at bevy
   (6,1,2) -> origin, colour srgb(1,1,0.8), intensity 1e7,
   inner = outer angle 0.25 rad, shadows on, modulated by
   SpotLightTexture torch_spotlight_texture.png (the default
   selected/shown light); DirectionalLight at bevy (8,8,4) ->
   origin, illuminance CLEAR_SUNRISE = 400 lux with NO texture
   in this state (its caustic texture + AMBIENT_DAYLIGHT only
   apply when the directional light is selected/shown; the
   point light with faces cubemap texture starts hidden);
   yellow gizmo cone outlines the spotlight.
   Equivalence: bob/project form has sun/point/area lights only
   (no spot shape, no light textures -- spotlight example
   precedent). A light texture is angular modulation of the
   beam; here that modulation is done physically: a point
   light inside a square housing tube (aperture half-angle
   atan(0.3/1.2) = 0.245 rad ~ outer_angle 0.25) shining
   through a gobo grid of blocker bars at the aperture, so bob
   path tracing casts the patterned beam/shadow for real. The
   pattern is a grid, not the torch PNG (no texture surface);
   the housing/gobo are visible geometry at frame right where
   upstream draws only the gizmo cone (kept as yellow edge
   bars on the housing). This script also writes
   light_textures.humanoc (bloom_3d precedent).
   Bevy Y-up -> bob Z-up: (x,y,z) -> (x,-z,y); parts below are
   already in bob scene coordinates. The room's front wall is
   omitted (upstream inverted cube is backface-culled from the
   camera outside it; bob has no culling, a solid front wall
   would block the view).
   Parts are GLB (AGENTS.md default, not OBJ) via tools/glb.ml;
   run with cwd = this directory:
     (cd examples/light_textures && ocaml gen.ml)
   Generated .glb parts are gitignored, regenerated every render. *)
#use "../../tools/glb.ml";;

type vec = float * float * float

let add (a, b, c) (d, e, f) : vec = (a +. d, b +. e, c +. f)
let sub (a, b, c) (d, e, f) : vec = (a -. d, b -. e, c -. f)
let scale s (a, b, c) : vec = (s *. a, s *. b, s *. c)
let cross (a, b, c) (d, e, f) : vec =
  (b *. f -. c *. e, c *. d -. a *. f, a *. e -. b *. d)
let dot (a, b, c) (d, e, f) = a *. d +. b *. e +. c *. f
let norm v =
  let l = sqrt (dot v v) in
  if l < 1e-12 then failwith "light_textures: zero vector"
  else scale (1. /. l) v

(* Oriented box part: centre + three (axis, half-extent) pairs,
   axes orthonormal. 24 vertices, flat outward normals. *)
let obox name centre (u, hu) (v, hv) (w, hw) =
  (* face table below assumes a right-handed (u,v,w) frame *)
  let (v, hv), (w, hw) =
    if dot (cross u v) w < 0. then ((w, hw), (v, hv))
    else ((v, hv), (w, hw)) in
  let corner su sv sw =
    add centre (add (scale (su *. hu) u)
                  (add (scale (sv *. hv) v) (scale (sw *. hw) w))) in
  (* (normal, quad corners CCW from outside) in (u,v,w) frame *)
  let faces =
    [ (scale (-1.) w,
       [ (-1., -1., -1.); (-1., 1., -1.); (1., 1., -1.); (1., -1., -1.) ]);
      (w,
       [ (-1., -1., 1.); (1., -1., 1.); (1., 1., 1.); (-1., 1., 1.) ]);
      (scale (-1.) v,
       [ (-1., -1., -1.); (1., -1., -1.); (1., -1., 1.); (-1., -1., 1.) ]);
      (v,
       [ (-1., 1., -1.); (-1., 1., 1.); (1., 1., 1.); (1., 1., -1.) ]);
      (scale (-1.) u,
       [ (-1., -1., -1.); (-1., -1., 1.); (-1., 1., 1.); (-1., 1., -1.) ]);
      (u,
       [ (1., -1., -1.); (1., 1., -1.); (1., 1., 1.); (1., -1., 1.) ]) ] in
  let vertices =
    List.concat_map
      (fun (n, quad) ->
         List.map (fun (su, sv, sw) -> (corner su sv sw, n)) quad)
      faces in
  let triangles =
    List.concat_map
      (fun f -> let b = 4 * f in [ (b, b + 1, b + 2); (b, b + 2, b + 3) ])
      [ 0; 1; 2; 3; 4; 5 ] in
  Glb.write name vertices triangles

let header = {|
# Bevy examples/3d/light_textures.rs semantic copy (MIT/Apache
# bevy), default state: silver 3x3x3 cube at origin rotate_y
# (pi/3) inside inverted silver 13x13x13 room; camera bevy
# (0,2.5,9)->origin fov 45; SpotLight bevy (6,1,2)->origin
# colour (1,1,0.8) intensity 1e7 inner=outer=0.25 rad with
# SpotLightTexture torch_spotlight_texture.png (default shown
# light); DirectionalLight bevy (8,8,4)->origin illuminance
# CLEAR_SUNRISE 400 lux, texture removed in this state (caustic
# texture + AMBIENT_DAYLIGHT only when selected); point light
# with faces cubemap texture starts hidden; yellow gizmo cone.
# Bevy Y-up -> bob Z-up: (x,y,z)->(x,-z,y); geometry baked into
# GLB parts by gen.ml (which also writes this file).
# Equivalence / blocked, not faked:
# - Spot shape + light texture: bob/project form has sun/
#   point/area only, no spot, no textures. Angular modulation
#   is done physically instead: point light (6,-2,1) inside a
#   square housing tube, aperture half-angle atan(0.3/1.2)=
#   0.245 rad ~ outer_angle 0.25, shining through a gobo grid
#   of blocker bars at the aperture; bob path tracing casts
#   the patterned beam for real. Pattern is a grid, not the
#   torch PNG; housing/gobo are visible geometry at frame
#   right (upstream shows only the gizmo cone, kept here as
#   yellow neon edge bars on the housing).
# - Directional fill -> bob sun along bevy (8,8,4)->origin
#   direction, power calibrated (400 lux has no bob unit).
# - Room front wall omitted: upstream inverted cube relies on
#   backface culling from outside; bob does not cull.
# - Cube rotation 0.02 rad/frame, drag-to-move/scale/roll,
#   radio UI + number inputs (feathers/UI excluded), point/
#   directional texture modes: static project, t=0 snapshot,
#   blocked. NotShadowCaster on non-cube meshes: no bob
#   equivalent, housing/gobo do cast (that is the mechanism).
# Regenerate: (cd examples/light_textures && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/light_textures/light_textures.humanoc \
#     --out build/examples/light_textures --fast --size 854x480 \
#     --frames 150 --fps 30 --render light_textures.gif
schema=humanoc-project/1
character_id=20
topology=bevy-light-textures/1
params_hash=light_textures
rig=none
camera=0,-9,2.5:0,0,0:45
light=sun:-0.816,0.408,-0.408:1,1,1:0.85
light=point:6,-2,1:1,1,0.8:900:0.03
part=cube:cube.glb:matte:0.75,0.75,0.78
part=room_floor:room_floor.glb:matte:0.72,0.72,0.75
part=room_ceiling:room_ceiling.glb:matte:0.72,0.72,0.75
part=room_back:room_back.glb:matte:0.72,0.72,0.75
part=room_left:room_left.glb:matte:0.72,0.72,0.75
part=room_right:room_right.glb:matte:0.72,0.72,0.75
part=housing_top:housing_top.glb:matte:0.08,0.08,0.09
part=housing_bottom:housing_bottom.glb:matte:0.08,0.08,0.09
part=housing_side_a:housing_side_a.glb:matte:0.08,0.08,0.09
part=housing_side_b:housing_side_b.glb:matte:0.08,0.08,0.09
part=housing_back:housing_back.glb:matte:0.08,0.08,0.09
part=gobo_v0:gobo_v0.glb:matte:0.05,0.05,0.05
part=gobo_v1:gobo_v1.glb:matte:0.05,0.05,0.05
part=gobo_v2:gobo_v2.glb:matte:0.05,0.05,0.05
part=gobo_h0:gobo_h0.glb:matte:0.05,0.05,0.05
part=gobo_h1:gobo_h1.glb:matte:0.05,0.05,0.05
part=gobo_h2:gobo_h2.glb:matte:0.05,0.05,0.05
part=gizmo_0:gizmo_0.glb:neon:1,0.85,0.1
part=gizmo_1:gizmo_1.glb:neon:1,0.85,0.1
part=gizmo_2:gizmo_2.glb:neon:1,0.85,0.1
part=gizmo_3:gizmo_3.glb:neon:1,0.85,0.1
|}

let () =
  let oc = open_out "light_textures.humanoc" in
  output_string oc (String.sub header 1 (String.length header - 1));
  close_out oc;
  (* silver cube 3^3, bevy rotate_y(pi/3) = bob rotate_z(60) *)
  Glb.write_box "cube.glb" (0., 0., 0.) (3., 3., 3.) 60.;
  (* inverted 13^3 room as 5 solid walls (front omitted) *)
  Glb.write_box "room_floor.glb" (0., 0., -6.6) (13., 13., 0.2) 0.;
  Glb.write_box "room_ceiling.glb" (0., 0., 6.6) (13., 13., 0.2) 0.;
  Glb.write_box "room_back.glb" (0., 6.6, 0.) (13., 0.2, 13.) 0.;
  Glb.write_box "room_left.glb" (-6.6, 0., 0.) (0.2, 13., 13.) 0.;
  Glb.write_box "room_right.glb" (6.6, 0., 0.) (0.2, 13., 13.) 0.;
  (* spotlight housing: point light at bevy (6,1,2) -> bob
     (6,-2,1), beam axis d toward origin *)
  let s = (6., -2., 1.) in
  let d = norm (scale (-1.) s) in
  let u = norm (cross d (0., 0., 1.)) in
  let v = cross u d in
  (* tube panels: from 0.25 behind the light to the aperture
     1.2 ahead, square section half-width 0.3 *)
  let tube_centre = add s (scale 0.475 d) in
  let panel name radial tangent =
    obox name (add tube_centre (scale 0.3 radial))
      (d, 0.725) (tangent, 0.33) (radial, 0.03) in
  panel "housing_top.glb" v u;
  panel "housing_bottom.glb" (scale (-1.) v) u;
  panel "housing_side_a.glb" u v;
  panel "housing_side_b.glb" (scale (-1.) u) v;
  (* back cap behind the light *)
  obox "housing_back.glb" (add s (scale (-0.28) d))
    (u, 0.33) (v, 0.33) (d, 0.03);
  (* gobo grid at the aperture plane (1.2 ahead of the light):
     bars at offsets -0.18/0/0.18, thickness 0.055; the beam
     pattern magnifies ~4x by the cube, like a torch texture *)
  let g = add s (scale 1.2 d) in
  List.iteri (fun i off ->
    obox (Printf.sprintf "gobo_v%d.glb" i)
      (add g (scale off u)) (v, 0.3) (u, 0.0275) (d, 0.03);
    obox (Printf.sprintf "gobo_h%d.glb" i)
      (add g (scale off v)) (u, 0.3) (v, 0.0275) (d, 0.03))
    [ -0.18; 0.; 0.18 ];
  (* yellow gizmo cone edges along the housing corners *)
  List.iteri (fun i (su, sv) ->
    let corner = add (scale (su *. 0.33) u) (scale (sv *. 0.33) v) in
    obox (Printf.sprintf "gizmo_%d.glb" i)
      (add tube_centre corner) (d, 0.725) (u, 0.012) (v, 0.012))
    [ (1., 1.); (1., -1.); (-1., 1.); (-1., -1.) ];
  print_endline "light_textures: 21 parts"
