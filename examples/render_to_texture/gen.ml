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
   default, not OBJ) via tools/glb.ml; run with cwd =
   this directory; generated .glb parts are gitignored. *)
#use "../../tools/glb.ml";;

type vec = float * float * float

let add (a, b, c) (d, e, f) : vec = (a +. d, b +. e, c +. f)
let scale s (a, b, c) : vec = (s *. a, s *. b, s *. c)
let neg v = scale (-1.) v

(* oriented box: centre + three unit axes (scene frame) +
   half sizes; winding fixed by signed-volume check *)
let oriented_box name centre ax ay az (hx, hy, hz) =
  let corner sx sy sz =
    add centre (add (scale (sx *. hx) ax)
                  (add (scale (sy *. hy) ay) (scale (sz *. hz) az))) in
  let faces =
    [ (neg az, [ corner (-1.) (-1.) (-1.); corner (-1.) 1. (-1.);
                 corner 1. 1. (-1.); corner 1. (-1.) (-1.) ]);
      (az, [ corner (-1.) (-1.) 1.; corner 1. (-1.) 1.;
             corner 1. 1. 1.; corner (-1.) 1. 1. ]);
      (neg ay, [ corner (-1.) (-1.) (-1.); corner 1. (-1.) (-1.);
                 corner 1. (-1.) 1.; corner (-1.) (-1.) 1. ]);
      (ay, [ corner (-1.) 1. (-1.); corner (-1.) 1. 1.;
             corner 1. 1. 1.; corner 1. 1. (-1.) ]);
      (neg ax, [ corner (-1.) (-1.) (-1.); corner (-1.) (-1.) 1.;
                 corner (-1.) 1. 1.; corner (-1.) 1. (-1.) ]);
      (ax, [ corner 1. (-1.) (-1.); corner 1. 1. (-1.);
             corner 1. 1. 1.; corner 1. (-1.) 1. ]) ] in
  let vertices =
    List.concat_map (fun (n, quad) -> List.map (fun p -> (p, n)) quad)
      faces in
  let tris =
    List.concat_map (fun f -> let b = 4 * f in
      [ (b, b + 1, b + 2); (b, b + 2, b + 3) ]) [ 0; 1; 2; 3; 4; 5 ] in
  let vs = Array.of_list (List.map fst vertices) in
  let vol = List.fold_left (fun acc (a, b, c) ->
    let (ax, ay, az) = vs.(a) and (bx, by, bz) = vs.(b)
    and (cx, cy, cz) = vs.(c) in
    acc +. (ax *. (by *. cz -. bz *. cy)
            -. ay *. (bx *. cz -. bz *. cx)
            +. az *. (bx *. cy -. by *. cx)) /. 6.) 0. tris in
  let tris = if vol < 0.
    then List.map (fun (a, b, c) -> (a, c, b)) tris else tris in
  Glb.write (name ^ ".glb") vertices tris

let () =
  let pi = 4.0 *. atan 1.0 in
  let a = -.pi /. 5. in
  let ca = cos a and sa = sin a in
  (* Bevy local axes after rot_x(-PI/5), mapped (x,-z,y):
     ex=(1,0,0); ey=(0,ca,sa)->(0,-sa,ca);
     ez=(0,-sa,ca)->(0,-ca,-sa) *)
  let ex = (1., 0., 0.) in
  let ey = (0., -.sa, ca) in
  let ez = (0., -.ca, -.sa) in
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
       = 0.345 of the texture, so 0.345*1.8 = 0.62 here *)
    oriented_box ("inset_" ^ tag)
      (add centre (scale 2.07 dir)) u v dir (0.62, 0.62, 0.03))
    face_dirs;
  print_endline "render_to_texture: 13 glb parts written"
