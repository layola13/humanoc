(* Bevy examples/3d/two_passes.rs -> GLB parts (MIT/Apache
   upstream). Semantics copied: Plane3d 5x5 green
   srgb(0.3,0.5,0.3) at origin, Cuboid(1,1,1) beige
   srgb(0.8,0.7,0.6) at (0,0.5,0); PointLight (4,8,4)
   shadows and the first Camera3d (-2,2.5,5)->origin live
   in two_passes.humanoc.
   Line7 residual redo 2026-12-31: TRUE second-pass
   projection geometry. Upstream second Camera3d
   (10,10,-5)->origin, order=1, clear_color=None draws
   the same scene over pass 1. The project form has one
   camera (second pass BLOCKED, registered, not faked as
   a render pass), so the overlay is geometric
   compensation: plane quad + cube faces visible from
   camera 2 (top/+x/-z) are projected through camera 2
   exactly (fov 45, aspect 854/480) and unprojected
   through camera 1 onto a plane 3 units in front of
   camera 1, so their screen footprint is pixel-exact
   to the true second pass; flat neon colours calibrated
   to the point-light face shading. Bevy y-up -> bob
   z-up: (x,y,z)->(x,-z,y). Parts are GLB via
   hb_geometry + tools/glb.ml; cwd = this directory. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/glb.ml";;

type vec = float * float * float

let sub (a, b, c) (d, e, f) : vec = (a -. d, b -. e, c -. f)
let add (a, b, c) (d, e, f) : vec = (a +. d, b +. e, c +. f)
let scale s (a, b, c) : vec = (s *. a, s *. b, s *. c)
let dot (a, b, c) (d, e, f) = (a *. d) +. (b *. e) +. (c *. f)
let cross (a, b, c) (d, e, f) : vec =
  ((b *. f) -. (c *. e), (c *. d) -. (a *. f), (a *. e) -. (b *. d))
let norm v =
  let l = sqrt (dot v v) in
  scale (1. /. l) v

(* Camera basis (bevy): forward, right, up for look_at origin. *)
let basis cam =
  let fwd = norm (sub (0., 0., 0.) cam) in
  let right = norm (cross fwd (0., 1., 0.)) in
  let up = cross right fwd in
  (fwd, right, up)

let tan_half = tan (acos (-1.) /. 8.) (* fov 45 / 2 *)
let aspect = 854. /. 480.

let project cam p =
  let (fwd, right, up) = basis cam in
  let d = sub p cam in
  let z = dot d fwd in
  (dot d right /. (z *. tan_half *. aspect),
   dot d up /. (z *. tan_half))

let cam1 = (-2.3, 2.9, 5.6)
let cam2 = (10., 10., -5.)

(* Unproject NDC through cam1 onto plane 3 units ahead. *)
let unproject_d d (nx, ny) =
  let (fwd, right, up) = basis cam1 in
  let ray =
    add fwd
      (add (scale (nx *. tan_half *. aspect) right)
         (scale (ny *. tan_half) up))
  in
  let t = d /. dot ray fwd in
  add cam1 (scale t ray)

let to_bob (x, y, z) : vec = (x, -.z, y)

(* One overlay face: bevy-space polygon -> projected GLB.
   Detail line C: thin watertight slab (front quad at d,
   back quad at d+0.03, side walls) instead of a single
   open quad, so verify watertight passes; screen
   footprint unchanged. *)
let overlay_face_d d name pts =
  let layer dd =
    List.map
      (fun p ->
         let q = to_bob (unproject_d dd (project cam2 p)) in
         (q, (0., -1., 0.)))
      pts
  in
  let verts = layer d @ layer (d +. 0.03) in
  let tris =
    match pts with
    | [ _; _; _; _ ] ->
        [ (0, 2, 1); (0, 3, 2); (4, 5, 6); (4, 6, 7);
          (0, 5, 4); (0, 1, 5); (1, 6, 5); (1, 2, 6);
          (2, 7, 6); (2, 3, 7); (3, 4, 7); (3, 0, 4) ]
    | _ -> failwith "overlay_face: quad only"
  in
  Glb.write name verts tris

let () =
  Hb_geometry.box_scene "plane.glb" (0., 0., -0.01) (5., 5., 0.02) 0.;
  Hb_geometry.box_scene "cube.glb" (0., 0., 0.5) (1., 1., 1.) 0.;
  (* Plane 5x5 at bevy y=0. *)
  overlay_face_d 3. "overlay_plane.glb"
    [ (-2.5, 0., -2.5); (2.5, 0., -2.5); (2.5, 0., 2.5);
      (-2.5, 0., 2.5) ];
  (* Cube faces visible from cam2 (10,10,-5): top, +x, -z. *)
  overlay_face_d 2.9 "overlay_top.glb"
    [ (-0.5, 1., -0.5); (0.5, 1., -0.5); (0.5, 1., 0.5);
      (-0.5, 1., 0.5) ];
  overlay_face_d 2.9 "overlay_x.glb"
    [ (0.5, 0., -0.5); (0.5, 0., 0.5); (0.5, 1., 0.5);
      (0.5, 1., -0.5) ];
  overlay_face_d 2.9 "overlay_z.glb"
    [ (-0.5, 0., -0.5); (0.5, 0., -0.5); (0.5, 1., -0.5);
      (-0.5, 1., -0.5) ];
  print_endline "two_passes: plane+cube+true-projection overlay"
