(* Bevy examples/math/random_sampling.rs (MIT/Apache
   upstream) -> GLB parts + math_random_sampling.humanoc.
   Upstream semantics: sampling random points from a
   primitive. SampledShape = Cuboid::from_length(2.9) shown
   transparent srgba(0.2,0.1,0.6,0.3) AlphaMode::Blend
   cull None; plane 12x12 srgb(0.3,0.5,0.3) at y=-2.5;
   PointLight shadows at (4,8,4); Camera3d (-2,3,5) looking
   at origin. RandomSource ChaCha8Rng seeded 19878367467712.
   Mode starts Interior. Keys: M toggles Interior/Boundary,
   R restarts (despawn all samples), S adds one sample
   (shape.sample_interior / sample_boundary), D adds 100
   (interior_dist / boundary_dist sample_iter take 100).
   Sample points: Sphere r=0.03 ico subdivisions 3,
   StandardMaterial srgb(1.0,0.8,0.8) metallic 0.8. Mouse
   drag rotates camera around origin (rotate_around Y,
   -displacement/150). UI text lists controls.
   Humanoc form: gen.ml draws 100 interior samples (upstream
   pink, D in Interior mode) and 100 boundary samples (cyan
   to distinguish the M mode; upstream uses the same pink)
   inside/on the 2.9 cuboid: purple edge frame only,
   plane/camera/light at upstream values mapped
   Bevy (x,y,z)->bob (x,-z,y). Interior = uniform in the
   cube; boundary = uniform face (equal areas) + uniform
   point on the face, matching Cuboid sampling semantics.
   BLOCKED / approximation (registered, not faked):
   - ChaCha8Rng stream replaced by a deterministic OCaml
     LCG seeded from the upstream seed; sample positions
     differ from upstream's stream.
   - M/R/S/D keys + mouse camera orbit + UI text: no input
     surface; both modes pre-generated (D pressed once each).
   - Transparent blend material approximated by the edge
     frame; metallic 0.8 pink approximated by plastic.
   Parts are GLB (AGENTS.md default, not OBJ) via
   tools/glb.ml; run cwd=this dir:
   (cd examples/math_random_sampling && ocaml gen.ml)
   Generated .glb are gitignored, regenerated every render. *)
#use "../../tools/glb.ml";;

let pi = 4.0 *. atan 1.0

type v3 = float * float * float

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
let bob (x, y, z) : v3 = (x, -.z, y)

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

let tube a b radius segs =
  let m = new_mesh () in
  let t = norm (sub b a) in
  let seed = if abs_float (dot t (0., 0., 1.)) > 0.9
             then (1., 0., 0.) else (0., 0., 1.) in
  let n = norm (sub seed (scale (dot seed t) t)) in
  let bb = cross t n in
  let ring centre =
    Array.init segs (fun j ->
      let ang = 2. *. pi *. float j /. float segs in
      let dir = add (scale (cos ang) n) (scale (sin ang) bb) in
      vert m (add centre (scale radius dir)) dir) in
  let ra = ring a and rb = ring b in
  for j = 0 to segs - 1 do
    let j1 = (j + 1) mod segs in
    quad m ra.(j) ra.(j1) rb.(j1) rb.(j)
  done;
  let cap centre r flip =
    let c = vert m centre (scale flip t) in
    for j = 0 to segs - 1 do
      let j1 = (j + 1) mod segs in
      if flip < 0. then tri m c r.(j1) r.(j) else tri m c r.(j) r.(j1)
    done in
  cap a ra (-1.); cap b rb 1.;
  m

let lathe centre profile segs =
  let m = new_mesh () in
  let prof = Array.of_list profile in
  let np = Array.length prof in
  let rings = Array.init np (fun i ->
    let (r, h) = prof.(i) in
    let (r0, h0) = prof.(max 0 (i - 1)) in
    let (r1, h1) = prof.(min (np - 1) (i + 1)) in
    let dr = r1 -. r0 and dh = h1 -. h0 in
    let l = sqrt (dr *. dr +. dh *. dh) in
    let (nr, nh) = if l < 1e-12 then (1., 0.) else (dh /. l, -.dr /. l) in
    Array.init segs (fun j ->
      let a = 2. *. pi *. float j /. float segs in
      let radial = (cos a, sin a, 0.) in
      vert m (add centre (add (scale r radial) (0., 0., h)))
             (add (scale nr radial) (0., 0., nh)))) in
  for i = 0 to np - 2 do
    for j = 0 to segs - 1 do
      let j1 = (j + 1) mod segs in
      quad m rings.(i).(j) rings.(i).(j1) rings.(i + 1).(j1) rings.(i + 1).(j)
    done
  done;
  m

let sphere centre r =
  let rings = 8 in
  let profile = List.init (rings + 1) (fun i ->
    let t = -.pi /. 2. +. pi *. float i /. float rings in
    (r *. cos t, r *. sin t)) in
  lathe centre profile 10

let parts : string list ref = ref []
let part name mat colour =
  parts := Printf.sprintf "part=%s:%s.glb:%s:%s" name name mat colour
           :: !parts
let box_part name centre size mat colour =
  Glb.write_box (name ^ ".glb") centre size 0.0; part name mat colour
let mesh_part name m mat colour =
  write_mesh name m; part name mat colour

let header = {|# Bevy examples/math/random_sampling.rs (MIT/Apache
# upstream), humanoc form: Cuboid length 2.9 transparent
# srgba(0.2,0.1,0.6,0.3) (purple edge frame only), plane
# 12x12 srgb(0.3,0.5,0.3) at Bevy y=-2.5, PointLight (4,8,4),
# Camera3d (-2,3,5)->origin, Bevy (x,y,z)->bob (x,-z,y).
# 100 interior samples pink srgb(1.0,0.8,0.8) r=0.03 (D key,
# Interior mode) + 100 boundary samples cyan (Boundary mode,
# recoloured to distinguish; upstream same pink), drawn by
# gen.ml with Cuboid interior/boundary sampling semantics.
# BLOCKED / approximation (registered, not faked):
# - ChaCha8Rng seed 19878367467712 replaced by deterministic
#   LCG; positions differ from upstream stream.
# - M/R/S/D keys, mouse camera orbit, UI text: no surface.
# - Blend transparency approximated by edge frame; metallic by plastic.
# Regenerate: (cd examples/math_random_sampling && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/math_random_sampling/math_random_sampling.humanoc \
#     --out build/examples/math_random_sampling --fast --size 854x480 \
#     --frames 150 --fps 30 --render math_random_sampling.gif
schema=humanoc-project/1
character_id=708
topology=bevy-math-random-sampling/1
params_hash=math_random_sampling
rig=none
ground=false
camera=-2,-5,3:0,0,0:45
light=point:4,-4,8:1,1,1:6000:0
light=area:-2,-5,4:0,0,0:1,1,1:250:6,4
|}

let rng_state = ref 19878367467712L
let rand_unit () =
  rng_state := Int64.(add (mul !rng_state 6364136223846793005L)
                        1442695040888963407L);
  let x = Int64.shift_right_logical !rng_state 11 in
  Int64.to_float x /. 9007199254740992.0

let half = 2.9 /. 2.
let sample_interior () : v3 =
  ((rand_unit () *. 2. -. 1.) *. half,
   (rand_unit () *. 2. -. 1.) *. half,
   (rand_unit () *. 2. -. 1.) *. half)
let sample_boundary () : v3 =
  let face = int_of_float (rand_unit () *. 6.) mod 6 in
  let u = (rand_unit () *. 2. -. 1.) *. half in
  let v = (rand_unit () *. 2. -. 1.) *. half in
  match face with
  | 0 -> (half, u, v) | 1 -> (-.half, u, v)
  | 2 -> (u, half, v) | 3 -> (u, -.half, v)
  | 4 -> (u, v, half) | _ -> (u, v, -.half)

let () =
  box_part "plane" (0., 0., -2.56) (12., 12., 0.12)
    "matte" "0.3,0.5,0.3";
  (* sampled cuboid: edge frame only (transparent blend
     volume approximated by the frame; a glass volume made
     the bob render prohibitively slow) *)
  let c = half in
  let corners = [ (-.c,-.c,-.c); (c,-.c,-.c); (c,c,-.c); (-.c,c,-.c);
                  (-.c,-.c,c); (c,-.c,c); (c,c,c); (-.c,c,c) ] in
  let edges = [ (0,1); (1,2); (2,3); (3,0); (4,5); (5,6); (6,7); (7,4);
                (0,4); (1,5); (2,6); (3,7) ] in
  List.iteri (fun i (a, b) ->
    mesh_part (Printf.sprintf "cuboid_edge_%d" i)
      (tube (bob (List.nth corners a)) (bob (List.nth corners b))
         0.025 8)
      "neon" "0.45,0.30,0.95") edges;
  for i = 0 to 99 do
    mesh_part (Printf.sprintf "interior_%d" i)
      (sphere (bob (sample_interior ())) 0.03)
      "plastic" "1.0,0.8,0.8"
  done;
  for i = 0 to 99 do
    mesh_part (Printf.sprintf "boundary_%d" i)
      (sphere (bob (sample_boundary ())) 0.03)
      "neon" "0.25,0.85,0.95"
  done;
  let oc = open_out "math_random_sampling.humanoc" in
  output_string oc header;
  List.iter (fun l -> output_string oc (l ^ "\n")) (List.rev !parts);
  close_out oc;
  Printf.printf "math_random_sampling: %d glb parts written\n"
    (List.length !parts)
