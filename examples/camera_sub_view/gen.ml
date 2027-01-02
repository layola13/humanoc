(* Bevy examples/3d/camera_sub_view.rs -> GLB parts
   (MIT/Apache upstream, attribution retained). Semantics
   copied: Plane3d 5x5 srgb(0.3,0.5,0.3), Cuboid 1x1x1
   srgb(0.8,0.7,0.6) at bevy (0,0.5,0), eight cameras at
   bevy (-2,2.5,5) looking at origin. The project form has
   exactly one camera, so the eight SubCameraView viewports
   are approximated as picture-in-picture panels in a plane
   facing the camera, laid out at the exact resize_viewports
   rects for an 854x480 window (small_height=96,
   small_width=106, large=424x384, small_dim=96):
     top row: PerspectiveStretched (0,0,96,96),
       PerspectiveMoving (106,0,96,96),
       PerspectiveControl (212,0,192,96),
       OrthographicStretched (424,0,96,96),
       OrthographicMoving (530,0,96,96),
       OrthographicControl (636,0,192,96);
     bottom: PerspectiveMain (0,96,424,384),
       OrthographicMain (424,96,424,384).
   Each panel holds a miniature plane+cube replica at the
   sub-view's crop/stretch (right/left-half crops put the
   cube at the panel edge stretched wide, moving views are
   zoomed crops, control views show the top half with the
   cube cut at the panel bottom). Registered approximation,
   not true multi-camera compositing. Camera bob
   C=(-2,-5,2.5) looking at origin, fov 45.
   Default part format is GLB, not OBJ (AGENTS.md), via
   tools/glb.ml; run with cwd = this directory
   (tools/humanoc.ml does that on every build/render);
   generated .glb parts are gitignored. Polygons are grouped
   by panel and colour into 48 single-component parts
   (bob verify fail-closes on multi-piece parts). *)
#use "../../tools/glb.ml";;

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

(* Screen px (854x480, y down) + depth z toward scene ->
   world. Panels sit 3.2 units in front of the camera;
   half-height 3.2*tan(22.5)=1.325, half-width x854/480. *)
let panel_point px py z =
  let x = ((px /. 854. *. 2.) -. 1.) *. 2.358 *. (3.2 +. z) /. 3.2 in
  let y = (1. -. (py /. 480. *. 2.)) *. 1.325 *. (3.2 +. z) /. 3.2 in
  add cam
    (add (scale (3.2 +. z) fwd)
       (add (scale x right) (scale y up)))

(* Colour buckets: name -> (verts, tris) accumulated. *)
let buckets : (string, (vec * vec) list ref * (int * int * int) list ref)
    Hashtbl.t = Hashtbl.create 8

let bucket name =
  match Hashtbl.find_opt buckets name with
  | Some b -> b
  | None ->
      let b = (ref [], ref []) in
      Hashtbl.add buckets name b; b

(* Flat polygon prism from screen-px points (clockwise on
   screen), extruded 0.25 toward the scene so colour layers
   intersect instead of almost-touching (bob verify
   fail-closes on small gaps between parts). *)
let poly name z pts =
  let (verts, tris) = bucket name in
  let base = List.length !verts in
  let n = scale (-1.) fwd in
  verts := !verts
    @ List.map (fun (px, py) -> (panel_point px py z, n)) pts
    @ List.map (fun (px, py) -> (panel_point px py (z +. 0.25), fwd)) pts;
  let m = List.length pts in
  for i = 1 to m - 2 do
    tris := (base, base + i + 1, base + i) :: !tris;
    tris := (base + m, base + m + i, base + m + i + 1) :: !tris
  done;
  for i = 0 to m - 1 do
    let j = (i + 1) mod m in
    tris := (base + i, base + m + j, base + m + i) :: !tris;
    tris := (base + i, base + j, base + m + j) :: !tris
  done

let rect name z x y w h =
  poly name z [ (x, y); (x +. w, y); (x +. w, y +. h); (x, y +. h) ]

(* One viewport replica. Cube centre/size and plane horizon
   are relative to the panel rect; [ortho] draws the plane
   as a parallelogram instead of a perspective trapezoid. *)
let view idx x y w h ~ortho ~cube_cx ~cube_cy ~cube_w ~cube_h ~plane_top =
  (* detail B: light frame ring (full rect) + inset bg so
     each viewport reads as a separate window; adjacent
     panel prisms must not share edges *)
  rect (Printf.sprintf "view%d_frame" idx) 0.10 x y w h;
  rect (Printf.sprintf "view%d_bg" idx) 0.09 (x +. 3.) (y +. 3.) (w -. 6.) (h -. 6.);
  let py = y +. (h *. plane_top) in
  if ortho then
    poly (Printf.sprintf "view%d_plane" idx) 0.06
      [ (x +. (w *. 0.26), py); (x +. (w *. 0.90), py);
        (x +. (w *. 0.76), y +. h); (x +. (w *. 0.10), y +. h) ]
  else
    poly (Printf.sprintf "view%d_plane" idx) 0.06
      [ (x +. (w *. 0.24), py); (x +. (w *. 0.76), py);
        (x +. (w *. 0.90), y +. h); (x +. (w *. 0.10), y +. h) ];
  (* horizon edge strip: plane far edge reads against bg *)
  rect (Printf.sprintf "view%d_plane_edge" idx) 0.045
    (x +. (w *. 0.24)) (py -. 1.5) (w *. 0.52) 3.;
  let cw0 = w *. cube_w and ch0 = h *. cube_h in
  (* detail B: clip cube rect to panel interior: panel
     geometry has no viewport clipping, so stretched /
     control crops must be truncated here, not spill
     onto neighbouring windows *)
  let cx = max (x +. 3.) (x +. (w *. cube_cx) -. (cw0 /. 2.)) in
  let cy = max (y +. 10.) (y +. (h *. cube_cy) -. (ch0 /. 2.)) in
  let cw = min cw0 (x +. w -. 3. -. cx) in
  let ch = min ch0 (y +. h -. 3. -. cy) in
  (* contact shadow under the cube *)
  poly (Printf.sprintf "view%d_shadow" idx) 0.03
    [ (cx -. (cw *. 0.15), cy +. ch); (cx +. (cw *. 1.25), cy +. ch);
      (cx +. (cw *. 1.05), cy +. (ch *. 1.12));
      (cx -. (cw *. 0.35), cy +. (ch *. 1.12)) ];
  let dx = max 2. (min (cw *. 0.28) (cx -. x -. 3.))
  and dy = max 2. (min (ch *. 0.28) (cy -. y -. 3.)) in
  (* left face, top face, front face (camera at -x in bevy) *)
  poly (Printf.sprintf "view%d_cube_side" idx) 0.0
    [ (cx, cy); (cx, cy +. ch);
      (cx -. dx, cy +. ch -. dy); (cx -. dx, cy -. dy) ];
  poly (Printf.sprintf "view%d_cube_top" idx) (-0.03)
    [ (cx, cy); (cx -. dx, cy -. dy);
      (cx +. cw -. dx, cy -. dy); (cx +. cw, cy) ];
  (* dark outline plate behind front face: cube edge read *)
  rect (Printf.sprintf "view%d_cube_edge" idx) (-0.04)
    (cx -. 2.) (cy -. 2.) (cw +. 4.) (ch +. 4.);
  rect (Printf.sprintf "view%d_cube_front" idx) (-0.06) cx cy cw ch

let () =
  (* bottom large mains *)
  view 0 0. 96. 424. 384. ~ortho:false ~cube_cx:0.50 ~cube_cy:0.46
    ~cube_w:0.23 ~cube_h:0.25 ~plane_top:0.56;
  view 1 424. 96. 424. 384. ~ortho:true ~cube_cx:0.50 ~cube_cy:0.44
    ~cube_w:0.26 ~cube_h:0.28 ~plane_top:0.52;
  (* top row smalls, resize_viewports order *)
  view 2 0. 0. 96. 96. ~ortho:false ~cube_cx:0.14 ~cube_cy:0.46
    ~cube_w:0.50 ~cube_h:0.44 ~plane_top:0.56;
  view 3 106. 0. 96. 96. ~ortho:false ~cube_cx:0.50 ~cube_cy:0.45
    ~cube_w:0.52 ~cube_h:0.52 ~plane_top:0.62;
  view 4 212. 0. 192. 96. ~ortho:false ~cube_cx:0.50 ~cube_cy:0.88
    ~cube_w:0.21 ~cube_h:0.52 ~plane_top:0.86;
  view 5 424. 0. 96. 96. ~ortho:true ~cube_cx:0.86 ~cube_cy:0.44
    ~cube_w:0.50 ~cube_h:0.44 ~plane_top:0.54;
  view 6 530. 0. 96. 96. ~ortho:true ~cube_cx:0.50 ~cube_cy:0.44
    ~cube_w:0.54 ~cube_h:0.54 ~plane_top:0.62;
  view 7 636. 0. 192. 96. ~ortho:true ~cube_cx:0.50 ~cube_cy:0.86
    ~cube_w:0.24 ~cube_h:0.52 ~plane_top:0.84;
  Hashtbl.iter
    (fun name (verts, tris) ->
      Glb.write (name ^ ".glb") !verts !tris)
    buckets;
  print_endline "camera_sub_view: 8 viewport panels, 72 parts"
