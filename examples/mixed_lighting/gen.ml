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
   tools/glb.ml; run with cwd = this directory
   (tools/humanoc.ml does that on every build/render);
   generated .glb parts are gitignored. One connected
   piece per part (bob verify): each solid its own part. *)
#use "../../tools/glb.ml";;

let pi = acos (-1.)

type vec = float * float * float

let add (a, b, c) (d, e, f) : vec = (a +. d, b +. e, c +. f)
let sub (a, b, c) (d, e, f) : vec = (a -. d, b -. e, c -. f)
let scale s (a, b, c) : vec = (s *. a, s *. b, s *. c)
let dot (a, b, c) (d, e, f) = (a *. d) +. (b *. e) +. (c *. f)

let cross (a, b, c) (d, e, f) : vec =
  ((b *. f) -. (c *. e), (c *. d) -. (a *. f), (a *. e) -. (b *. d))

let norm v =
  let l = sqrt (dot v v) in
  if l = 0. then failwith "mixed_lighting gen: zero vector" else scale (1. /. l) v

type mesh = {
  mutable verts : (vec * vec) list;
  mutable faces : (int * int * int) list;
}

let new_mesh () = { verts = []; faces = [] }

let add_solid m verts faces =
  let base = List.length m.verts in
  m.verts <- m.verts @ verts;
  m.faces <-
    m.faces @ List.map (fun (a, b, c) -> (a + base, b + base, c + base)) faces

let write_mesh path m = Glb.write path m.verts m.faces

let add_box m centre (e1, e2, e3) (a, b, c) =
  let corner sx sy sz =
    add centre
      (add (scale (sx *. a) e1) (add (scale (sy *. b) e2) (scale (sz *. c) e3)))
  in
  let faces_def =
    [ (e3, [ (-1., -1., 1.); (1., -1., 1.); (1., 1., 1.); (-1., 1., 1.) ]);
      (scale (-1.) e3,
       [ (-1., 1., -1.); (1., 1., -1.); (1., -1., -1.); (-1., -1., -1.) ]);
      (e1, [ (1., -1., -1.); (1., 1., -1.); (1., 1., 1.); (1., -1., 1.) ]);
      (scale (-1.) e1,
       [ (-1., 1., -1.); (-1., -1., -1.); (-1., -1., 1.); (-1., 1., 1.) ]);
      (e2, [ (1., 1., -1.); (-1., 1., -1.); (-1., 1., 1.); (1., 1., 1.) ]);
      (scale (-1.) e2,
       [ (-1., -1., -1.); (1., -1., -1.); (1., -1., 1.); (-1., -1., 1.) ]) ]
  in
  let verts =
    List.concat_map
      (fun (n, quad) ->
        List.map (fun (sx, sy, sz) -> (corner sx sy sz, n)) quad)
      faces_def
  in
  let faces =
    List.concat_map
      (fun f ->
        let b = 4 * f in
        [ (b, b + 1, b + 2); (b, b + 2, b + 3) ])
      [ 0; 1; 2; 3; 4; 5 ]
  in
  add_solid m verts faces

let add_aabox m centre (sx, sy, sz) =
  add_box m centre ((1., 0., 0.), (0., 1., 0.), (0., 0., 1.))
    (sx /. 2., sy /. 2., sz /. 2.)

let add_sphere m (cx, cy, cz) r segs rings =
  let verts = ref [] in
  for j = 0 to rings do
    let phi = pi *. float_of_int j /. float_of_int rings in
    for i = 0 to segs - 1 do
      let th = 2. *. pi *. float_of_int i /. float_of_int segs in
      let nx = sin phi *. cos th and ny = sin phi *. sin th
      and nz = cos phi in
      verts :=
        ((cx +. r *. nx, cy +. r *. ny, cz +. r *. nz), (nx, ny, nz))
        :: !verts
    done
  done;
  let idx i j = (j * segs) + (i mod segs) in
  let faces = ref [] in
  for j = 0 to rings - 1 do
    for i = 0 to segs - 1 do
      let a = idx i j and b = idx i (j + 1) in
      let c = idx (i + 1) (j + 1) and d = idx (i + 1) j in
      faces := (a, b, c) :: (a, c, d) :: !faces
    done
  done;
  add_solid m (List.rev !verts) !faces

(* Capped cylinder from [p] to [q], radius [r]. *)
let add_cylinder m p q r segs =
  let axis = norm (sub q p) in
  let helper = if abs_float (dot axis (0., 0., 1.)) < 0.9 then (0., 0., 1.) else (1., 0., 0.) in
  let u = norm (cross helper axis) in
  let v = cross axis u in
  let ring centre =
    List.init segs (fun i ->
        let th = 2. *. pi *. float_of_int i /. float_of_int segs in
        let n = add (scale (cos th) u) (scale (sin th) v) in
        (add centre (scale r n), n))
  in
  let verts =
    ring p @ ring q
    @ [ (p, scale (-1.) axis); (q, axis) ]
  in
  let faces = ref [] in
  for i = 0 to segs - 1 do
    let j = (i + 1) mod segs in
    faces :=
      (i, j, segs + j) :: (i, segs + j, segs + i)
      :: (2 * segs, j, i) :: ((2 * segs) + 1, segs + i, segs + j)
      :: !faces
  done;
  add_solid m verts !faces

let () =
  (* One connected piece per part (bob verify): every
     cushion / leg / rail is its own GLB part. *)
  let part name f =
    let m = new_mesh () in
    f m;
    write_mesh (name ^ ".glb") m
  in
  let side_name sx = if sx < 0. then "l" else "r" in
  let end_name sy = if sy < 0. then "f" else "b" in
  (* Plane 3.107x3.107 (asset scale 1.5535 x 2). *)
  part "plane" (fun m -> add_aabox m (0., 0., -0.01) (3.107, 3.107, 0.02));
  (* Sphere r=0.1322 at the asset translation. *)
  part "dynamic_sphere" (fun m -> add_sphere m (0., 0., 0.5233) 0.1322 40 28);
  (* Fabric cushions inside the asset fabric bbox
     (scene x[-0.414,0.413], y[-0.294,0.277], z[0.227,0.686]). *)
  let tilt = 0.26 in
  let e2 = (0., sin tilt, cos tilt) in
  let e3 = (0., -.cos tilt, sin tilt) in
  part "fabric_seat" (fun m -> add_aabox m (0., 0., 0.38) (0.62, 0.52, 0.15));
  part "fabric_back" (fun m ->
      add_box m (0., 0.20, 0.50) ((1., 0., 0.), e2, e3) (0.31, 0.22, 0.07));
  part "fabric_headrest" (fun m ->
      add_box m (0., 0.26, 0.63) ((1., 0., 0.), e2, e3) (0.24, 0.08, 0.08));
  List.iter
    (fun sx ->
      part ("fabric_arm_" ^ side_name sx) (fun m ->
          add_aabox m (sx *. 0.35, -0.02, 0.55) (0.12, 0.56, 0.10)))
    [ -1.; 1. ];
  (* Wood: splayed legs, side rails, arm supports, back
     posts, front rail. *)
  List.iter
    (fun sx ->
      let s = side_name sx in
      List.iter
        (fun sy ->
          part ("wood_leg_" ^ s ^ end_name sy) (fun m ->
              add_cylinder m
                (sx *. 0.34, sy *. 0.25, 0.0)
                (sx *. 0.30, sy *. 0.21, 0.34) 0.028 12))
        [ -1.; 1. ];
      part ("wood_rail_" ^ s) (fun m ->
          add_cylinder m (sx *. 0.33, -0.24, 0.30) (sx *. 0.33, 0.24, 0.30)
            0.024 12);
      List.iter
        (fun sy ->
          part ("wood_arm_post_" ^ s ^ end_name sy) (fun m ->
              add_cylinder m
                (sx *. 0.35, sy *. 0.21, 0.30)
                (sx *. 0.35, sy *. 0.21, 0.52) 0.022 12))
        [ -1.; 1. ];
      part ("wood_back_post_" ^ s) (fun m ->
          add_cylinder m (sx *. 0.30, 0.24, 0.32) (sx *. 0.30, 0.34, 0.66)
            0.024 12))
    [ -1.; 1. ];
  part "wood_rail_front" (fun m ->
      add_cylinder m (-0.33, -0.24, 0.30) (0.33, -0.24, 0.30) 0.024 12);
  (* Metal sled base: two side rails + two crossbars. *)
  List.iter
    (fun sx ->
      part ("metal_rail_" ^ side_name sx) (fun m ->
          add_cylinder m (sx *. 0.34, -0.28, 0.025) (sx *. 0.34, 0.28, 0.025)
            0.016 12))
    [ -1.; 1. ];
  List.iter
    (fun sy ->
      part ("metal_cross_" ^ end_name sy) (fun m ->
          add_cylinder m (-0.34, sy *. 0.28, 0.025) (0.34, sy *. 0.28, 0.025)
            0.016 12))
    [ -1.; 1. ];
  (* Label plate on the back of the backrest. *)
  part "chair_label" (fun m ->
      add_box m (0., 0.30, 0.52) ((1., 0., 0.), e2, e3) (0.09, 0.06, 0.012));
  print_endline "mixed_lighting: 25 glb parts written"
