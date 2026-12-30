(* Bevy examples/3d/camera_sub_view.rs -> GLB parts
   (MIT/Apache upstream, attribution retained). Semantics
   copied: Plane3d 5x5 srgb(0.3,0.5,0.3); Cuboid 1x1x1
   srgb(0.8,0.7,0.6) at bevy (0,0.5,0); the eight
   SubCameraView cameras / viewports live in / are
   registered blocked in camera_sub_view.humanoc (the
   project form has exactly one camera). Bevy y-up -> bob
   z-up (x,y,z)->(x,-z,y): plane is a thin box centred
   (0,0,-0.01) size (5,5,0.02), cube centred (0,0,0.5).
   Default part format is GLB, not OBJ (AGENTS.md), via
   tools/hb_geometry.ml (hb_geometry cuboid); run with cwd = this directory
   (tools/humanoc.ml does that on every build/render);
   generated .glb parts are gitignored. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/glb.ml";;

(* Sub-view PiP panels (2026-12-30 P1 redo): the project
   form has one camera, so the eight SubCameraView
   viewports are approximated as picture-in-picture panels
   floating in a plane facing the camera, each holding a
   miniature plane+cube replica at the sub-view's stretch.
   Registered approximation, not true multi-camera
   compositing. Camera C=(-2,-5,2.5) looking at origin. *)
type vec = float * float * float
let add (a,b,c) (d,e,f) : vec = (a+.d, b+.e, c+.f)
let scale s (a,b,c) : vec = (s*.a, s*.b, s*.c)
let cross (a,b,c) (d,e,f) : vec =
  ((b*.f)-.(c*.e), (c*.d)-.(a*.f), (a*.e)-.(b*.d))
let norm v =
  let (a,b,c) = v in
  let l = sqrt ((a*.a)+.(b*.b)+.(c*.c)) in
  scale (1. /. l) v

let cam : vec = (-2., -5., 2.5)
let fwd = norm (2., 5., -2.5)
let right = norm (cross fwd (0., 0., 1.))
let up = cross right fwd

(* panel-local (x right, y up, z toward scene) -> world;
   panels sit 3.2 units in front of the camera *)
let panel_point x y z =
  add cam
    (add (scale (3.2 +. z) fwd)
       (add (scale x right) (scale y up)))

let write_box_basis name centre (sx, sy, sz) =
  let (cx, cy, cz) = centre in
  let corner dx dy dz =
    panel_point (cx +. dx) (cy +. dy) (cz +. dz) in
  let hx = sx /. 2. and hy = sy /. 2. and hz = sz /. 2. in
  let faces =
    [ ((0.,0.,-1.), [(-.hx,-.hy,-.hz); (hx,-.hy,-.hz); (hx,hy,-.hz); (-.hx,hy,-.hz)]);
      ((0.,0.,1.), [(hx,-.hy,hz); (-.hx,-.hy,hz); (-.hx,hy,hz); (hx,hy,hz)]);
      ((-1.,0.,0.), [(-.hx,-.hy,hz); (-.hx,-.hy,-.hz); (-.hx,hy,-.hz); (-.hx,hy,hz)]);
      ((1.,0.,0.), [(hx,-.hy,-.hz); (hx,-.hy,hz); (hx,hy,hz); (hx,hy,-.hz)]);
      ((0.,-1.,0.), [(-.hx,-.hy,hz); (hx,-.hy,hz); (hx,-.hy,-.hz); (-.hx,-.hy,-.hz)]);
      ((0.,1.,0.), [(-.hx,hy,-.hz); (hx,hy,-.hz); (hx,hy,hz); (-.hx,hy,hz)]) ]
  in
  let verts = ref [] and tris = ref [] and next = ref 0 in
  List.iter
    (fun ((nx, ny, nz), quad) ->
      let n =
        add (scale nx right) (add (scale ny up) (scale nz fwd)) in
      verts :=
        !verts
        @ List.map (fun (dx, dy, dz) -> (corner dx dy dz, n)) quad;
      tris :=
        (!next, !next + 1, !next + 2)
        :: (!next, !next + 2, !next + 3) :: !tris;
      next := !next + 4)
    faces;
  Glb.write name !verts !tris

(* panel layout in camera space; half-extents at dist 3.2,
   fov 45: half-height 1.33, half-width 2.36.
   (cx, cy, w, h, cube_w, cube_h) *)
let panels =
  [ (1.18, 0., 2.36, 2.65, 0.85, 0.55);   (* right stretched *)
    (0., 0.99, 4.72, 0.68, 0.34, 0.34);   (* top control *)
    (-0.85, -0.85, 1.15, 0.85, 0.30, 0.30); (* small moving *)
    (1.55, -0.92, 1.05, 0.75, 0.34, 0.34) ] (* ortho inset *)

let () =
  Hb_geometry.box_scene "plane.glb" (0., 0., -0.01) (5., 5., 0.02) 0.;
  Hb_geometry.box_scene "cube.glb" (0., 0., 0.5) (1., 1., 1.) 0.;
  List.iteri
    (fun i (cx, cy, w, h, cw, ch) ->
      write_box_basis
        (Printf.sprintf "panel_bg_%d.glb" i)
        (cx, cy, 0.02) (w, h, 0.02);
      write_box_basis
        (Printf.sprintf "panel_plane_%d.glb" i)
        (cx, cy -. (h *. 0.32), 0.) (w *. 0.92, h *. 0.30, 0.02);
      write_box_basis
        (Printf.sprintf "panel_cube_%d.glb" i)
        (cx, cy -. (h *. 0.08), -0.06) (cw, ch, 0.10))
    panels;
  print_endline "camera_sub_view: plane + cube + 4 PiP panels"
