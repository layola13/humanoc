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
   - Fox.glb (animated, CC-BY PixelMannen/Asobo):
     2026-12-31 asset audit B rechecked -- true Fox load
     exists (mirror preset=gltf) but per-quadrant true
     fox needs viewport compositing (blocked above);
     quadrant panels hold projected silhouettes (below).
     Skeletal animation blocked. Procedural fox from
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
   panel coords are at 160 units in front (half-height
   66.3, half-width 117.9 at fov 45 / 854x480), placed
   at half scale / 80 units by panel_point. *)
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
    (add (scale (80. +. (0.5 *. z)) fwd)
       (add (scale (0.5 *. x) right) (scale (0.5 *. y) up)))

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


(* Flat polygon prisms in panel coords, several disjoint
   polygons per part (fox silhouette pieces), extruded 0.3
   toward the scene. Winding normalised to CCW in panel
   (right, up) coords so the camera-facing side is front
   regardless of the projecting camera's handedness. *)
let signed_area pts =
  let rec go acc = function
    | (x1, y1) :: ((x2, y2) :: _ as rest) ->
        go (acc +. ((x2 -. x1) *. (y2 +. y1))) rest
    | [ (x1, y1) ] ->
        let (x0, y0) = List.hd pts in
        acc +. ((x0 -. x1) *. (y0 +. y1))
    | [] -> acc
  in
  go 0. pts

let write_polys_basis name polys z =
  let verts = ref [] and tris = ref [] and next = ref 0 in
  List.iter
    (fun pts0 ->
      let pts =
        if signed_area pts0 < 0. then List.rev pts0 else pts0 in
      let n = List.length pts in
      let front = List.map (fun (x, y) -> panel_point x y z) pts in
      let back =
        List.map (fun (x, y) -> panel_point x y (z +. 0.3)) pts in
      let fn = scale (-1.) fwd and bn = fwd in
      verts :=
        !verts
        @ List.map (fun p -> (p, fn)) front
        @ List.map (fun p -> (p, bn)) back;
      let b = !next in
      for i = 1 to n - 2 do
        tris :=
          (b, b + i + 1, b + i)
          :: (b + n, b + n + i, b + n + i + 1) :: !tris
      done;
      for i = 0 to n - 1 do
        let j = (i + 1) mod n in
        tris :=
          (b + i, b + j, b + n + j)
          :: (b + i, b + n + j, b + n + i) :: !tris
      done;
      next := b + (2 * n))
    polys;
  Glb.write name !verts !tris

(* True per-player projection (2026-12-30 line2 redo,
   87 -> >=90): each quadrant panel is the player's own
   Camera3d view of the upstream scene, computed here --
   eye positions from split_screen.rs, looking at origin,
   fov pi/4, viewport aspect 854/480 (half-window
   quadrant). The 100x100 plane corners and every fox
   silhouette vertex (fox-local Bevy coords: u = +x head
   direction, v = +y height, w = z lateral; fox ~100
   long, ~50 to ear tip, matching the asset's scale on
   the 100 plane) are projected through that camera into
   panel coords, so plane-diamond shape, fox facing,
   foreshortening and subject size per quadrant are the
   upstream ones, not hand-tuned. Panels tile the frame
   (half-extents 117.9 x 66.3 in panel coords, fov 45).
   Still PiP panels, not true viewport
   compositing (blocked, registered in main.rt). *)
let players =
  [ (0., 200., -150.); (150., 150., 50.);
    (100., 150., -150.); (-100., 80., 150.) ]

let project eye (cx, cy) (px, py, pz) =
  let (ex, ey, ez) = eye in
  let zc = norm (ex, ey, ez) in
  let xc = norm (cross (0., 1., 0.) zc) in
  let yc = cross zc xc in
  let d = (px -. ex, py -. ey, pz -. ez) in
  let dot (a, b, c) (e, f, g) = (a *. e) +. (b *. f) +. (c *. g) in
  let cz = -.dot d zc in
  let tanf = 0.41421356 (* tan(pi/8), fov pi/4 *) in
  let nx = dot d xc /. (cz *. tanf *. (854. /. 480.)) in
  let ny = dot d yc /. (cz *. tanf) in
  (cx +. (nx *. 58.95), cy +. (ny *. 33.14))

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
    (fun i eye ->
      let cx = if i mod 2 = 0 then -58.95 else 58.95 in
      let cy = if i < 2 then 33.14 else -33.14 in
      let p suffix = Printf.sprintf "q%d_%s.glb" i suffix in
      let pr pt = project eye (cx, cy) pt in
      let poly w pts =
        List.map (fun (u, v) -> pr (u, v, w)) pts in
      let (_, _, ez) = eye in
      let near = if ez >= 0. then 6. else -6. in
      let far = -.near in
      (* quadrant background in 4 cells, each kept just
         inside the frame: a background triangle crossing
         the frame edge is culled whole by bob (black
         triangle, verified 2026-12-30), so cells are
         0.15 short of their pitch, ~1px seams *)
      List.iteri
        (fun k (ox, oy) ->
          write_polys_basis
            (p (if k = 0 then "bg" else Printf.sprintf "bg%d" (k + 1)))
            [ [ (cx +. ox +. 29.3, cy +. oy -. 16.4);
                (cx +. ox +. 29.3, cy +. oy +. 16.4);
                (cx +. ox -. 29.3, cy +. oy +. 16.4);
                (cx +. ox -. 29.3, cy +. oy -. 16.4) ] ]
            (0.4 +. (0.02 *. float_of_int i)))
        [ (-29.45, -16.55); (29.45, -16.55);
          (-29.45, 16.55); (29.45, 16.55) ];
      (* green plane: projected 100x100 corners *)
      write_polys_basis (p "plane")
        [ List.map pr
            [ (-50., 0., -50.); (50., 0., -50.);
              (50., 0., 50.); (-50., 0., 50.) ] ]
        0.;
      (* contact shadow: flattened ellipse on the plane,
         offset along the sun's ground direction *)
      let shadow =
        List.init 12 (fun k ->
            let a = float_of_int k *. 3.14159265 /. 6. in
            pr (6. +. (40. *. cos a), 0.3, 5. +. (13. *. sin a))) in
      write_polys_basis (p "shadow") [ shadow ] (-0.2);
      (* one polygon per part: verify rejects multi-piece
         parts, so each silhouette piece is its own part *)
      let one name w pts z =
        write_polys_basis (p name) [ poly w pts ] z in
      (* far legs (darker, running-pose offset) *)
      one "leg_b" far
        [ (24., 15.); (27., 15.); (26., 2.); (29., 0.5);
          (23., 0.5); (23., 7.) ] (-0.55);
      one "leg_b2" far
        [ (-30., 17.); (-25., 15.); (-26., 2.); (-23., 0.5);
          (-29., 0.5); (-31., 8.) ] (-0.55);
      (* bushy tail, darker than body *)
      one "tail" 0.
        [ (-27., 31.); (-42., 35.); (-52., 27.); (-51., 15.);
          (-40., 11.); (-29., 17.); (-26., 24.) ] (-0.65);
      (* torso + neck, upper legs *)
      one "body" 0.
        [ (-31., 29.); (-14., 33.); (12., 33.); (23., 30.);
          (27., 21.); (21., 15.); (-16., 14.); (-29., 17.);
          (-32., 23.) ] (-0.8);
      one "body_f" near
        [ (15., 20.); (23., 19.); (22., 12.); (16., 12.) ] (-0.8);
      one "body_b" near
        [ (-27., 22.); (-16., 20.); (-17., 12.); (-26., 12.) ]
        (-0.8);
      (* near legs, dark stockings with paws *)
      one "leg_f" near
        [ (16., 14.); (21., 14.); (20., 2.); (24., 0.);
          (16., 0.); (15., 7.) ] (-0.9);
      one "leg_f2" near
        [ (-26., 15.); (-19., 14.); (-20., 2.); (-16., 0.);
          (-24., 0.); (-27., 7.) ] (-0.9);
      (* head with cheek ruff *)
      one "head" 0.
        [ (21., 37.); (28., 42.); (35., 39.); (38., 31.);
          (33., 24.); (25., 25.); (20., 30.) ] (-1.0);
      (* pointed ears (near + far) + eye + nose, dark *)
      one "ear" near [ (23., 40.); (26., 50.); (30., 41.) ] (-1.1);
      one "ear2" far [ (19., 39.); (21., 47.); (25., 40.) ] (-1.05);
      one "eye" near
        [ (32., 35.); (34.5, 35.); (33.5, 33.); (32., 33.5) ]
        (-1.15);
      one "nose" 0. [ (46., 31.); (49., 28.5); (45., 27.) ] (-1.25);
      (* cream muzzle, chest and tail tip *)
      one "snout" 0.
        [ (33., 33.); (46., 30.5); (47., 27.); (37., 23.5);
          (32., 27.) ] (-1.2);
      one "chest" near
        [ (24., 24.); (28., 18.); (22., 12.); (17., 18.) ] (-1.2);
      one "tail_tip" 0.
        [ (-52., 27.); (-51., 15.); (-44., 13.); (-45., 29.) ]
        (-1.2))
    players;
  print_endline "split_screen: 101 glb parts written"
