(* Bevy examples/3d/split_screen.rs -> GLB parts (MIT/Apache
   upstream). Semantics copied: Plane3d 100x100 green
   srgb(0.3,0.5,0.3) at origin; DirectionalLight
   (euler ZYX 0,1,-PI/4, shadows, 2 cascades) and the
   Player 1 Camera3d (0,200,-150)->origin live in
   split_screen.humanoc.
   BLOCKED / approximation (registered, not faked):
   - SPLIT SCREEN ITSELF: four Camera3d (Player 1
     (0,200,-150), Player 2 (150,150,50), Player 3
     (100,150,-150), Player 4 (-100,80,150), all
     ->origin, order 0..3) each with a half-window
     Viewport quadrant, resized on WindowResized. The
     .humanoc project form has exactly one camera= line
     (a second is a loud duplicate-key error) and bob
     eval is one camera / full frame per pipe: no
     viewport surface. Only Player 1's view is rendered
     full-frame; the other three cameras are registered
     here, not composited or faked.
   - Fox.glb (animated, CC-BY PixelMannen/Asobo): asset
     + skeletal animation blocked (no glTF asset/texture
     or clip surface in project form; contact_shadows
     precedent). A procedural low-poly fox stand-in from
     boxes (orange body/head/ears/tail, white snout and
     tail tip, dark legs; ~80 long, ~41 tall on the
     100x100 plane, matching the upstream model's huge
     scale) holds the origin pose; it is NOT the asset.
   - Feathers UI (Player N labels, </> rotate buttons,
     UiTargetCamera, rotate_around +-0.1 rad): UI is
     excluded per AGENTS.md; interaction blocked.
   Bevy y-up -> bob z-up: (x,y,z) -> (x,-z,y); fox parts
   below are scene coords directly, body along x with
   head toward +x (the asset's spine runs along +x, so
   Player 1 sees the side profile). Plane gets 0.5
   thickness, top at z=0.
   Parts are GLB (AGENTS.md default, not OBJ) via
   tools/hb_geometry.ml (hb_geometry); run with cwd = this directory;
   generated .glb parts are gitignored. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/glb.ml";;

let box name centre size = Hb_geometry.box_scene (name ^ ".glb") centre size 0.

(* Quadrant panels (2026-12-30 similarity redo): one camera
   in the project form, so the four half-window viewports are
   approximated as picture-in-picture panels facing the
   Player 1 camera, each holding a miniature green-plane +
   fox replica at that player's facing/scale (camera_sub_view
   precedent). Registered approximation, not true viewport
   compositing. Camera C=(0,150,200) looking at origin;
   panels 160 units in front, half-height 66.3, half-width
   117.9 at fov 45 / 854x480. *)
type vec = float * float * float
let add (a,b,c) (d,e,f) : vec = (a+.d, b+.e, c+.f)
let scale s (a,b,c) : vec = (s*.a, s*.b, s*.c)
let cross (a,b,c) (d,e,f) : vec =
  ((b*.f)-.(c*.e), (c*.d)-.(a*.f), (a*.e)-.(b*.d))
let norm v =
  let (a,b,c) = v in
  let l = sqrt ((a*.a)+.(b*.b)+.(c*.c)) in
  scale (1. /. l) v

let cam : vec = (0., 150., 200.)
let fwd = norm (0., -150., -200.)
let right = norm (cross fwd (0., 0., 1.))
let up = cross right fwd

let panel_point x y z =
  add cam
    (add (scale (160. +. z) fwd)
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


(* Flat polygon prism in panel coords (plane diamond, fox
   tail, shadow): points are (x, y) panel-local, extruded
   0.4 toward the scene. *)
let write_poly_basis name pts z =
  let n = List.length pts in
  let front = List.map (fun (x, y) -> panel_point x y z) pts in
  let back = List.map (fun (x, y) -> panel_point x y (z +. 0.4)) pts in
  let fn = scale (-1.) fwd and bn = fwd in
  let verts =
    List.map (fun p -> (p, fn)) front @ List.map (fun p -> (p, bn)) back in
  let tris = ref [] in
  for i = 1 to n - 2 do
    tris := (0, i + 1, i) :: (n, n + i, n + i + 1) :: !tris
  done;
  for i = 0 to n - 1 do
    let j = (i + 1) mod n in
    tris := (i, j, n + j) :: (i, n + j, n + i) :: !tris
  done;
  Glb.write name verts !tris

(* (cx, cy, head_dir, fox_scale) per quadrant *)
let quadrants =
  [ (-59., 33.15, 1., 1.0); (59., 33.15, -1., 0.85);
    (-59., -33.15, 1., 0.9); (59., -33.15, -1., 1.1) ]

let () =
  box "plane" (0., 0., -0.25) (100., 100., 0.5);
  (* procedural fox stand-in, scene coords, head +x *)
  box "fox_body" (0., 0., 15.) (36., 12., 14.);
  box "fox_head" (25., 0., 25.) (14., 14., 14.);
  box "fox_snout" (35., 0., 22.) (10., 7., 7.);
  box "fox_ear_l" (23., -4.5, 36.) (4., 4., 10.);
  box "fox_ear_r" (23., 4.5, 36.) (4., 4., 10.);
  box "fox_leg_fl" (13., -4.5, 5.) (4.5, 4.5, 10.);
  box "fox_leg_fr" (13., 4.5, 5.) (4.5, 4.5, 10.);
  box "fox_leg_bl" (-13., -4.5, 5.) (4.5, 4.5, 10.);
  box "fox_leg_br" (-13., 4.5, 5.) (4.5, 4.5, 10.);
  box "fox_tail_a" (-23., 0., 19.) (15., 9., 9.);
  box "fox_tail_b" (-33., 0., 26.) (13., 8., 8.);
  box "fox_tail_tip" (-41., 0., 31.) (10., 7., 7.);
  List.iteri
    (fun i (cx, cy, dir, s) ->
      let p suffix = Printf.sprintf "q%d_%s.glb" i suffix in
      write_box_basis (p "bg") (cx, cy, 0.4) (116., 64.5, 0.4);
      (* green plane as a perspective diamond *)
      write_poly_basis (p "plane")
        (List.rev [ (cx -. 52., cy -. 31.); (cx +. 52., cy -. 31.);
          (cx +. 34., cy -. 6.); (cx -. 34., cy -. 6.) ]) 0.;
      write_poly_basis (p "shadow")
        (List.rev [ (cx -. (34. *. s), cy -. 18.); (cx +. (34. *. s), cy -. 18.);
          (cx +. (26. *. s), cy -. 12.); (cx -. (26. *. s), cy -. 12.) ])
        (-0.2);
      write_box_basis (p "leg_f")
        (cx +. (dir *. 16. *. s), cy -. (10. *. s), -0.4)
        (5. *. s, 11. *. s, 0.4);
      write_box_basis (p "leg_b")
        (cx -. (dir *. 16. *. s), cy -. (10. *. s), -0.4)
        (5. *. s, 11. *. s, 0.4);
      write_box_basis (p "body") (cx, cy -. (1. *. s), -0.8)
        (44. *. s, 13. *. s, 0.4);
      write_poly_basis (p "tail")
        (let pts = [ (cx -. (dir *. 20. *. s), cy +. (2. *. s));
          (cx -. (dir *. 40. *. s), cy +. (14. *. s));
          (cx -. (dir *. 34. *. s), cy +. (18. *. s));
          (cx -. (dir *. 18. *. s), cy +. (7. *. s)) ] in
         if dir < 0. then List.rev pts else pts) (-0.8);
      write_box_basis (p "head")
        (cx +. (dir *. 28. *. s), cy +. (7. *. s), -0.8)
        (14. *. s, 14. *. s, 0.4);
      write_box_basis (p "ear")
        (cx +. (dir *. 24. *. s), cy +. (17. *. s), -0.8)
        (4. *. s, 7. *. s, 0.4);
      write_box_basis (p "snout")
        (cx +. (dir *. 38. *. s), cy +. (4. *. s), -0.8)
        (8. *. s, 5. *. s, 0.4))
    quadrants;

  print_endline "split_screen: 53 glb parts written"
