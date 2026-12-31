#use "../../tools/hb_geometry.ml";;
#use "../../tools/bevy_asset.ml";;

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
    let bone =
      if String.length name >= 5 && String.sub name 0 5 = "car0_" then ""
      else ":world" in
    Printf.fprintf oc "part=%s:%s.glb:%s:%s%s\n" name name preset colour bone)
    (List.rev !parts);
  for i = 0 to 19 do
    for w = 0 to 3 do
      Printf.fprintf oc
        "texture=car%d_wheel%d;file=icon.png;tscale=1;uv=true\n" i w
    done
  done;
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
   shutter blur (bob warns, verify fail-closes), so the
   registered render caliber is traced --no-fast --spp 2,
   never --fast, video and preview still alike (Action
   run 24 fail = registry gap, see .humanoc header).
   samples=2 has no bob knob (bob samples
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
  Bevy_asset.fetch "assets/branding"
    [ ("icon.png", 15860, "45810e521ac1eee4c0c09b1d40cb7ecd") ];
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
#   depth_of_field precedent.
#   Registered caliber, video AND preview still alike:
#   traced --no-fast --spp 2, never --fast. GitHub Action
#   run 24 rendered every example --fast (per-example
#   registry not landed yet) and this example failed
#   fail-closed as expected: that is the caliber gap, not
#   a scene defect. Do not claim Action render verify ok
#   until the workflow passes --spp 2 for this example;
#   local Extract equivalence is a separate, weaker claim.
#   Cars,
#   wheel spin, camera chase motion and 1/2/3/4/Space
#   keys: blocked/excluded. This render is the sharp
#   chase framing the blur would act on, not a blurred
#   frame; no fake streaks baked in.
# - TRUE asset (audit B flip): branding/icon.png wheel
#   texture pinned fetch size+md5, never committed.
#   uv_debug ground is code-generated 7x7 grey palette
#   repeated 4000x (subpixel, flat grey equivalent). Sky sphere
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
rig=custom
bone=world:-:3.19,-6.64,-0.59:3.19,-6.64,0.41
clip=chase
clipdecl=chase:5
clippose=chase:world:0,0,0:0,0,-60
camera=%s:%s:57.3
light=sun:-1,1,-0.7:1,1,1:1.5
light=point:%.3f,%.3f,4:1,1,1:150:0
background=0.32,0.62,1:0.65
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
        "matte" "0.12,0.55,0.12" leaves;
      let trunk = new_mesh () in
      capsule trunk (move (x, -0.5, z) ident) 0.025 0.55;
      add_part (Printf.sprintf "tree_%s_%d_trunk" side i)
        "matte" "0.4,0.25,0.18" trunk
    done) [ ("out", 0.07); ("in", -0.07) ];
  finish header "motion_blur.humanoc"
