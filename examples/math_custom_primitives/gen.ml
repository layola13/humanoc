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
   tools/glb.ml; run cwd=this dir:
   (cd examples/math_custom_primitives && ocaml gen.ml)
   Generated .glb are gitignored, regenerated every render. *)
#use "../../tools/glb.ml";;

let pi = 4.0 *. atan 1.0

type v3 = float * float * float
type v2 = float * float

let add (a, b, c) (d, e, f) : v3 = (a +. d, b +. e, c +. f)
let sub (a, b, c) (d, e, f) : v3 = (a -. d, b -. e, c -. f)
let scale k (a, b, c) : v3 = (k *. a, k *. b, k *. c)
let dot (a, b, c) (d, e, f) = a *. d +. b *. e +. c *. f
let cross (a, b, c) (d, e, f) : v3 =
  (b *. f -. c *. e, c *. d -. a *. f, a *. e -. b *. d)
let len v = sqrt (dot v v)
let norm v =
  let l = len v in
  if l < 1e-12 then failwith "degenerate vector" else scale (1. /. l) v

type mesh = { mutable verts : (v3 * v3) list;
              mutable tris : (int * int * int) list; mutable n : int }

let new_mesh () = { verts = []; tris = []; n = 0 }
let vert m p n =
  m.verts <- (p, n) :: m.verts; m.n <- m.n + 1; m.n - 1
let tri m a b c = m.tris <- (a, b, c) :: m.tris
let quad m a b c d = tri m a b c; tri m a c d

let write_mesh name m =
  let vs = Array.of_list (List.rev m.verts) in
  let vol = List.fold_left (fun acc (a, b, c) ->
    let (ax, ay, az) = fst vs.(a) and (bx, by, bz) = fst vs.(b)
    and (cx, cy, cz) = fst vs.(c) in
    acc +. (ax *. (by *. cz -. bz *. cy)
            -. ay *. (bx *. cz -. bz *. cx)
            +. az *. (bx *. cy -. by *. cx)) /. 6.) 0. m.tris in
  let tris = if vol < 0. then List.map (fun (a, b, c) -> (a, c, b)) m.tris
             else m.tris in
  Glb.write (name ^ ".glb") (Array.to_list vs) tris

let tube pts radius segs closed =
  let m = new_mesh () in
  let pts = Array.of_list pts in
  let np = Array.length pts in
  let tangent i =
    let a = if closed then pts.((i - 1 + np) mod np)
            else pts.(max 0 (i - 1)) in
    let b = if closed then pts.((i + 1) mod np)
            else pts.(min (np - 1) (i + 1)) in
    if len (sub b a) < 1e-9 then (1., 0., 0.) else norm (sub b a) in
  let t0 = tangent 0 in
  let seed = if abs_float (dot t0 (0., 1., 0.)) > 0.9
             then (1., 0., 0.) else (0., 1., 0.) in
  let normal = ref (norm (sub seed (scale (dot seed t0) t0))) in
  let rings = Array.init np (fun i ->
    let t = tangent i in
    let n = sub !normal (scale (dot !normal t) t) in
    if len n > 1e-9 then normal := norm n;
    let b = cross t !normal in
    Array.init segs (fun j ->
      let a = 2. *. pi *. float j /. float segs in
      let dir = add (scale (cos a) !normal) (scale (sin a) b) in
      vert m (add pts.(i) (scale radius dir)) dir)) in
  let last = if closed then np - 1 else np - 2 in
  for i = 0 to last do
    let i1 = (i + 1) mod np in
    for j = 0 to segs - 1 do
      let j1 = (j + 1) mod segs in
      quad m rings.(i).(j) rings.(i).(j1) rings.(i1).(j1) rings.(i1).(j)
    done
  done;
  if not closed then begin
    let cap i flip =
      let t = tangent i in
      let c = vert m pts.(i) (scale flip t) in
      for j = 0 to segs - 1 do
        let j1 = (j + 1) mod segs in
        if flip < 0. then tri m c rings.(i).(j1) rings.(i).(j)
        else tri m c rings.(i).(j) rings.(i).(j1)
      done in
    cap 0 (-1.); cap (np - 1) 1.
  end;
  m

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

(* prism of a 2D polygon: basis u (x), v (y), w (depth),
   centred at [centre], total depth [depth]; fan from origin
   point of the polygon's local frame (heart fan centre) *)
let prism centre u v w poly depth =
  let m = new_mesh () in
  let area2 = List.fold_left2 (fun acc (x1, y1) (x2, y2) ->
    acc +. (x1 *. y2 -. x2 *. y1)) 0. poly
    (List.tl poly @ [ List.hd poly ]) in
  let poly = if area2 < 0. then List.rev poly else poly in
  let n = List.length poly in
  let place (x, y) d =
    add centre (add (scale x u) (add (scale y v) (scale d w))) in
  let front = Array.of_list (List.map (fun p ->
    vert m (place p (-.depth /. 2.)) (scale (-1.) w)) poly) in
  let back = Array.of_list (List.map (fun p ->
    vert m (place p (depth /. 2.)) w) poly) in
  let cf = vert m (place (0., 0.) (-.depth /. 2.)) (scale (-1.) w) in
  let cb = vert m (place (0., 0.) (depth /. 2.)) w in
  for i = 0 to n - 1 do
    let i1 = (i + 1) mod n in
    tri m cf front.(i1) front.(i);
    tri m cb back.(i) back.(i1);
    quad m front.(i) front.(i1) back.(i1) back.(i)
  done;
  m

(* ring prism: outer loop minus inner loop, same point count *)
let ring_prism centre u v w outer inner depth =
  let m = new_mesh () in
  let n = List.length outer in
  let place (x, y) d =
    add centre (add (scale x u) (add (scale y v) (scale d w))) in
  let ring poly d nrm =
    Array.of_list (List.map (fun p -> vert m (place p d) nrm) poly) in
  let of_ = ring outer (-.depth /. 2.) (scale (-1.) w) in
  let ob = ring outer (depth /. 2.) w in
  let inf = ring inner (-.depth /. 2.) (scale (-1.) w) in
  let inb = ring inner (depth /. 2.) w in
  for i = 0 to n - 1 do
    let i1 = (i + 1) mod n in
    quad m of_.(i1) of_.(i) inf.(i) inf.(i1);
    quad m ob.(i) ob.(i1) inb.(i1) inb.(i);
    quad m of_.(i) of_.(i1) ob.(i1) ob.(i);
    quad m inf.(i1) inf.(i) inb.(i) inb.(i1)
  done;
  m

let parts : string list ref = ref []
let part name mat colour bone =
  parts := Printf.sprintf "part=%s:%s.glb:%s:%s%s" name name mat colour
             (match bone with None -> "" | Some b -> ":" ^ b) :: !parts
let box_part name centre size mat colour bone =
  Glb.write_box (name ^ ".glb") centre size 0.0; part name mat colour bone
let mesh_part name m mat colour bone =
  write_mesh name m; part name mat colour bone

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
background=0.08,0.09,0.11:0.6
camera=0,-11.5,2.6:0,0,0.7:42
light=point:8,-1,12:1,1,1:12000:0
light=area:0,-8,6:0,0,0.5:1,1,1:500:12,7
|}

let () =
  (* formula check print (Measured2d / Bounded2d) *)
  let ((bcx, bcy), br) = heart_bounding_circle 0.5 in
  let ((mnx, mny), (mxx, mxy)) = heart_aabb 0.5 in
  Printf.printf
    "heart r=0.5: perimeter %.4f area %.4f bounding_circle \
     centre (%.4f,%.4f) r %.4f aabb (%.3f,%.3f)-(%.3f,%.3f)\n"
    (heart_perimeter_len 0.5) (heart_area 0.5) bcx bcy br mnx mny mxx mxy;
  box_part "base" (0., 0.4, -0.95) (11.4, 3.2, 0.3)
    "matte" "0.16,0.17,0.20" None;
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
    (-4.05 +. bcx +. br *. cos a, -0.22, 0.85 +. bcy +. br *. sin a)) in
  mesh_part "bounding_circle" (tube ring_pts 0.03 8 true)
    "neon" "1.0,1.0,1.0" None;
  (* BoundingShape::BoundingBox on Extrusion: WHITE AABB frame
     (aabb_3d of the extrusion, half depth 0.5) *)
  let (hx, hy) = ((mxx -. mnx) /. 2., (mxy -. mny) /. 2.) in
  let (acx, acy) = ((mxx +. mnx) /. 2., (mxy +. mny) /. 2.) in
  let frame = [ (1.35 +. acx -. hx, -0.85, 0.85 +. acy -. hy);
                (1.35 +. acx +. hx, -0.85, 0.85 +. acy -. hy);
                (1.35 +. acx +. hx, -0.85, 0.85 +. acy +. hy);
                (1.35 +. acx -. hx, -0.85, 0.85 +. acy +. hy) ] in
  mesh_part "bounding_box" (tube frame 0.03 8 true)
    "neon" "1.0,1.0,1.0" None;
  let oc = open_out "math_custom_primitives.humanoc" in
  output_string oc header;
  List.iter (fun l -> output_string oc (l ^ "\n")) (List.rev !parts);
  close_out oc;
  Printf.printf "math_custom_primitives: %d glb parts written\n"
    (List.length !parts)
