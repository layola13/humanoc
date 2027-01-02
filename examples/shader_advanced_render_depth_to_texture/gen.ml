(* Bevy examples/shader_advanced/render_depth_to_texture.rs
   -> GLB parts (MIT/Apache upstream). Semantics copied:
   Cuboid(3) WHITE at origin, rotating (1.5/1.1/-1.3
   rad/s); depth-only Camera3d at bevy (-4,-5,5)->origin
   (RenderTarget::None, DepthPrepass, order -1) whose
   depth buffer is copied to a texture shown on a plane:
   Plane3d normal +Z half-size 2, scaled 2.5 (10x10) at
   (10,4,0); PointLight default at (5,6,7); main
   Camera3d (5,2,30)->(5,2,0), Msaa::Off; WASD orbits
   the depth camera; lime gizmo cone at the depth
   camera; instructions Text.
   Bevy Y-up -> bob Z-up (x,y,z)->(x,-z,y): plane bob
   centre (10,0,4) facing -y, camera (5,-30,2), depth
   camera / gizmo cone bob (-4,-5,-5).
   Baked fragment output: show_depth_texture_material
   returns vec4(vec3(depth),1) unlit. Bevy reverse-Z
   depth = near / view_dist (near 0.1), clear depth 0,
   so the plane is black with a faint dark-grey cube
   silhouette (depth ~0.012-0.018) -- evaluated here
   per texel by ray-vs-rotated-cube in gen.ml and
   written as depth.png (256x256, generated, never
   committed), sampled uv=true on the plane part.
   BLOCKED / approximation (registered, not faked):
   - depth-only camera / depth texture copy / sampling
     material: no bob surface. The depth image is a
     static formula evaluation at the snapshot pose,
     not a real depth render; it does not update with
     WASD/rotation.
   - cube rotation + WASD orbit: snapshot pose baked
     (cube yaw 30deg, depth silhouette same pose).
   - gizmo cone: lime neon bars (rim + spokes), bob
     has no gizmo line surface.
   - Text instructions excluded (UI).
   Parts are GLB via tools/hb_geometry.ml (hb_geometry);
   cwd = this directory. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/texture_png.ml";;

let dir = Filename.dirname Sys.argv.(0)

let header = {|# Bevy examples/shader_advanced/render_depth_to_texture.rs
# semantic copy (MIT/Apache bevy): Cuboid(3) WHITE at
# origin rotating; depth-only camera (-4,-5,5)->origin
# copies depth to a texture shown on 10x10 plane at
# bevy (10,4,0) facing +Z; PointLight (5,6,7); main
# Camera3d (5,2,30)->(5,2,0); WASD orbits depth cam;
# lime gizmo cone at the depth camera.
# Bevy Y-up -> bob Z-up (x,y,z)->(x,-z,y).
# Baked: show_depth shader returns vec4(depth) unlit;
# reverse-Z depth = 0.1/view_dist, clear 0, so plane
# is black + faint cube silhouette, evaluated per
# texel in gen.ml into depth.png (256x256 generated).
# BLOCKED / approximation (registered, not faked):
# - depth-only camera/depth texture: no bob surface;
#   static formula depth image at snapshot pose, not
#   a real depth render, no WASD/rotation update.
# - gizmo cone = lime neon bars; Text excluded (UI).
# Regenerate: (cd examples/shader_advanced_render_depth_to_texture && ocaml gen.ml)
# Similarity redo line7 (2026-12-30, docs/SIMILARITY.md):
# bright radial-gradient disc retired (wrong sign: raw
# reverse-Z depth is near-black), true depth formula
# silhouette + lime camera cone added, flat ClearColor
# background; point 300W (998-calibrated 1002W probed:
# specular glow on the unlit-upstream plane, cube
# compensated by camera-side area fill).
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/shader_advanced_render_depth_to_texture/shader_advanced_render_depth_to_texture.humanoc \
#     --out build/examples/shader_advanced_render_depth_to_texture --fast --size 854x480 \
#     --frames 150 --fps 30 --render shader_advanced_render_depth_to_texture.gif
schema=humanoc-project/1
character_id=711
topology=bevy-shader-advanced-render-depth-to-texture/1
params_hash=shader_advanced_render_depth_to_texture
rig=none
ground=false
camera=5,-30,2:5,0,2:45
light=point:5,-7,6:1,1,1:300:0
light=area:-2,-12,4:0,0,0:1,1,1:600:8,5
background=0.169,0.173,0.184:1.7
part=cube:cube.glb:matte:1,1,1
part=plane:plane.glb:neon:1,1,1
|}

(* --- depth image: ray vs yaw-rotated cube, bevy frame --- *)
type vec3 = float * float * float

let sub (a, b, c) (d, e, f) : vec3 = (a -. d, b -. e, c -. f)
let add (a, b, c) (d, e, f) : vec3 = (a +. d, b +. e, c +. f)
let scale s (a, b, c) : vec3 = (s *. a, s *. b, s *. c)
let dot (a, b, c) (d, e, f) = a *. d +. b *. e +. c *. f
let cross (a, b, c) (d, e, f) : vec3 =
  (b *. f -. c *. e, c *. d -. a *. f, a *. e -. b *. d)
let norm v = sqrt (dot v v)
let normalize v = scale (1. /. norm v) v

let cam : vec3 = (-4., -5., 5.)
let fwd = normalize (sub (0., 0., 0.) cam)
let right = normalize (cross fwd (0., 1., 0.))
let cam_up = cross right fwd
let tan_half = tan (acos (-1.) /. 8.) (* fov 45deg *)

(* cube yaw 30deg about bevy Y; ray into cube-local frame *)
let yaw = 30. *. acos (-1.) /. 180.
let rot_y_inv (x, y, z) : vec3 =
  (x *. cos yaw -. z *. sin yaw, y, x *. sin yaw +. z *. cos yaw)

let ray_hit_view_dist u v =
  (* u,v in 0..1, v from bottom *)
  let dir =
    normalize
      (add fwd
         (add
            (scale ((2. *. u -. 1.) *. tan_half) right)
            (scale ((2. *. v -. 1.) *. tan_half) cam_up)))
  in
  let o = rot_y_inv cam and d = rot_y_inv dir in
  let (ox, oy, oz) = o and (dx, dy, dz) = d in
  let slab o d =
    if abs_float d < 1e-9 then
      if o < -1.5 || o > 1.5 then None else Some (-1e9, 1e9)
    else
      let t1 = (-1.5 -. o) /. d and t2 = (1.5 -. o) /. d in
      Some (min t1 t2, max t1 t2)
  in
  match (slab ox dx, slab oy dy, slab oz dz) with
  | Some (ax, bx), Some (ay, by), Some (az, bz) ->
      let tmin = max ax (max ay az) and tmax = min bx (min by bz) in
      if tmax < tmin || tmax < 0. then None
      else
        let t = if tmin > 0. then tmin else tmax in
        (* view-axis distance, not ray length *)
        Some (t *. dot dir fwd)
  | _ -> None

let srgb_byte linear =
  let s =
    if linear <= 0.0031308 then 12.92 *. linear
    else 1.055 *. (linear ** (1. /. 2.4)) -. 0.055
  in
  max 0 (min 255 (int_of_float (255. *. s +. 0.5)))

let depth_pixel x y =
  (* PNG row y from top; texture v from bottom *)
  let u = (float x +. 0.5) /. 256.
  and v = 1. -. (float y +. 0.5) /. 256. in
  match ray_hit_view_dist u v with
  | None -> (0, 0, 0)
  | Some view_dist ->
      (* depth = 0.1/view_dist; 0.02 = /5 display
         compensation for bob neon texture gain
         (probed: unscaled silhouette rendered ~90/255
         vs upstream faint ~26/255) *)
      let g = srgb_byte (0.02 /. view_dist) in
      (g, g, g)

(* --- lime gizmo cone bars, bob frame --- *)
let bob_of_bevy (x, y, z) : vec3 = (x, -.z, y)

let cone_parts oc =
  let apex = bob_of_bevy cam in
  let cdir = normalize (sub (0., 0., 0.) apex) in
  let base_c = add apex (scale 3. cdir) in
  let u = normalize (cross cdir (0., 0., 1.)) in
  let w = cross cdir u in
  let rim_pt k =
    let th = 2. *. acos (-1.) *. float k /. 12. in
    add base_c
      (add (scale (cos th) u) (scale (sin th) w))
  in
  let n = ref 0 in
  let bar a b =
    incr n;
    let name = Printf.sprintf "cone_%d" !n in
    Hb_geometry.bar_scene
      (Filename.concat dir (name ^ ".glb")) a b 0.035;
    Printf.fprintf oc "part=%s:%s.glb:neon:0.02,0.55,0.02\n"
      name name
  in
  for k = 0 to 11 do
    bar (rim_pt k) (rim_pt ((k + 1) mod 12))
  done;
  for k = 0 to 5 do
    bar apex (rim_pt (2 * k))
  done

let () =
  Hb_geometry.box_scene (Filename.concat dir "cube.glb") (0., 0., 0.)
    (3., 3., 3.) 30.;
  Hb_geometry.box_scene (Filename.concat dir "plane.glb")
    (10., 0., 4.) (10., 0.05, 10.) 0.;
  Texture_png.write_png
    (Filename.concat dir "depth.png") 256 256 depth_pixel;
  let oc =
    open_out
      (Filename.concat dir
         "shader_advanced_render_depth_to_texture.humanoc")
  in
  output_string oc header;
  cone_parts oc;
  output_string oc "texture=plane;file=depth.png;tscale=1;uv=true\n";
  close_out oc;
  print_endline
    "shader_advanced_render_depth_to_texture: cube+plane+cone"
