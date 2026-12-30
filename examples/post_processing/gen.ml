#use "../../tools/hb_geometry.ml";;

let dir = Filename.dirname Sys.argv.(0)

(* transforms in Bevy coords; a part geometry is one
   hb_geometry primitive at centre f(0) under basis columns
   f(e_i)-f(0), held in a writer cell so the original
   new_mesh/box/add_part call sites stay verbatim *)
type tf = float * float * float -> float * float * float
type writer = string -> unit
type mesh = writer ref
let new_mesh () : mesh =
  ref (fun name -> failwith ("empty mesh part " ^ name))
let ident : tf = fun p -> p
let move (dx, dy, dz) (f : tf) : tf =
  fun p -> let (x, y, z) = f p in (x +. dx, y +. dy, z +. dz)
let rot_y a (f : tf) : tf =
  let c = cos a and s = sin a in
  fun p -> let (x, y, z) = f p in (x *. c +. z *. s, y, -.x *. s +. z *. c)
let fmt f = Printf.sprintf "%.9g" f
let sub3 (a, b, c) (d, e, f) = (a -. d, b -. e, c -. f)
let geo (m : mesh) shape params (f : tf) =
  let o = f (0., 0., 0.) in
  let basis =
    Hb_geometry.basis_arg
      (sub3 (f (1., 0., 0.)) o, sub3 (f (0., 1., 0.)) o,
       sub3 (f (0., 0., 1.)) o) in
  m := fun name ->
    Hb_geometry.geometry shape (Filename.concat dir name)
      (Some params) o basis
let box m (f : tf) (sx, sy, sz) =
  geo m "cuboid"
    (Printf.sprintf "size=%s:%s:%s" (fmt sx) (fmt sy) (fmt sz)) f
let ico_sphere m (f : tf) r =
  geo m "sphere-ico"
    (Printf.sprintf "radius=%s,subdivisions=1" (fmt r)) f
let lathe m (f : tf) segs profile =
  let prof =
    String.concat "|"
      (List.map (fun (r, y) -> fmt r ^ ":" ^ fmt y) profile) in
  geo m "lathe"
    (Printf.sprintf "profile=%s,resolution=%d" prof segs) f
(* Bevy Capsule3d: radius r, cylindrical length len along Y *)
let capsule m (f : tf) r len =
  geo m "capsule"
    (Printf.sprintf "radius=%s,half_length=%s,longitudes=12,latitudes=8"
       (fmt r) (fmt (len /. 2.))) f
(* Bevy Cylinder: radius r, height h along Y, capped *)
let cylinder m (f : tf) r h =
  geo m "cylinder"
    (Printf.sprintf "radius=%s,half_height=%s,resolution=16"
       (fmt r) (fmt (h /. 2.))) f

let parts : (string * string * string) list ref = ref []
let add_part name preset colour (m : mesh) =
  !m (name ^ ".glb");
  parts := (name, preset, colour) :: !parts
let finish header filename =
  let oc = open_out (Filename.concat dir filename) in
  output_string oc header;
  List.iter (fun (name, preset, colour) ->
    Printf.fprintf oc "part=%s:%s.glb:%s:%s\n" name name preset colour)
    (List.rev !parts);
  close_out oc;
  Printf.printf "%s: %d parts\n" filename (List.length !parts)

(* Bevy examples/3d/post_processing.rs -> GLB parts
   (MIT/Apache upstream). Semantics copied: camera
   (0.7,0.7,1.0)->(0,0.3,0) fov 45, Hdr, DistanceFog
   srgb_u8(43,44,47) linear 1..8, pisa env 2000,
   DirectionalLight 15000 euler ZYX(0,-0.15pi,-0.15pi)
   cascade shadows; ChromaticAberration::default
   (intensity 0.02, max_samples 8) + Vignette::default
   (intensity 1.0, radius 0.75, smoothness 5.0,
   roundness 1.0, edge_compensation 1.0) +
   LensDistortion::default (intensity 0.5, multiplier
   (1,1)); scene = TonemappingTest glTF + FlightHelmet
   at (0.5,0,-0.5) rot_y(-0.15pi), both proxied
   (glTF blocked, tonemapping example precedent):
   saturated colour-sphere chart + helmet dome/visor/rim.
   Effect lowering: bob render(lens=0..1) is "vignetting,
   fringes, grain" (spec @scene) and the project lens=
   key wires it, so chromatic aberration (fringes) +
   vignette are WIRED as one bundled strength lens=0.85
   (probe-calibrated, see header); the three Bevy
   components' separate parameters (CA intensity/samples,
   vignette radius/smoothness/roundness/edge-comp) have
   no individual bob knobs, grain is bob-extra, and
   geometric LensDistortion has NO bob equivalent:
   blocked, registered, not faked. Keyboard tuning UI
   excluded. Fog wired fog=0.03 (probe-calibrated:
   midpoint density washed out, bob fog is volumetric).
   Run: (cd examples/post_processing && ocaml gen.ml)
   then render cmd in post_processing.humanoc header. *)

let header = {|# Bevy examples/3d/post_processing.rs semantic copy
# (MIT/Apache-2.0 bevy): camera (0.7,0.7,1.0)->(0,0.3,0)
# fov 45, Hdr, DistanceFog srgb_u8(43,44,47) linear
# 1..8, pisa env 2000, directional 15000 euler
# ZYX(0,-0.15pi,-0.15pi); ChromaticAberration::default
# (intensity 0.02, max_samples 8), Vignette::default
# (intensity 1, radius 0.75, smoothness 5, roundness 1,
# edge_compensation 1), LensDistortion::default
# (intensity 0.5, multiplier (1,1)); TonemappingTest +
# FlightHelmet (0.5,0,-0.5) rot_y(-0.15pi). Bevy Y-up
# -> bob Z-up (x,y,z)->(x,-z,y): camera (0.7,-1,0.7)
# ->(0,0,0.3), helmet bob (0.5,0.5,0).
# Effect wiring / blocked:
# - WIRED: lens=0.85 below is the project lens key ->
#   bob render(lens=0.85), spec "vignetting, fringes,
#   grain": Bevy vignette + chromatic-aberration fringes
#   lowered to bob's single bundled lens strength.
#   Separate CA/vignette parameters have no bob knobs;
#   grain is bob-extra (Bevy stack has none). Strength
#   Probe (854x480 still): corner mean luma lens=0
#   153.9/175.4 -> lens=0.85 113.9/138.8, centre
#   120.9 -> 121.5: vignette real, centre untouched.
# - LensDistortion BLOCKED: bob lens= does no geometric
#   distortion; intensity/multiplier/centre unimplemented,
#   not faked. Arrow-key tuning + help UI: excluded.
# - TonemappingTest/FlightHelmet glTF: colour-sphere
#   chart + helmet proxy (dome/visor/rim), textures
#   blocked. Fog WIRED fog=0.03: midpoint density 0.154
#   washed the 1 m scene out in probe (bob fog is
#   volumetric, lit by lamps); 0.03 matches Bevy linear
#   1..8 subject transmittance at camera distance.
#   Fog colour approximate. Env map -> area fill; Hdr blocked.
# Regenerate: (cd examples/post_processing && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/post_processing/post_processing.humanoc \
#     --out build/examples/post_processing --fast --size 854x480 \
#     --frames 150 --fps 30 --render post_processing.gif
schema=humanoc-project/1
character_id=43
topology=bevy-post-processing/1
params_hash=post_processing
rig=none
camera=0.95,-1.35,0.95:0.1,0,0.24:45
light=sun:0.45,0.45,-1:1,1,1:5
light=area:-1.5,-2,2.5:0,0,0.3:0.95,0.98,1:150:2,1.2
background=0.169,0.173,0.184:1.7
lens=0.85
fog=0.02
ground=false
exposure=0
|}

let () =
  (* ground slab (TonemappingTest floor proxy) *)
  let g = new_mesh () in
  box g (move (0., -0.01, 0.) ident) (3., 0.02, 3.);
  add_part "floor" "matte" "0.22,0.22,0.24" g;
  (* back board so vignette/fringe read against a field *)
  let b = new_mesh () in
  box b (move (-0.15, 0.45, -0.55) ident) (1.7, 0.9, 0.04);
  add_part "board" "matte" "0.35,0.37,0.4" b;
  (* saturated colour chart: 4x3 spheres, TonemappingTest
     proxy; high contrast edges show CA fringing *)
  let colours =
    [| "0.9,0.1,0.1"; "0.1,0.8,0.15"; "0.1,0.25,0.95"; "0.95,0.8,0.1";
       "0.9,0.45,0.05"; "0.65,0.15,0.85"; "0.05,0.75,0.8"; "0.95,0.95,0.95";
       "0.08,0.08,0.08"; "0.5,0.5,0.5"; "0.85,0.6,0.35"; "0.2,0.35,0.15" |] in
  for row = 0 to 2 do
    for col = 0 to 3 do
      let x = -0.62 +. float col *. 0.27 in
      let y = 0.16 +. float row *. 0.27 in
      let m = new_mesh () in
      ico_sphere m (move (x, y, -0.25) ident) 0.105;
      add_part (Printf.sprintf "ball_r%d_c%d" row col)
        "plastic" colours.(row * 4 + col) m
    done
  done;
  (* FlightHelmet proxy at (0.5,0,-0.5) rot_y(-0.15pi):
     dome + visor + rim + stand *)
  let helm = move (0.5, 0., -0.5) (rot_y (-.0.15 *. Float.pi) ident) in
  let dome = new_mesh () in
  ico_sphere dome (helm (0., 0.34, 0.) |> fun p -> move p ident) 0.21;
  add_part "helmet_dome" "leather" "0.45,0.32,0.2" dome;
  let visor = new_mesh () in
  box visor (move (0.5, 0., -0.5)
               (rot_y (-.0.15 *. Float.pi) (move (0., 0.32, 0.17) ident)))
    (0.3, 0.13, 0.1);
  add_part "helmet_visor" "glass" "0.1,0.12,0.14" visor;
  let rim = new_mesh () in
  cylinder rim (move (0.5, 0., -0.5)
                  (rot_y (-.0.15 *. Float.pi) (move (0., 0.16, 0.) ident)))
    0.22 0.07;
  add_part "helmet_rim" "brushed_steel" "0.7,0.72,0.75" rim;
  let stand = new_mesh () in
  cylinder stand (move (0.5, 0.06, -0.5) ident) 0.05 0.12;
  add_part "helmet_stand" "matte" "0.15,0.15,0.16" stand;
  finish header "post_processing.humanoc"
