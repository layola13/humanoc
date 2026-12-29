(* Bevy examples/3d/lines.rs -> GLB parts (MIT/Apache upstream).
   Semantics copied exactly (Bevy coords, all z=0):
   - LineList, LinearRgba::GREEN, Transform x=-1.5: segments
     (0,0,0)->(1,1,0) and (1,1,0)->(1,0,0).
   - LineStrip, LinearRgba::BLUE, Transform x=+0.5: points
     (0,0,0) (1,1,0) (2,0,0) (2,1,0) (3,1,0) with indices
     [0,1,u16::MAX,2,3,4]; the primitive-restart index breaks
     the strip, so segments are 0->1, 2->3, 3->4 and there is
     deliberately NO segment 1->2. That gap is preserved here.
   - Camera3d (-2,2.5,5) looking at origin lives in
     lines.humanoc; upstream has no light (the custom
     LineMaterial shader outputs the uniform colour unlit).
   BLOCKED / approximation (registered, not faked): bob and the
   .humanoc project form have no PrimitiveTopology::LineList /
   LineStrip surface, no 1px line width and no custom WESL
   fragment shader (assets/shaders/line_material.wesl), so each
   segment is a thin neon bar of 0.03 world-unit square section
   centred on the segment (upstream 1px at this camera distance
   is ~0.01 world units; 0.03 keeps the bars legible at 480p --
   px width has no world-unit equivalent, cf. wireframe). The
   example is static upstream; the 5 s video is the same frame
   (project form has no camera-move/animation surface, so no
   camera push-in is faked).
   Bevy y-up -> bob z-up: (x,y,z) -> (x,-z,y); bar geometry
   below is built in scene Z-up coords from mapped endpoints.
   Default part format is GLB, not OBJ (AGENTS.md), via
   tools/glb.ml; run with cwd = this directory
   (tools/humanoc.ml does that on every build/render);
   generated .glb parts are gitignored, regenerated each run. *)
#use "../../tools/glb.ml";;

type vec3 = float * float * float

let sub (a, b, c) (d, e, f) : vec3 = (a -. d, b -. e, c -. f)
let add (a, b, c) (d, e, f) : vec3 = (a +. d, b +. e, c +. f)
let scale s (a, b, c) : vec3 = (s *. a, s *. b, s *. c)
let cross (a, b, c) (d, e, f) : vec3 =
  (b *. f -. c *. e, c *. d -. a *. f, a *. e -. b *. d)
let dot (a, b, c) (d, e, f) = a *. d +. b *. e +. c *. f

let normalize v =
  let l = sqrt (dot v v) in
  if l < 1e-12 then failwith "lines gen: zero-length segment"
  else scale (1. /. l) v

(* Bevy (x,y,z) -> scene Z-up (x,-z,y), plus the entity's
   Transform x offset. *)
let bevy dx (x, y, z) : vec3 = (x +. dx, -.z, y)

(* Square-section bar centred on segment a->b (scene coords),
   half-thickness [h]; 24 vertices, flat outward normals. *)
let write_bar path a b h =
  let u = normalize (sub b a) in
  (* any vector not parallel to u seeds the section frame *)
  let seed = if abs_float (dot u (0., 0., 1.)) < 0.9
             then (0., 0., 1.) else (0., 1., 0.) in
  let v = normalize (cross u seed) in
  let w = cross u v in
  let corner p sv sw =
    add p (add (scale (sv *. h) v) (scale (sw *. h) w)) in
  (* (outward normal, quad corners CCW from outside) *)
  let faces =
    [ (scale (-1.) u,
       [ corner a (-1.) (-1.); corner a 1. (-1.);
         corner a 1. 1.; corner a (-1.) 1. ]);
      (u,
       [ corner b (-1.) (-1.); corner b (-1.) 1.;
         corner b 1. 1.; corner b 1. (-1.) ]);
      (scale (-1.) v,
       [ corner a (-1.) (-1.); corner a (-1.) 1.;
         corner b (-1.) 1.; corner b (-1.) (-1.) ]);
      (v,
       [ corner a 1. (-1.); corner b 1. (-1.);
         corner b 1. 1.; corner a 1. 1. ]);
      (scale (-1.) w,
       [ corner a (-1.) (-1.); corner b (-1.) (-1.);
         corner b 1. (-1.); corner a 1. (-1.) ]);
      (w,
       [ corner a (-1.) 1.; corner a 1. 1.;
         corner b 1. 1.; corner b (-1.) 1. ]) ] in
  let vertices =
    List.concat_map
      (fun (n, quad) -> List.map (fun p -> (p, n)) quad) faces in
  let triangles =
    List.concat_map
      (fun f -> let b0 = 4 * f in
                [ (b0, b0 + 2, b0 + 1); (b0, b0 + 3, b0 + 2) ])
      [ 0; 1; 2; 3; 4; 5 ] in
  Glb.write path vertices triangles

let half = 0.015 (* 0.03 square section, see header *)

let () =
  (* LineList (green), entity offset x=-1.5 *)
  write_bar "list_seg0.glb"
    (bevy (-1.5) (0., 0., 0.)) (bevy (-1.5) (1., 1., 0.)) half;
  write_bar "list_seg1.glb"
    (bevy (-1.5) (1., 1., 0.)) (bevy (-1.5) (1., 0., 0.)) half;
  (* LineStrip (blue), entity offset x=+0.5, restart between
     point 1 and point 2: segments 0->1, 2->3, 3->4 only *)
  write_bar "strip_seg0.glb"
    (bevy 0.5 (0., 0., 0.)) (bevy 0.5 (1., 1., 0.)) half;
  write_bar "strip_seg1.glb"
    (bevy 0.5 (2., 0., 0.)) (bevy 0.5 (2., 1., 0.)) half;
  write_bar "strip_seg2.glb"
    (bevy 0.5 (2., 1., 0.)) (bevy 0.5 (3., 1., 0.)) half;
  print_endline "lines: 5 glb parts written"
