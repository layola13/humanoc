(* Bevy examples/math/custom_primitives.rs (MIT/Apache
   upstream) -> GLB parts + math_custom_primitives.humanoc.
   Upstream semantics: adding a custom primitive -- Heart
   {radius}, two circles centred (+/-radius, 0) with the tip
   at (0, -radius*(1+sqrt2)) -- by implementing Primitive2d,
   Measured2d (perimeter = r*(2.5*PI + 2^1.5 + 2); area =
   2*circle + 4*(triangle - 3/16*circle) with triangle =
   r^2*(1+sqrt2)/2), Bounded2d (aabb_2d from wing circles +
   tip; bounding_circle centre offset -r/2^1.5 in y, radius
   r*(1+sqrt2)-offset), BoundedExtrusion, Meshable/
   HeartMeshBuilder (resolution 50 in the example, wing angle
   PI*1.25, fan triangulation from the origin point) and
   Extrudable perimeter segments (Smooth/Flat/Smooth).
   Constants: HEART r=0.5, HOLLOW r=0.3, RING = Ring<Heart>,
   EXTRUSION half_depth 0.5, RING_EXTRUSION half_depth 0.5.
   ShapeActive state (Tab cycles): Heart (2D, RED emissive),
   Ring (2D), Extrusion (3D at (0,-3,-5) rotX -PI/4),
   RingExtrusion; BoundingShape state (B cycles): None /
   BoundingSphere / BoundingBox drawn WHITE gizmos; R toggles
   rotation (2D rotZ elapsed, 3D rotate_y dt), Space toggles
   wireframe (non-wasm). Cameras: 2D ortho AutoMax 8x20 at
   origin, 3D perspective fov PI/4; PointLight (8,12,1)
   intensity 10_000_000 range 100. UI text lists the keys.
   Humanoc form: all four shapes in a row (upstream shows one
   at a time), heart perimeter generated with the upstream
   wing formula at resolution 50, 2D shapes as thin
   extrusions, extrusions depth 1.0 tilted rotX -PI/4
   equivalent; WHITE bounding circle ring on Heart and AABB
   frame on Extrusion (B-cycle states shown together);
   gen.ml also evaluates Measured2d/Bounded2d formulas and
   prints them. Clip "spin" swings each shape bone (R
   rotation stand-in). Light/camera mapped Bevy->bob.
   BLOCKED / approximation (registered, not faked):
   - Trait impls are code semantics: no trait surface in the
     project form; formulas reimplemented in gen.ml and
     printed, geometry generated from the same perimeter.
   - Tab/B/R/Space state cycling + wireframe + UI text: no
     input/UI surface; all states shown together.
   - 2D ortho camera / emissive material approximated;
     heart scale kept upstream (r=0.5, width 2).
   Parts are GLB (AGENTS.md default, not OBJ) via
   hb_geometry primitives via tools/hb_geometry.ml (hb_cli geometry); run cwd=this dir:
   (cd examples/math_custom_primitives && ocaml gen.ml)
   Generated .glb are gitignored, regenerated every render. *)
#use "../../tools/hb_geometry.ml";;

let pi = 4.0 *. atan 1.0
type v3 = float * float * float
let add (a, b, c) (d, e, f) : v3 = (a +. d, b +. e, c +. f)
let sub (a, b, c) (d, e, f) : v3 = (a -. d, b -. e, c -. f)
let scale k (a, b, c) : v3 = (k *. a, k *. b, k *. c)
let dot (a, b, c) (d, e, f) = a *. d +. b *. e +. c *. f
let cross (a, b, c) (d, e, f) : v3 =
  (b *. f -. c *. e, c *. d -. a *. f, a *. e -. b *. d)
let len v = sqrt (dot v v)
let norm v = scale (1. /. len v) v
let bob (x, y, z) : v3 = (x, -.z, y)

(* A part geometry is a writer: file name -> GLB via
   hb_geometry primitives (hb_cli geometry). *)
type writer = string -> unit

let fmt f = Printf.sprintf "%.9g" f
let tube_writer pts radii segs closed : writer =
  let points =
    String.concat "|"
      (List.map
         (fun p ->
            let (x, y, z) = Hb_geometry.to_bevy p in
            fmt x ^ ":" ^ fmt y ^ ":" ^ fmt z)
         pts) in
  let radii_s = String.concat "|" (List.map fmt radii) in
  fun out ->
    Hb_geometry.geometry "tube-round" out
      (Some
         (Printf.sprintf "points=%s,radii=%s,resolution=%d,closed=%d"
            points radii_s segs (if closed then 1 else 0)))
      (0., 0., 0.) []
let tube pts radius segs closed =
  tube_writer pts (List.map (fun _ -> radius) pts) segs closed
let lathe (cx, cy, cz) profile segs : writer =
  fun out ->
    Hb_geometry.lathe_scene out (cx, cy)
      (List.map (fun (r, h) -> (r, cz +. h)) profile) segs
let sphere centre r : writer =
  fun out -> Hb_geometry.sphere_scene out centre r 20 14

let parts : string list ref = ref []
let part name mat colour =
  parts := Printf.sprintf "part=%s:%s.glb:%s:%s" name name mat colour
           :: !parts
let box_part name centre size mat colour =
  Hb_geometry.box_scene (name ^ ".glb") centre size 0.0;
  part name mat colour
let mesh_part name (w : writer) mat colour =
  w (name ^ ".glb"); part name mat colour


let parts_bone : string list ref = parts
let part name mat colour bone =
  parts := Printf.sprintf "part=%s:%s.glb:%s:%s%s" name name mat colour
             (match bone with None -> "" | Some b -> ":" ^ b) :: !parts
let box_part name centre size mat colour bone =
  Hb_geometry.box_scene (name ^ ".glb") centre size 0.0;
  part name mat colour bone
let mesh_part name (w : writer) mat colour bone =
  w (name ^ ".glb"); part name mat colour bone

let ccw poly =
  let area2 = List.fold_left2 (fun acc (x1, y1) (x2, y2) ->
    acc +. (x1 *. y2 -. x2 *. y1)) 0. poly
    (List.tl poly @ [ List.hd poly ]) in
  if area2 < 0. then List.rev poly else poly
let points_s poly =
  String.concat "|"
    (List.map (fun (x, y) -> fmt x ^ ":" ^ fmt y) poly)
(* prism of a 2D polygon: basis u (x), v (y), w (depth),
   centred at [centre], total depth [depth]. Scene (u,v,w)
   is left-handed (u x v = -w); extrusion is symmetric in
   depth, so the basis uses -w to stay right-handed. *)
let prism centre u v w poly depth : writer =
  let poly = ccw poly in
  fun out ->
    Hb_geometry.geometry "extrusion" out
      (Some
         (Printf.sprintf "profile=polygon,points=%s,half_depth=%s"
            (points_s poly) (fmt (depth /. 2.))))
      (Hb_geometry.to_bevy centre)
      (Hb_geometry.basis_arg
         (Hb_geometry.to_bevy u, Hb_geometry.to_bevy v,
          Hb_geometry.to_bevy (scale (-1.) w)))
(* ring prism: outer loop minus inner loop, same point count *)
let ring_prism centre u v w outer inner depth : writer =
  let outer = ccw outer and inner = ccw inner in
  fun out ->
    Hb_geometry.geometry "extrusion" out
      (Some
         (Printf.sprintf
            "profile=ring-polygon,points=%s,inner_points=%s,half_depth=%s"
            (points_s outer) (points_s inner) (fmt (depth /. 2.))))
      (Hb_geometry.to_bevy centre)
      (Hb_geometry.basis_arg
         (Hb_geometry.to_bevy u, Hb_geometry.to_bevy v,
          Hb_geometry.to_bevy (scale (-1.) w)))

(* Heart perimeter, upstream HeartMeshBuilder vertex order,
   resolution 50: origin, left wing, tip, right wing.
   Returns points without the duplicated closing point. *)
let heart_perimeter r =
  let resolution = 50 in
  let wing = pi *. 1.25 in
  let left = List.init (resolution - 1) (fun k ->
    let i = k + 1 in
    let a = float i /. float resolution *. wing in
    (r *. (cos a -. 1.), r *. sin a)) in
  let tip = (0., r *. (-1. -. sqrt 2.)) in
  let right = List.init (resolution - 1) (fun i ->
    let a = float i /. float resolution *. wing -. pi /. 4. in
    (r *. (cos a +. 1.), r *. sin a)) in
  (0., 0.) :: left @ [ tip ] @ right

(* Measured2d / Bounded2d formulas from upstream *)
let heart_perimeter_len r = r *. (2.5 *. pi +. 2. ** 1.5 +. 2.)
let heart_area r =
  let circle = pi *. r *. r in
  let triangle = r *. r *. (1. +. sqrt 2.) /. 2. in
  let cutout = triangle -. circle *. 3. /. 16. in
  2. *. circle +. 4. *. cutout
let heart_bounding_circle r =
  let offset = r /. (2. ** 1.5) in
  ((0., -.offset), r *. (1. +. sqrt 2.) -. offset)
let heart_aabb r =
  (* wing circles at (+/-r,0) radius r; tip (0,-r(1+sqrt2)) *)
  ((-2. *. r, -.r *. (1. +. sqrt 2.)), (2. *. r, r))
let header = {|# Bevy examples/math/custom_primitives.rs (MIT/Apache
# upstream), humanoc form: custom Heart primitive (r=0.5,
# hollow r=0.3) in all four ShapeActive states in a row --
# Heart, Ring<Heart>, Extrusion<Heart> half_depth 0.5,
# Extrusion<Ring<Heart>> -- RED, perimeter from the upstream
# wing formula at resolution 50. WHITE bounding-circle ring
# (Heart) and AABB frame (Extrusion) = BoundingShape states.
# PointLight (8,12,1) mapped Bevy (x,y,z)->bob (x,-z,y).
# Clip "spin" swings shape bones (R rotation stand-in).
# BLOCKED / approximation (registered, not faked):
# - Primitive2d/Measured2d/Bounded2d/Meshable/Extrudable
#   trait impls: code semantics, formulas reimplemented in
#   gen.ml and printed; no trait surface in project form.
# - Tab/B/R/Space cycling, wireframe, UI text: no input/UI
#   surface; all states shown together (upstream one at a
#   time).
# - 2D ortho camera + RED emissive approximated (neon red).
# Regenerate: (cd examples/math_custom_primitives && ocaml gen.ml)
# Similarity redo (2026-12-30, docs/SIMILARITY.md):
# flat ClearColor background, base removed, camera
# closer, point/area down (highlight blow-out).
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/math_custom_primitives/math_custom_primitives.humanoc \
#     --out build/examples/math_custom_primitives --fast --size 854x480 \
#     --frames 150 --fps 30 --render math_custom_primitives.gif
schema=humanoc-project/1
character_id=707
topology=bevy-math-custom-primitives/1
params_hash=math_custom_primitives
rig=custom
bone=root:-:0,0,0:0,0,1
bone=heart:root:-4.05,0,0.55:-4.05,0,1.55
bone=ring:root:-1.35,0,0.55:-1.35,0,1.55
bone=extrusion:root:1.35,0,0.55:1.35,0,1.55
bone=ring_extrusion:root:4.05,0,0.55:4.05,0,1.55
clip=spin
clipdecl=spin:5
clippose=spin:heart:0,-18,0:0,18,0
clippose=spin:ring:0,18,0:0,-18,0
clippose=spin:extrusion:0,0,-18:0,0,18
clippose=spin:ring_extrusion:0,0,18:0,0,-18
ground=false
background=0.169,0.173,0.184:1.7
camera=0,-8.6,2:0,0,0.65:42
light=point:8,-1,12:1,1,1:2000:0
light=area:0,-8,6:0,0,0.5:1,1,1:450:12,7
|}

let () =
  (* formula check print (Measured2d / Bounded2d) *)
  let ((bcx, bcy), br) = heart_bounding_circle 0.5 in
  let ((mnx, mny), (mxx, mxy)) = heart_aabb 0.5 in
  Printf.printf
    "heart r=0.5: perimeter %.4f area %.4f bounding_circle \
     centre (%.4f,%.4f) r %.4f aabb (%.3f,%.3f)-(%.3f,%.3f)\n"
    (heart_perimeter_len 0.5) (heart_area 0.5) bcx bcy br mnx mny mxx mxy;
  (* panel basis: u = x, v = z (heart up), w = y (depth) *)
  let u = (1., 0., 0.) and v = (0., 0., 1.) and w = (0., 1., 0.) in
  let outer = heart_perimeter 0.5 in
  let inner = heart_perimeter 0.3 in
  let red = "1.0,0.05,0.05" in
  (* Heart (2D): thin extrusion at x=-4.05 *)
  mesh_part "heart"
    (prism (-4.05, 0., 0.85) u v w outer 0.10) "neon" red (Some "heart");
  (* Ring<Heart> (2D) at x=-1.35; origin point dropped from
     both loops: outer/inner share it, which made the cap
     strip degenerate and not watertight *)
  mesh_part "ring"
    (ring_prism (-1.35, 0., 0.85) u v w (List.tl outer) (List.tl inner) 0.10)
    "neon" red (Some "ring");
  (* Extrusion<Heart> half_depth 0.5, rotX -PI/4 tilt:
     v/w rotated about x by -45deg in bob frame *)
  let c45 = cos (pi /. 4.) in
  let v_tilt = (0., -.c45, c45) and w_tilt = (0., c45, c45) in
  mesh_part "extrusion"
    (prism (1.35, 0., 0.85) u v_tilt w_tilt outer 1.0)
    "plastic" red (Some "extrusion");
  mesh_part "ring_extrusion"
    (ring_prism (4.05, 0., 0.85) u v_tilt w_tilt (List.tl outer) (List.tl inner) 1.0)
    "plastic" red (Some "ring_extrusion");
  (* BoundingShape::BoundingSphere on Heart: WHITE ring *)
  let ring_pts = List.init 56 (fun i ->
    let a = 2. *. pi *. float i /. 56. in
    (-4.05 +. bcx +. br *. cos a, -0.08, 0.89 +. bcy +. br *. sin a)) in
  mesh_part "bounding_circle" (tube ring_pts 0.03 8 true)
    "neon" "1.0,1.0,1.0" None;
  (* BoundingShape::BoundingBox on Extrusion: WHITE AABB frame
     (aabb_3d of the extrusion, half depth 0.5) *)
  let (hx, hy) = ((mxx -. mnx) /. 2. *. 1.12, (mxy -. mny) /. 2. *. 1.18) in
  let (acx, acy) = ((mxx +. mnx) /. 2., (mxy +. mny) /. 2.) in
  let frame = [ (1.35 +. acx -. hx, -0.72, 0.97 +. acy -. hy);
                (1.35 +. acx +. hx, -0.72, 0.97 +. acy -. hy);
                (1.35 +. acx +. hx, -0.72, 0.97 +. acy +. hy);
                (1.35 +. acx -. hx, -0.72, 0.97 +. acy +. hy) ] in
  mesh_part "bounding_box" (tube frame 0.03 8 true)
    "neon" "1.0,1.0,1.0" None;
  let oc = open_out "math_custom_primitives.humanoc" in
  output_string oc header;
  List.iter (fun l -> output_string oc (l ^ "\n")) (List.rev !parts);
  close_out oc;
  Printf.printf "math_custom_primitives: %d glb parts written\n"
    (List.length !parts)
