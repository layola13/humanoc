#use "../../tools/glb.ml";;

let dir = Filename.dirname Sys.argv.(0)

type mesh = { mutable verts : (float * float * float) list;
              mutable faces : int list list;
              mutable nverts : int }

let new_mesh () = { verts = []; faces = []; nverts = 0 }

(* Bevy y-up -> bob z-up: (x,y,z) -> (x,-z,y) *)
let v m (x, y, z) =
  m.verts <- (x, -.z, y) :: m.verts;
  m.nverts <- m.nverts + 1;
  m.nverts

let face m idxs = m.faces <- idxs :: m.faces
let tri m a b c = face m [ a; b; c ]
let quad m a b c d = tri m a b c; tri m a c d

let orient m =
  let vs = Array.of_list (List.rev m.verts) in
  let vol = List.fold_left (fun acc f ->
    match f with
    | [ a; b; c ] ->
        let (ax, ay, az) = vs.(a - 1) and (bx, by, bz) = vs.(b - 1)
        and (cx, cy, cz) = vs.(c - 1) in
        acc +. (ax *. (by *. cz -. bz *. cy)
                -. ay *. (bx *. cz -. bz *. cx)
                +. az *. (bx *. cy -. by *. cx)) /. 6.
    | _ -> acc) 0. m.faces in
  if vol < 0. then m.faces <- List.map List.rev m.faces

(* GLB part via tools/glb.ml (bloom_3d precedent): normals
   averaged across faces meeting at <60 degrees, split at
   sharper creases; degenerate faces fall back to the centroid
   direction. *)
let write_glb name m =
  orient m;
  let vs = Array.of_list (List.rev m.verts) in
  let nv = Array.length vs in
  let (cx, cy, cz) =
    let (sx, sy, sz) =
      Array.fold_left
        (fun (ax, ay, az) (x, y, z) -> (ax +. x, ay +. y, az +. z))
        (0., 0., 0.) vs in
    (sx /. float nv, sy /. float nv, sz /. float nv) in
  let sub (a, b, c) (d, e, f) = (a -. d, b -. e, c -. f) in
  let add (a, b, c) (d, e, f) = (a +. d, b +. e, c +. f) in
  let cross (a, b, c) (d, e, f) =
    (b *. f -. c *. e, c *. d -. a *. f, a *. e -. b *. d) in
  let dot (a, b, c) (d, e, f) = a *. d +. b *. e +. c *. f in
  let norm_or fallback w =
    let l = sqrt (dot w w) in
    if l < 1e-12 then fallback
    else let (x, y, z) = w in (x /. l, y /. l, z /. l) in
  let emitted = ref [] in
  let next_id = ref 0 in
  let corner idx fn =
    let rec find = function
      | [] ->
          let e = (!next_id, idx, vs.(idx - 1), ref fn) in
          incr next_id; emitted := e :: !emitted; e
      | ((_, i, _, sum) as e) :: _ when i = idx
          && dot (norm_or fn !sum) fn > 0.5 ->
          sum := add !sum fn; e
      | _ :: rest -> find rest in
    let (id, _, _, _) = find !emitted in id in
  let triangles =
    List.map
      (fun f -> match f with
         | [ a; b; c ] ->
             let fn =
               norm_or
                 (norm_or (0., 0., 1.) (sub vs.(a - 1) (cx, cy, cz)))
                 (cross (sub vs.(b - 1) vs.(a - 1))
                    (sub vs.(c - 1) vs.(a - 1))) in
             (corner a fn, corner b fn, corner c fn)
         | _ -> failwith ("write_glb " ^ name ^ ": non-triangle face"))
      (List.rev m.faces) in
  let vertices =
    List.map
      (fun (_, _, pos, sum) ->
         (pos, norm_or (norm_or (0., 0., 1.) (sub pos (cx, cy, cz))) !sum))
      (List.rev !emitted) in
  Glb.write (Filename.concat dir name) vertices triangles

(* transforms in Bevy coords *)
type tf = float * float * float -> float * float * float
let ident : tf = fun p -> p
let move (dx, dy, dz) (f : tf) : tf =
  fun p -> let (x, y, z) = f p in (x +. dx, y +. dy, z +. dz)
let rot_y a (f : tf) : tf =
  let c = cos a and s = sin a in
  fun p -> let (x, y, z) = f p in (x *. c +. z *. s, y, -.x *. s +. z *. c)

let box m (f : tf) (sx, sy, sz) =
  let hx = sx /. 2. and hy = sy /. 2. and hz = sz /. 2. in
  let c = Array.map (fun p -> v m (f p))
    [| (-.hx, -.hy, -.hz); (hx, -.hy, -.hz); (hx, hy, -.hz); (-.hx, hy, -.hz);
       (-.hx, -.hy, hz); (hx, -.hy, hz); (hx, hy, hz); (-.hx, hy, hz) |] in
  quad m c.(0) c.(1) c.(2) c.(3); quad m c.(5) c.(4) c.(7) c.(6);
  quad m c.(4) c.(0) c.(3) c.(7); quad m c.(1) c.(5) c.(6) c.(2);
  quad m c.(3) c.(2) c.(6) c.(7); quad m c.(4) c.(5) c.(1) c.(0)

(* icosphere, subdiv 1 = 80 faces (bloom_3d precedent) *)
let ico_sphere m (f : tf) r =
  let t = (1. +. sqrt 5.) /. 2. in
  let raw =
    [ (-1., t, 0.); (1., t, 0.); (-1., -.t, 0.); (1., -.t, 0.);
      (0., -1., t); (0., 1., t); (0., -1., -.t); (0., 1., -.t);
      (t, 0., -1.); (t, 0., 1.); (-.t, 0., -1.); (-.t, 0., 1.) ] in
  let norm (x, y, z) =
    let l = sqrt (x *. x +. y *. y +. z *. z) in
    (x /. l, y /. l, z /. l) in
  let verts = ref (Array.of_list (List.map norm raw)) in
  let faces = ref
    [ (0, 11, 5); (0, 5, 1); (0, 1, 7); (0, 7, 10); (0, 10, 11);
      (1, 5, 9); (5, 11, 4); (11, 10, 2); (10, 7, 6); (7, 1, 8);
      (3, 9, 4); (3, 4, 2); (3, 2, 6); (3, 6, 8); (3, 8, 9);
      (4, 9, 5); (2, 4, 11); (6, 2, 10); (8, 6, 7); (9, 8, 1) ] in
  let cache = Hashtbl.create 1024 in
  let mid a b =
    let key = if a < b then (a, b) else (b, a) in
    match Hashtbl.find_opt cache key with
    | Some i -> i
    | None ->
        let (ax, ay, az) = (!verts).(a) and (bx, by, bz) = (!verts).(b) in
        let p = norm ((ax +. bx) /. 2., (ay +. by) /. 2., (az +. bz) /. 2.) in
        verts := Array.append !verts [| p |];
        let i = Array.length !verts - 1 in
        Hashtbl.add cache key i; i in
  faces := List.concat_map (fun (a, b, c) ->
    let ab = mid a b and bc = mid b c and ca = mid c a in
    [ (a, ab, ca); (b, bc, ab); (c, ca, bc); (ab, bc, ca) ]) !faces;
  let idx = Array.map (fun (x, y, z) ->
    v m (f (r *. x, r *. y, r *. z))) !verts in
  List.iter (fun (a, b, c) -> tri m idx.(a) idx.(b) idx.(c)) !faces

(* lathe about local Y: profile (radius, y) bottom to top,
   radius 0 entries become single pole vertices *)
let lathe m (f : tf) segs profile =
  let rings = Array.of_list (List.map (fun (r, y) ->
    if r <= 0. then [| v m (f (0., y, 0.)) |]
    else Array.init segs (fun i ->
      let a = 2. *. Float.pi *. float i /. float segs in
      v m (f (r *. cos a, y, r *. sin a)))) profile) in
  for i = 0 to Array.length rings - 2 do
    let lo = rings.(i) and hi = rings.(i + 1) in
    if Array.length lo = 1 then
      for j = 0 to segs - 1 do
        tri m lo.(0) hi.((j + 1) mod segs) hi.(j)
      done
    else if Array.length hi = 1 then
      for j = 0 to segs - 1 do
        tri m lo.(j) lo.((j + 1) mod segs) hi.(0)
      done
    else
      for j = 0 to segs - 1 do
        let j1 = (j + 1) mod segs in
        quad m lo.(j) lo.(j1) hi.(j1) hi.(j)
      done
  done

(* Bevy Capsule3d: radius r, cylindrical length len along Y *)
let capsule m f r len =
  let prof = ref [] in
  for i = 4 downto 0 do
    let a = float i /. 4. *. (Float.pi /. 2.) in
    prof := (r *. cos a, len /. 2. +. r *. sin a) :: !prof
  done;
  for i = 0 to 4 do
    let a = float i /. 4. *. (Float.pi /. 2.) in
    prof := (r *. cos a, -.len /. 2. -. r *. sin a) :: !prof
  done;
  lathe m f 12 !prof

(* Bevy Cylinder: radius r, height h along Y, capped *)
let cylinder m f r h =
  lathe m f 16
    [ (0., -.h /. 2.); (r, -.h /. 2.); (r, h /. 2.); (0., h /. 2.) ]

let parts : (string * string * string) list ref = ref []

let add_part name preset colour m =
  write_glb (name ^ ".glb") m;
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
camera=0.7,-1,0.7:0,0,0.3:45
light=sun:0.45,0.45,-1:1,1,1:3
light=area:-1.5,-2,2.5:0,0,0.3:0.95,0.98,1:120:2,1.2
lens=0.85
fog=0.03
ground=false
|}

let () =
  (* ground slab (TonemappingTest floor proxy) *)
  let g = new_mesh () in
  box g (move (0., -0.01, 0.) ident) (3., 0.02, 3.);
  add_part "floor" "matte" "0.35,0.35,0.37" g;
  (* back board so vignette/fringe read against a field *)
  let b = new_mesh () in
  box b (move (-0.15, 0.45, -0.55) ident) (1.7, 0.9, 0.04);
  add_part "board" "matte" "0.55,0.57,0.6" b;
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
