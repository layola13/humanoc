(* Bevy examples/movement/smooth_follow.rs (MIT/Apache
   upstream) -> GLB parts + movement_smooth_follow.humanoc.
   Upstream semantics: interpolation smooth following. Plane
   12x12 srgb(0.3,0.15,0.3) at y=-2.5; target sphere r=0.3
   srgb(0.3,0.15,0.9) at origin; follower sphere r=0.3
   srgb(0.9,0.3,0.3) at (0,-2,0); PointLight intensity
   15_000_000 shadows at (4,8,4); Camera3d (-2,3,5) looking
   at origin. Resources: TargetSphereSpeed 5.0, DecayRate 2.0,
   TargetPosition ZERO, RandomSource ChaCha8Rng seeded
   68941654987813521. Update chain (move_target,
   move_follower): target moves linearly toward TargetPosition
   at speed 5 (clamped to remaining distance); on arrival a
   new TargetPosition is sampled in Cuboid size 4 interior.
   Follower: translation.smooth_nudge(target, decay 2, dt),
   i.e. exponential decay lerp 1-exp(-2*dt) per frame.
   Humanoc form: gen.ml replays the exact equations offline
   for 150 steps of dt=1/30 (the 5 s video): target path tube
   (blue), follower path tube (red), ghost spheres every
   15 steps (0.5 s), final spheres at t=5 s, wireframe-ish
   frame of the Cuboid(4) legal region, plane/camera/light
   at upstream values mapped Bevy (x,y,z)->bob (x,-z,y).
   BLOCKED / approximation (registered, not faked):
   - Real-time smooth_nudge / per-frame systems: no runtime
     surface; trajectories are precomputed by gen.ml with the
     same speed/decay/dt equations and shown as tubes+ghosts.
   - ChaCha8Rng stream: replaced by a deterministic OCaml
     LCG with the same seed value folded in; sampled target
     positions differ from upstream's stream.
   - PointLight intensity/shadow units approximated in bob
     watts; no shadow-map surface claim.
   Parts are GLB (AGENTS.md default, not OBJ) via
   hb_geometry primitives via tools/hb_geometry.ml (hb_cli geometry); run cwd=this dir:
   (cd examples/movement_smooth_follow && ocaml gen.ml)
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
  let pts = if closed then pts @ [ List.hd pts ] else pts in
  let radii =
    if closed then radii @ [ List.hd radii ] else radii in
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
         (Printf.sprintf "points=%s,radii=%s,resolution=%d"
            points radii_s segs))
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


(* open tube call sites: tube pts radius segs *)
let tube pts radius segs =
  tube_writer pts (List.map (fun _ -> radius) pts) segs false

let header = {|# Bevy examples/movement/smooth_follow.rs (MIT/Apache
# upstream), humanoc form: plane 12x12 srgb(0.3,0.15,0.3) at
# Bevy y=-2.5, target sphere r=0.3 srgb(0.3,0.15,0.9),
# follower r=0.3 srgb(0.9,0.3,0.3) from (0,-2,0), PointLight
# (4,8,4), Camera3d (-2,3,5)->origin, Bevy (x,y,z)->bob
# (x,-z,y). gen.ml replays move_target (speed 5 toward random
# points in Cuboid(4), framed) + move_follower smooth_nudge
# (decay 2) for 150 steps dt=1/30: blue/red path tubes,
# ghosts every 0.5 s, spheres at t=5 s.
# BLOCKED / approximation (registered, not faked):
# - Real-time smooth_nudge systems: no runtime surface;
#   trajectories precomputed with the same equations.
# - ChaCha8Rng (seed 68941654987813521) replaced by a
#   deterministic LCG; target samples differ from upstream.
# - PointLight intensity 15_000_000/shadows approximated.
# Regenerate: (cd examples/movement_smooth_follow && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/movement_smooth_follow/movement_smooth_follow.humanoc \
#     --out build/examples/movement_smooth_follow --fast --size 854x480 \
#     --frames 150 --fps 30 --render movement_smooth_follow.gif
schema=humanoc-project/1
character_id=704
topology=bevy-movement-smooth-follow/1
params_hash=movement_smooth_follow
rig=none
ground=false
camera=-2,-5,3:0,0,0:45
light=point:4,-4,8:1,1,1:14000:0
light=area:-2,-5,4:0,0,0:1,1,1:250:6,4
|}

(* deterministic LCG standing in for ChaCha8Rng (registered) *)
let rng_state = ref 68941654987813521L
let rand_unit () =
  rng_state := Int64.(add (mul !rng_state 6364136223846793005L)
                        1442695040888963407L);
  let x = Int64.shift_right_logical !rng_state 11 in
  Int64.to_float x /. 9007199254740992.0
let sample_cuboid4 () : v3 =
  (rand_unit () *. 4. -. 2., rand_unit () *. 4. -. 2.,
   rand_unit () *. 4. -. 2.)

let () =
  (* replay: 150 steps, dt = 1/30, speed 5, decay 2 *)
  let dt = 1. /. 30. in
  let target = ref (0., 0., 0.) in
  let follower = ref (0., -2., 0.) in
  let target_pos = ref (0., 0., 0.) in
  let target_path = ref [ !target ] in
  let follower_path = ref [ !follower ] in
  for _step = 1 to 150 do
    (* move_target *)
    let delta = sub !target_pos !target in
    let dist = len delta in
    if dist < 1e-6 then target_pos := sample_cuboid4 ()
    else begin
      let magnitude = min dist (dt *. 5.0) in
      target := add !target (scale (magnitude /. dist) delta)
    end;
    (* move_follower: smooth_nudge decay 2 *)
    let k = 1. -. exp (-.2.0 *. dt) in
    follower := add !follower (scale k (sub !target !follower));
    target_path := !target :: !target_path;
    follower_path := !follower :: !follower_path
  done;
  let target_path = List.rev !target_path in
  let follower_path = List.rev !follower_path in
  (* plane 12x12 at Bevy y=-2.5 -> bob z=-2.5 *)
  box_part "plane" (0., 0., -2.56) (12., 12., 0.12)
    "matte" "0.3,0.15,0.3";
  (* Cuboid(4) legal-region frame edges *)
  let c = 2.0 in
  let corners = [ (-.c,-.c,-.c); (c,-.c,-.c); (c,c,-.c); (-.c,c,-.c);
                  (-.c,-.c,c); (c,-.c,c); (c,c,c); (-.c,c,c) ] in
  let edges = [ (0,1); (1,2); (2,3); (3,0); (4,5); (5,6); (6,7); (7,4);
                (0,4); (1,5); (2,6); (3,7) ] in
  List.iteri (fun i (a, b) ->
    mesh_part (Printf.sprintf "legal_edge_%d" i)
      (tube [ bob (List.nth corners a); bob (List.nth corners b) ]
         0.02 8)
      "neon" "0.55,0.58,0.62") edges;
  (* path tubes (every 3rd step to keep the mesh light) *)
  let thin path =
    List.filteri (fun i _ -> i mod 3 = 0 || i = 150) path
    |> List.map bob in
  mesh_part "target_path" (tube (thin target_path) 0.035 10)
    "neon" "0.3,0.15,0.9";
  mesh_part "follower_path" (tube (thin follower_path) 0.035 10)
    "neon" "0.9,0.3,0.3";
  (* ghosts every 15 steps = 0.5 s *)
  List.iteri (fun i p ->
    if i mod 15 = 0 && i < 150 then
      mesh_part (Printf.sprintf "target_ghost_%d" i)
        (sphere (bob p) 0.14) "plastic" "0.3,0.15,0.9") target_path;
  List.iteri (fun i p ->
    if i mod 15 = 0 && i < 150 then
      mesh_part (Printf.sprintf "follower_ghost_%d" i)
        (sphere (bob p) 0.14) "plastic" "0.9,0.3,0.3") follower_path;
  (* final spheres at t = 5 s, r = 0.3 upstream *)
  mesh_part "target_sphere" (sphere (bob !target) 0.3)
    "plastic" "0.3,0.15,0.9";
  mesh_part "follower_sphere" (sphere (bob !follower) 0.3)
    "plastic" "0.9,0.3,0.3";
  let oc = open_out "movement_smooth_follow.humanoc" in
  output_string oc header;
  List.iter (fun l -> output_string oc (l ^ "\n")) (List.rev !parts);
  close_out oc;
  let (tx, ty, tz) = !target and (fx, fy, fz) = !follower in
  Printf.printf
    "movement_smooth_follow: %d glb parts; target end (%.2f,%.2f,%.2f) \
     follower end (%.2f,%.2f,%.2f) gap %.3f\n"
    (List.length !parts) tx ty tz fx fy fz (len (sub !target !follower))
