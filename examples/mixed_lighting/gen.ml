(* Bevy examples/3d/mixed_lighting.rs -> GLB parts
   (MIT/Apache upstream, attribution retained). Upstream
   scene is models/MixedLightingExample/
   MixedLightingExample.gltf (local refs, read for node /
   material truth, not copied as an asset): Plane scale
   1.5535 (3.107x3.107, Floor baseColor 0.8 grey), Sphere
   scale 0.1322 at bevy (0,0.5233,0) (0.8 grey), sheen
   chair parts SheenChair_fabric (bbox x[-0.414,0.413]
   y[0.227,0.686] z[-0.277,0.294], Mango Velvet sheen
   colour (1,0.329,0.1)), SheenChair_wood (y[0.005,0.640]),
   SheenChair_metal (baseColor (0.28,0.26,0.23), rough
   0.3), SheenChair_label, Sun directional intensity 2049.
   Humanoc form: chair rebuilt procedurally inside the
   asset bbox (fabric cushions / wood legs+rails / metal
   sled base / label), plane and sphere exact. Bevy y-up
   -> bob z-up (x,y,z)->(x,-z,y): chair front (+z bevy)
   faces scene -y, sphere centre (0,0,0.5233) r=0.1322.
   Lightmaps / lighting modes are blocked / approximated
   in mixed_lighting.humanoc, not geometry.
   Default part format is GLB, not OBJ (AGENTS.md), via
   hb_geometry primitives via tools/hb_geometry.ml (hb_cli geometry); run with cwd = this directory
   (tools/humanoc.ml does that on every build/render);
   generated .glb parts are gitignored. One connected
   piece per part (bob verify): each solid its own part. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/glb.ml";;

(* capped cylinder a->b: hb_geometry tube-round *)
let cyl out a b r seg =
  Hb_geometry.tube_round_scene out [ a; b ] [ r; r ] seg

(* Superellipsoid cushion (exponent 0.5: boxy with rounded
   edges, the padded sheen-chair silhouette; plain boxes read
   as orange blocks, plain ellipsoids as domes). Local axes
   (a,b,c) map onto scene basis (u,v,w) at [centre]. *)
let cushion out centre (u, v, w) (a, b, c) =
  let e = 0.5 in
  let spow x = (if x < 0. then -1. else 1.) *. (abs_float x ** e) in
  let nu = 48 and nv = 32 in
  let pi = 4. *. atan 1. in
  let point i j =
    let theta = 2. *. pi *. float i /. float nu in
    let phi = -.pi /. 2. +. pi *. float j /. float nv in
    let cp = spow (cos phi) in
    let lx = a *. cp *. spow (cos theta) in
    let ly = b *. cp *. spow (sin theta) in
    let lz = c *. spow (sin phi) in
    let grad (l, s) =
      (if l < 0. then -1. else 1.)
      *. ((abs_float (l /. s)) ** (2. /. e -. 1.)) /. s in
    let (gx, gy, gz) =
      (grad (lx, a), grad (ly, b), grad (lz, c)) in
    let gl = sqrt (gx *. gx +. gy *. gy +. gz *. gz) in
    let (gx, gy, gz) = (gx /. gl, gy /. gl, gz /. gl) in
    let place (px, py, pz) =
      let (cx, cy, cz) = centre in
      let (ux, uy, uz) = u and (vx, vy, vz) = v
      and (wx, wy, wz) = w in
      ( cx +. px *. ux +. py *. vx +. pz *. wx,
        cy +. px *. uy +. py *. vy +. pz *. wy,
        cz +. px *. uz +. py *. vz +. pz *. wz ) in
    let normal =
      let (ux, uy, uz) = u and (vx, vy, vz) = v
      and (wx, wy, wz) = w in
      ( gx *. ux +. gy *. vx +. gz *. wx,
        gx *. uy +. gy *. vy +. gz *. wy,
        gx *. uz +. gy *. vz +. gz *. wz ) in
    (place (lx, ly, lz), normal)
  in
  let vertices =
    List.concat
      (List.init (nv + 1) (fun j ->
           List.init nu (fun i -> point i j))) in
  let idx i j = (j * nu) + (i mod nu) in
  let triangles =
    List.concat
      (List.init nv (fun j ->
           List.concat
             (List.init nu (fun i ->
                  [ (idx i j, idx (i + 1) j, idx (i + 1) (j + 1));
                    (idx i j, idx (i + 1) (j + 1), idx i (j + 1)) ]))))
  in
  Glb.write out vertices triangles

(* One connected piece per part (bob verify): every cushion /
   leg / rail is its own GLB part, hb_geometry primitive. *)
let () =
  let side_name sx = if sx < 0. then "l" else "r" in
  let end_name sy = if sy < 0. then "f" else "b" in
  (* Plane 3.107x3.107 (asset scale 1.5535 x 2). *)
  Hb_geometry.box_scene "plane.glb" (0., 0., -0.01)
    (3.107, 3.107, 0.02) 0.;
  (* Sphere r=0.1322 at the asset translation. *)
  Hb_geometry.sphere_scene "dynamic_sphere.glb" (0., 0., 0.5233)
    0.1322 40 28;
  (* Fabric cushions inside the asset fabric bbox.
     Line1 2026-12-31: ellipsoid cushions instead of boxes
     (audit: orange block faces); same bbox extents, padded
     rounded silhouette like the sheen chair asset. *)
  let tilt = 0.26 in
  let e2 = (0., sin tilt, cos tilt) in
  let e3 = (0., -.cos tilt, sin tilt) in
  cushion "fabric_seat.glb" (0., 0., 0.375)
    ((1., 0., 0.), (0., 1., 0.), (0., 0., 1.))
    (0.325, 0.275, 0.08);
  cushion "fabric_back.glb" (0., 0.20, 0.50)
    ((1., 0., 0.), e2, e3) (0.325, 0.235, 0.085);
  cushion "fabric_headrest.glb" (0., 0.26, 0.63)
    ((1., 0., 0.), e2, e3) (0.25, 0.095, 0.085);
  List.iter
    (fun sx ->
       cushion
         ("fabric_arm_" ^ side_name sx ^ ".glb")
         (sx *. 0.35, -0.02, 0.545)
         ((1., 0., 0.), (0., 1., 0.), (0., 0., 1.))
         (0.065, 0.29, 0.05))
    [ -1.; 1. ];
  (* Wood: splayed legs, side rails, arm supports, back
     posts, front rail (cylinder segments). *)
  List.iter
    (fun sx ->
       let s = side_name sx in
       List.iter
         (fun sy ->
            cyl
              ("wood_leg_" ^ s ^ end_name sy ^ ".glb")
              (sx *. 0.34, sy *. 0.25, 0.0)
              (sx *. 0.30, sy *. 0.21, 0.34) 0.028 12)
         [ -1.; 1. ];
       cyl ("wood_rail_" ^ s ^ ".glb")
         (sx *. 0.33, -0.24, 0.30) (sx *. 0.33, 0.24, 0.30)
         0.024 12;
       List.iter
         (fun sy ->
            cyl
              ("wood_arm_post_" ^ s ^ end_name sy ^ ".glb")
              (sx *. 0.35, sy *. 0.21, 0.30)
              (sx *. 0.35, sy *. 0.21, 0.52) 0.022 12)
         [ -1.; 1. ];
       cyl ("wood_back_post_" ^ s ^ ".glb")
         (sx *. 0.30, 0.24, 0.32) (sx *. 0.30, 0.34, 0.66)
         0.024 12)
    [ -1.; 1. ];
  cyl "wood_rail_front.glb"
    (-0.33, -0.24, 0.30) (0.33, -0.24, 0.30) 0.024 12;
  (* Metal sled base: two side rails + two crossbars. *)
  List.iter
    (fun sx ->
       cyl
         ("metal_rail_" ^ side_name sx ^ ".glb")
         (sx *. 0.34, -0.28, 0.025) (sx *. 0.34, 0.28, 0.025)
         0.016 12)
    [ -1.; 1. ];
  List.iter
    (fun sy ->
       cyl
         ("metal_cross_" ^ end_name sy ^ ".glb")
         (-0.34, sy *. 0.28, 0.025) (0.34, sy *. 0.28, 0.025)
         0.016 12)
    [ -1.; 1. ];
  (* Detail (line1 2026-12-31): cushion seam piping (seat top
     edge + backrest front perimeter, superellipse loops) and
     metal joint bolts on the arm posts -- small parts of the
     asset the block stand-in lacked. *)
  let spow x =
    (if x < 0. then -1. else 1.) *. (abs_float x ** 0.5) in
  let pi = 4. *. atan 1. in
  (* Welded closed piping loop: rings around [pts] (no
     duplicate endpoint), [binormal] = loop plane normal. *)
  let pipe_loop out pts binormal r =
    let n = List.length pts and m = 8 in
    let arr = Array.of_list pts in
    let sub (ax, ay, az) (bx, by, bz) =
      (ax -. bx, ay -. by, az -. bz) in
    let cross (ax, ay, az) (bx, by, bz) =
      ( ay *. bz -. az *. by,
        az *. bx -. ax *. bz,
        ax *. by -. ay *. bx ) in
    let norm v =
      let (x, y, z) = v in
      let l = sqrt (x *. x +. y *. y +. z *. z) in
      (x /. l, y /. l, z /. l) in
    let vertices =
      List.concat
        (List.init n (fun i ->
             let p = arr.(i) in
             let tangent =
               norm (sub arr.((i + 1) mod n) arr.((i + n - 1) mod n)) in
             let radial = norm (cross binormal tangent) in
             List.init m (fun k ->
                 let a = 2. *. pi *. float k /. float m in
                 let (rx, ry, rz) = radial
                 and (bx, by, bz) = binormal
                 and (px, py, pz) = p in
                 let nx = cos a *. rx +. sin a *. bx
                 and ny = cos a *. ry +. sin a *. by
                 and nz = cos a *. rz +. sin a *. bz in
                 ( (px +. r *. nx, py +. r *. ny, pz +. r *. nz),
                   (nx, ny, nz) )))) in
    let idx i k = ((i mod n) * m) + (k mod m) in
    let triangles =
      List.concat
        (List.init n (fun i ->
             List.concat
               (List.init m (fun k ->
                    [ (idx i k, idx (i + 1) (k + 1), idx (i + 1) k);
                      (idx i k, idx i (k + 1), idx (i + 1) (k + 1)) ]))))
    in
    Glb.write out vertices triangles
  in
  let seat_pipe =
    List.init 48 (fun i ->
        let t = 2. *. pi *. float i /. 48. in
        (0.315 *. spow (cos t), 0.265 *. spow (sin t), 0.425)) in
  pipe_loop "fabric_piping_seat.glb" seat_pipe (0., 0., 1.) 0.008;
  let (e2x, e2y, e2z) = e2 and (e3x, e3y, e3z) = e3 in
  let back_pipe =
    List.init 48 (fun i ->
        let t = 2. *. pi *. float i /. 48. in
        let lx = 0.31 *. spow (cos t)
        and ly = 0.22 *. spow (sin t) in
        ( lx +. 0.08 *. e3x,
          0.20 +. ly *. e2y +. 0.08 *. e3y,
          0.50 +. ly *. e2z +. 0.08 *. e3z )) in
  ignore (e2x, e3x);
  pipe_loop "fabric_piping_back.glb" back_pipe e3 0.008;
  List.iter
    (fun sx ->
       List.iter
         (fun sy ->
            Hb_geometry.ellipsoid_scene
              ("metal_bolt_" ^ side_name sx ^ end_name sy ^ ".glb")
              (sx *. 0.375, sy *. 0.21, 0.50)
              (0.008, 0.015, 0.015) 16 12)
         [ -1.; 1. ])
    [ -1.; 1. ];
  (* Label plate on the back of the backrest. *)
  Hb_geometry.obox_scene "chair_label.glb" (0., 0.30, 0.52)
    ((1., 0., 0.), e2, e3) (0.09, 0.06, 0.012);
  print_endline "mixed_lighting: 31 glb parts written"
