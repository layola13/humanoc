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

(* Bevy examples/3d/ssao.rs -> GLB parts (MIT/Apache upstream).
   Semantics copied: three unit Cuboids srgb(0.5,0.5,0.5)
   roughness 1 reflectance 0 at (0,0,1), (0,-1,0), (1,0,0);
   Sphere r=0.4 srgb(0.4,0.4,0.4) at origin (bobbing
   y=sin(t/1.7)*0.7, t=0 snapshot); camera (-2,2,-2)->origin
   fov 45 (Camera3d default), Hdr + Msaa::Off +
   ScreenSpaceAmbientOcclusion::default (quality Medium,
   radius 0.5*1.457=0.7285, constant_object_thickness 0.25)
   + TemporalAntiAliasing; DirectionalLight default
   illuminance, euler ZYX(0,-0.15pi,-0.15pi), shadows on;
   GlobalAmbientLight brightness 1000.
   SSAO lowering: bob spec (1.3.3) has NO ssao/ambient-
   occlusion knob and the project form has no ssao key, so
   the screen-space pass itself (quality levels, radius,
   thickness, keys 1-5/arrows) is BLOCKED, registered in
   ssao.humanoc, not faked. What is real: bob path tracing
   computes true ambient occlusion from geometry, so this
   example renders WITHOUT --fast (--spp 2 + denoise,
   depth_of_field precedent) with bounces=8; the contact
   darkening in the corners where sphere meets cubes is
   path-traced occlusion, stronger/correcter than SSAO,
   not the screen-space approximation. --fast (drawn)
   would show no occlusion at all, so it is not used.
   Run: (cd examples/ssao && ocaml gen.ml) then render cmd
   in ssao.humanoc header. *)

let header = {|# Bevy examples/3d/ssao.rs semantic copy (MIT/Apache-2.0
# bevy): camera (-2,2,-2)->origin fov 45, Hdr, Msaa::Off,
# ScreenSpaceAmbientOcclusion::default (Medium quality,
# radius 0.7285, constant_object_thickness 0.25) +
# TemporalAntiAliasing; three unit cubes srgb(0.5,0.5,0.5)
# roughness 1 reflectance 0 at (0,0,1)/(0,-1,0)/(1,0,0),
# sphere r=0.4 srgb(0.4,0.4,0.4) bobbing y=sin(t/1.7)*0.7;
# directional light euler ZYX(0,-0.15pi,-0.15pi) shadows,
# ambient brightness 1000. Bevy Y-up -> bob Z-up
# (x,y,z)->(x,-z,y): camera (-2,2,2)->origin, cubes at
# bob (0,-1,0)/(0,0,-1)/(1,0,0), sphere t=0 at origin.
# Approximations / blocked:
# - SSAO PASS BLOCKED: bob spec 1.3.3 has no ssao/ambient-
#   occlusion parameter and the project form has no ssao
#   key; quality levels (keys 1-5), radius/thickness
#   (arrows) and TAA (Space) cannot be wired from
#   examples/ alone. Not faked.
# - Occlusion shown is REAL but path-traced: rendered
#   without --fast (--spp 2, denoise on) with bounces=8
#   below, so corner/contact darkening is bob's true
#   geometric AO, not Bevy's screen-space approximation.
#   --fast drawn mode would have no occlusion; unused.
# - sphere bobbing + UI text: static t=0 snapshot; UI
#   excluded per AGENTS.md. Hdr: blocked (bob fixed
#   transform). Ambient 1000 -> frontal area fill +
#   bounces; directional lux calibrated to bob sun.
# Regenerate: (cd examples/ssao && ocaml gen.ml)
# Run (480p, 5 s video, path-traced for real AO):
#   ocaml tools/humanoc.ml render --project examples/ssao/ssao.humanoc \
#     --out build/examples/ssao --spp 2 --size 854x480 \
#     --frames 150 --fps 30 --render ssao.gif
schema=humanoc-project/1
character_id=41
topology=bevy-ssao/1
params_hash=ssao
rig=none
camera=-2,2,2:0,0,0:45
light=sun:0.45,0.45,-1:1,1,1:2.2
light=area:-3,3,4:0,0,0:1,1,1:260:5,3
bounces=8
ground=false
|}

let () =
  let cube name (x, y, z) =
    let m = new_mesh () in
    box m (move (x, y, z) ident) (1., 1., 1.);
    add_part name "matte" "0.5,0.5,0.5" m in
  cube "cube_z" (0., 0., 1.);
  cube "cube_down" (0., -1., 0.);
  cube "cube_x" (1., 0., 0.);
  let s = new_mesh () in
  ico_sphere s ident 0.4;
  add_part "ball" "matte" "0.4,0.4,0.4" s;
  finish header "ssao.humanoc"
