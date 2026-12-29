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

(* Bevy examples/3d/ssr.rs -> GLB parts (MIT/Apache upstream).
   Default state copied: deferred rendering, camera
   (-1.25,2.25,4.5)->origin fov 45, Hdr, Msaa::Off, TAA,
   ScreenSpaceReflections (min perceptual roughness
   0.0..0.01, max 0.99..1.0, edge_fadeout 0.0..0.0) +
   ScreenSpaceAmbientOcclusion::default, pisa env map +
   skybox brightness 5000; displayed model = Cube (unit
   cuboid, white + branding/icon.png, at (0,0.5,0),
   rotating rot_y = t, t=0 snapshot), displayed base =
   Water (plane scale 100, black, perceptual_roughness
   0.09, animated water-normal ExtendedMaterial shader).
   SSR lowering: bob spec (1.3.3) has NO ssr/screen-space
   reflection knob and the project form has no ssr key, so
   the screen-space pass + its roughness/edge-fadeout
   ranges are BLOCKED, registered in ssr.humanoc, not
   faked. What is real: bob path tracing reflects the
   cube in the water plane geometrically (true reflection,
   not screen-space: it also shows off-screen content),
   so render WITHOUT --fast (--spp 2 + denoise,
   depth_of_field precedent); bob raises bounces to 12
   with water by default. --fast drawn mode has no
   reflection at all; unused.
   Hidden alternatives (FlightHelmet / capsules roughness
   row; metallic / red-plane bases), Feathers UI, camera
   orbit keys: blocked/excluded, default state shown.
   Run: (cd examples/ssr && ocaml gen.ml) then render cmd
   in ssr.humanoc header. *)

let header = {|# Bevy examples/3d/ssr.rs semantic copy (MIT/Apache-2.0
# bevy), default state: deferred rendering, camera
# (-1.25,2.25,4.5)->origin fov 45, Hdr, Msaa::Off, TAA,
# ScreenSpaceReflections (min roughness 0.0..0.01, max
# 0.99..1.0, edge_fadeout 0.0..0.0) + SSAO::default,
# pisa environment/skybox 5000; model = unit cube white
# + branding/icon.png at (0,0.5,0) rotating rot_y=t;
# base = water plane scale 100, black, roughness 0.09,
# animated water-normal shader. Bevy Y-up -> bob Z-up
# (x,y,z)->(x,-z,y): camera (-1.25,-4.5,2.25)->origin,
# cube centre bob (0,0,0.5) at t=0, water top z=0.
# Approximations / blocked:
# - SSR PASS BLOCKED: bob spec 1.3.3 has no ssr/screen-
#   space-reflection parameter and the project form has
#   no ssr key; roughness ranges, edge fadeout, deferred
#   pipeline and TAA cannot be wired from examples/
#   alone. Not faked.
# - Reflection shown is REAL but path-traced: rendered
#   without --fast (--spp 2, denoise on), bob water
#   preset reflects the cube geometrically (bounces 12
#   default with water). True reflection, not screen-
#   space: off-screen content reflects too, no edge
#   fadeout. --fast would show no reflection; unused.
# - water ripple shader (octave normal map animation):
#   bob water preset stands in, ripples/anim blocked.
#   icon.png texture: plain white cube, texture blocked.
#   pisa env/skybox: bob world sky + area fill approx.
# - hidden model/base alternatives (helmet, capsules,
#   metallic, red plane), Feathers UI, orbit/zoom keys,
#   cube rotation: blocked/excluded, t=0 default shown.
# Regenerate: (cd examples/ssr && ocaml gen.ml)
# Run (480p, 5 s video, path-traced for real reflection):
#   ocaml tools/humanoc.ml render --project examples/ssr/ssr.humanoc \
#     --out build/examples/ssr --spp 2 --size 854x480 \
#     --frames 150 --fps 30 --render ssr.gif
schema=humanoc-project/1
character_id=42
topology=bevy-ssr/1
params_hash=ssr
rig=none
camera=-1.25,-4.5,2.25:0,0,0:45
light=sun:0.4,0.5,-1:1,0.98,0.94:1.6
light=area:-3,-4,6:0,0,0:0.95,0.98,1:500:8,4
bounces=4
ground=false
|}

let () =
  let cube = new_mesh () in
  box cube (move (0., 0.5, 0.) ident) (1., 1., 1.);
  add_part "cube" "plastic" "0.92,0.92,0.92" cube;
  let water = new_mesh () in
  box water (move (0., -0.01, 0.) ident) (200., 0.02, 200.);
  add_part "water" "water" "0.02,0.06,0.10" water;
  finish header "ssr.humanoc"
