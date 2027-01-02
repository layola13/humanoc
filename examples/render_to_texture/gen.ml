(* Bevy examples/3d/render_to_texture.rs -> GLB parts
   (MIT/Apache upstream). Semantics copied: main-pass
   Cuboid(4,4,4) at (0,0,1.5) rotated -PI/5 about X,
   PointLight (0,0,10) on layers 0+1, main Camera3d
   (0,0,15)->origin; those live in render_to_texture.humanoc.
   BLOCKED / approximation (registered, not faked):
   - RENDER TO TEXTURE ITSELF: first-pass camera
     (order=-1, white clear, RenderLayers layer 1,
     RenderTarget::Image 512x512 Rgba8Unorm) rendering
     the beige srgb(0.8,0.7,0.6) Cuboid(4) at (0,0,1),
     whose image becomes the main cube's
     base_color_texture. The .humanoc project form has
     exactly one camera= (duplicate is a loud error), no
     render-target/layer/texture/UV surface (preset+
     colour only, texture.rs precedent), and bob eval is
     one camera per pipe. So no texture is rendered or
     sampled. What the first pass would show -- a beige
     cube centred on white -- is rebuilt as geometry
     inlay on every main-cube face: white panel + beige
     square, slightly proud of the face. That is a
     stand-in for the texture image, not RTT.
   - rotator_system (inner cube rotate_x 1.5, rotate_z
     1.3 rad/s) and cube_rotator_system (outer rotate_x
     1.0, rotate_y 0.7 rad/s): no per-part animation
     surface; t=0 pose baked (outer -PI/5 tilt exact,
     inner cube axis-aligned in the inlay), 5 s video
     holds that frame.
   Bevy y-up -> bob z-up: (x,y,z) -> (x,-z,y) applied to
   centres and axes below. Parts are GLB (AGENTS.md
   default, not OBJ) via tools/hb_geometry.ml (hb_geometry); run with cwd =
   this directory; generated .glb parts are gitignored. *)
#use "../../tools/hb_geometry.ml";;

type vec = float * float * float

let add (a, b, c) (d, e, f) : vec = (a +. d, b +. e, c +. f)
let scale s (a, b, c) : vec = (s *. a, s *. b, s *. c)
let neg v = scale (-1.) v
let cross (a, b, c) (d, e, f) : vec =
  (b *. f -. c *. e, c *. d -. a *. f, a *. e -. b *. d)
let dot (a, b, c) (d, e, f) = a *. d +. b *. e +. c *. f

(* Oriented box via hb_geometry cuboid under --basis. A box is
   invariant under axis sign flips, so a left-handed axis triple
   flips its third axis to the right-handed basis hb_geometry
   requires -- same solid, no winding fix-up needed. *)
let oriented_box name centre ax ay az half =
  let az = if dot (cross ax ay) az < 0. then neg az else az in
  Hb_geometry.obox_scene (name ^ ".glb") centre (ax, ay, az) half

let () =
  let pi = 4.0 *. atan 1.0 in
  let a = -.pi /. 5. in
  let ca = cos a and sa = sin a in
  (* Bevy local axes after rot_x(-PI/5), mapped (x,-z,y):
     ex=(1,0,0); ey=(0,ca,sa)->(0,-sa,ca);
     ez=(0,-sa,ca)->(0,-ca,-sa) *)
  (* Representative rotation snapshot: the outer cube also
     rotates about Bevy Y at 0.7 rad/s, so a still frame
     generally shows three faces; bake yaw -0.6 rad about
     scene Z on top of the exact -PI/5 tilt (the old
     tilt-only pose showed one dominant top face, unlike
     the bevy.org rotating-cube preview). *)
  let yaw = -0.6 in
  let cy = cos yaw and sy = sin yaw in
  let rotz (x, y, z) = (x *. cy -. y *. sy, x *. sy +. y *. cy, z) in
  let ex = rotz (1., 0., 0.) in
  let ey = rotz (0., -.sa, ca) in
  let ez = rotz (0., -.ca, -.sa) in
  (* main cube centre Bevy (0,0,1.5) -> scene (0,-1.5,0) *)
  let centre = (0., -1.5, 0.) in
  oriented_box "main_cube" centre ex ey ez (2., 2., 2.);
  (* texture-image inlay on all 6 faces: white panel +
     beige square (the first-pass image), proud of face *)
  let face_dirs =
    [ ("px", ex, ey, ez); ("nx", neg ex, ey, ez);
      ("py", ey, ex, ez); ("ny", neg ey, ex, ez);
      ("pz", ez, ex, ey); ("nz", neg ez, ex, ey) ] in
  List.iter (fun (tag, dir, u, v) ->
    oriented_box ("panel_" ^ tag)
      (add centre (scale 2.02 dir)) u v dir (1.8, 1.8, 0.03);
    (* inset half-size: first-pass cube 4 wide at distance
       14 from its fov-45 camera fills 4/(2*14*tan(22.5deg))
       = 0.345 of the texture for the face alone; the
       first-pass cube also rotates, so its silhouette in
       the texture is wider -- 0.8 half-size here *)
    (* relief cube tilted on two axes, not a flat square:
       three shaded faces mimic the first-pass rotating
       cube inside the texture image (detail pass; the
       axis-aligned inset read as a flat beige square) *)
    let c1 = cos 0.55 and s1 = sin 0.55 in
    let c2 = cos 0.45 and s2 = sin 0.45 in
    let u2 = add (scale c1 u) (scale s1 dir) in
    let dir2 = add (scale (-.s1) u) (scale c1 dir) in
    let v2 = add (scale c2 v) (scale s2 dir2) in
    let dir3 = add (scale (-.s2) v) (scale c2 dir2) in
    oriented_box ("inset_" ^ tag)
      (add centre (scale 2.02 dir)) u2 v2 dir3 (0.75, 0.75, 0.75))
    face_dirs;
  print_endline "render_to_texture: 13 glb parts written"
