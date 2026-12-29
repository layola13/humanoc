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

(* Bevy examples/3d/motion_blur.rs -> GLB parts (MIT/Apache
   upstream). Semantics copied: MotionBlur { shutter_angle:
   1.0, samples: 2 } on Camera3d; race track
   race_track_pos(offset,t): x=sin(2t), z=cos(3t) with
   perpendicular offset, scale 8; 20 cars (Cuboid
   0.3x0.15x0.55 scale 0.5 + cabin child + 4 cylinder
   wheels, 8 linear_rgb colours cycling), Moves(i*2),
   speed variation, y=-0.59; 100+100 capsule barriers
   srgb_u8(255,87,51) at offset +-0.04, scale 0.07,
   y=-0.65; 30+30 trees (sphere scale 0.3 green linear
   (0,1,0) y=-0.3, capsule trunk (0.4,0.2,0.2) scale
   (0.05,0.3,0.05) y=-0.5) at offset +-0.07; ground plane
   scale 80 y=-0.65 uv_debug grey texture; sky sphere
   scale -4000 unlit linear (0.1,0.6,1) -> neon backdrop; ambient 300,
   directional 3000 looking_to(-1,-0.7,-1) shadows.
   CameraMode default Chase: camera = tracked car0 +
   (0,0.15,0) + back*0.6, fov 1.0 rad, t=0 snapshot
   (car i at track t = i + speed_variation(i)).
   Motion-blur lowering: shutter_angle 1.0 -> project
   shutter=1 -> bob render(shutter=1) (spec @anim:
   shutter=0.5 blurs over half of each frame's time what
   follows t). WIRED into the pipe, but the project form
   is static (no t-dependent parts/camera; animation
   blocked as in bloom_3d), so nothing moves and the
   shutter has no motion to blur; --fast also draws no
   shutter blur. samples=2 has no bob knob (bob samples
   its own shutter). Registered in the .humanoc header,
   not faked: the render shows the chase framing the
   blur would act on, sharp.
   Run: (cd examples/motion_blur && ocaml gen.ml) then
   render cmd in motion_blur.humanoc header. *)

let pi = Float.pi

let race_track_pos offset t =
  let x0 = sin (2. *. t) and y0 = cos (3. *. t) in
  let dx = 2. *. cos (2. *. t) and dy = -3. *. sin (3. *. t) in
  let dl = sqrt (dx *. dx +. dy *. dy) in
  ((x0 +. offset *. dy /. dl) *. 8., (y0 -. offset *. dx /. dl) *. 8.)

let rot_z a (f : tf) : tf =
  let c = cos a and s = sin a in
  fun p -> let (x, y, z) = f p in (x *. c -. y *. s, x *. s +. y *. c, z)

(* car i track parameter and heading at elapsed t=0 *)
let car_pose i =
  let fi = float i in
  let dx = cos fi and dz = -.sin (3. *. fi) in
  let t = fi +. sqrt (dx *. dx +. dz *. dz) *. 0.15 in
  let (x, z) = race_track_pos 0. t in
  (* heading from track derivative (steady state; upstream
     look_to(delta) from previous frame, same direction) *)
  let hx = 16. *. cos (2. *. t) and hz = -24. *. sin (3. *. t) in
  let hl = sqrt (hx *. hx +. hz *. hz) in
  (x, z, hx /. hl, hz /. hl)

let () =
  (* chase camera on car 0, Bevy coords -> bob in header *)
  let (cx, cz, fx, fz) = car_pose 0 in
  let cam = (cx -. fx *. 0.6, -0.59 +. 0.15, cz -. fz *. 0.6) in
  let look = (cx +. fx, -0.59 +. 0.15, cz +. fz) in
  let bob (x, y, z) = Printf.sprintf "%.3f,%.3f,%.3f" x (-.z) y in
  let header = Printf.sprintf {|# Bevy examples/3d/motion_blur.rs semantic copy
# (MIT/Apache-2.0 bevy): MotionBlur { shutter_angle: 1.0,
# samples: 2 }; race track x=8*sin(2t), z=8*cos(3t);
# 20 cars (0.3x0.15x0.55 scale 0.5 + cabin + 4 wheels,
# 8 colours) y=-0.59, 200 capsule barriers
# srgb_u8(255,87,51) offset +-0.04 y=-0.65, 60 trees
# offset +-0.07, ground scale 80 y=-0.65 uv_debug grey,
# sky unlit linear (0.1,0.6,1), ambient 300, directional
# 3000. CameraMode::Chase (default): behind car 0 by
# 0.6, +0.15 up, fov 1.0 rad = 57.3 deg, t=0 snapshot.
# Bevy Y-up -> bob Z-up (x,y,z)->(x,-z,y) in geometry
# and camera below.
# Motion blur wiring / blocked:
# - WIRED: shutter=1 below is the project shutter key
#   -> bob render(shutter=1): shutter_angle 1.0 = full-
#   frame shutter, bob spec @anim. samples=2: no bob
#   knob, bob samples its own shutter; blocked detail.
# - BUT no visible blur, honestly: the project form is
#   static (parts/camera do not follow t; per-frame
#   animation blocked, bloom_3d precedent), so the
#   shutter has no motion to blur. Rendered WITHOUT
#   --fast (--spp 2): bob warns "--fast draws no motion
#   blur" and humanoc verify fail-closes on it (probed),
#   depth_of_field precedent. Cars,
#   wheel spin, camera chase motion and 1/2/3/4/Space
#   keys: blocked/excluded. This render is the sharp
#   chase framing the blur would act on, not a blurred
#   frame; no fake streaks baked in.
# - uv_debug ground texture + wheel logo texture:
#   flat grey / white, textures blocked. Sky sphere
#   r=4000 unlit blue: backdrop sphere probed black
#   (inside faces unlit, neon included), so bob's own
#   world sky stands in; exact blue blocked.
#   linear_rgb colours converted to sRGB approx (sqrt).
# Regenerate: (cd examples/motion_blur && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/motion_blur/motion_blur.humanoc \
#     --out build/examples/motion_blur --spp 2 --size 854x480 \
#     --frames 150 --fps 30 --render motion_blur.gif
schema=humanoc-project/1
character_id=44
topology=bevy-motion-blur/1
params_hash=motion_blur
rig=none
camera=%s:%s:57.3
light=sun:-1,1,-0.7:1,1,1:3
light=point:%.3f,%.3f,4:1,1,1:400:0
shutter=1
ground=false
|} (bob cam) (bob look) cx (-.cz) in
  (* ground + sky backdrop *)
  let g = new_mesh () in
  box g (move (0., -0.66, 0.) ident) (80., 0.02, 80.);
  add_part "ground" "matte" "0.62,0.62,0.62" g;
  (* cars *)
  let colours =
    [| "1,0,0"; "1,1,0"; "0.02,0.02,0.02"; "0,0,1";
       "0,1,0"; "1,0,1"; "0.71,0.71,0"; "1,0.71,0" |] in
  for i = 0 to 19 do
    let (x, z, fx, fz) = car_pose i in
    let a = atan2 (-.fx) (-.fz) in
    let car = move (x, -0.59, z) (rot_y a ident) in
    let body = new_mesh () in
    box body car (0.15, 0.075, 0.275);
    add_part (Printf.sprintf "car%d_body" i) "plastic"
      colours.(i mod 8) body;
    let cabin = new_mesh () in
    box cabin (move (x, -0.59, z) (rot_y a (move (0., 0.04, 0.015) ident)))
      (0.15, 0.075, 0.1375);
    add_part (Printf.sprintf "car%d_cabin" i) "plastic"
      colours.(i mod 8) cabin;
    List.iteri (fun w (sx, sz) ->
      let wheel = new_mesh () in
      cylinder wheel
        (move (x, -0.59, z)
           (rot_y a (move (0.07 *. sx, -0.0225, 0.075 *. sz)
                       (rot_z (pi /. 2.) ident))))
        0.0375 0.02;
      add_part (Printf.sprintf "car%d_wheel%d" i w) "plastic"
        "1,1,1" wheel)
      [ (1., 1.); (1., -1.); (-1., 1.); (-1., -1.) ]
  done;
  (* barriers: 100 capsules each side *)
  List.iter (fun (side, offset) ->
    for i = 0 to 99 do
      let t = float i /. 100. *. 2. *. pi in
      let (x, z) = race_track_pos offset t in
      let m = new_mesh () in
      capsule m (move (x, -0.65, z) ident) 0.035 0.07;
      add_part (Printf.sprintf "cone_%s_%d" side i) "plastic"
        "1,0.341,0.2" m
    done) [ ("out", 0.04); ("in", -0.04) ];
  (* trees: 30 each side *)
  List.iter (fun (side, offset) ->
    for i = 0 to 29 do
      let t = float i /. 30. *. 2. *. pi in
      let (x, z) = race_track_pos offset t in
      let leaves = new_mesh () in
      ico_sphere leaves (move (x, -0.3, z) ident) 0.15;
      add_part (Printf.sprintf "tree_%s_%d_leaves" side i)
        "matte" "0,0.85,0" leaves;
      let trunk = new_mesh () in
      capsule trunk (move (x, -0.5, z) ident) 0.025 0.55;
      add_part (Printf.sprintf "tree_%s_%d_trunk" side i)
        "matte" "0.63,0.45,0.45" trunk
    done) [ ("out", 0.07); ("in", -0.07) ];
  finish header "motion_blur.humanoc"
