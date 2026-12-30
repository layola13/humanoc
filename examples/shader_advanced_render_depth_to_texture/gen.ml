(* Bevy examples/shader_advanced/render_depth_to_texture.rs
   -> GLB parts (MIT/Apache upstream). Semantics copied:
   Cuboid(3) WHITE at origin, rotating (1.5/1.1/-1.3
   rad/s); depth-only Camera3d at bevy (-4,-5,5)->origin
   (RenderTarget::None, DepthPrepass, order -1) whose
   depth buffer is copied to a texture shown on a plane:
   Plane3d normal +Z half-size 2, scaled 2.5 (10x10) at
   (10,4,0); PointLight default at (5,6,7); main
   Camera3d (5,2,30)->(5,2,0), Msaa::Off; WASD orbits
   the depth camera; instructions Text.
   Bevy Y-up -> bob Z-up (x,y,z)->(x,-z,y): plane bob
   centre (10,0,4) facing -y, camera (5,-30,2).
   BLOCKED / approximation (registered, not faked):
   - depth-only camera / depth texture copy / sampling
     material: no bob surface. The depth image is
     approximated by an 8x8 tile grid on the plane with
     a radial depth-like gradient (bright centre cube
     silhouette fading out), neon = unlit shader output.
     It is a static approximation, not a real depth
     render, and does not update with WASD/rotation.
   - cube rotation + WASD orbit: t=0 pose baked.
   - Text instructions excluded (UI).
   Parts are GLB via tools/hb_geometry.ml (hb_geometry); cwd = this directory. *)
#use "../../tools/hb_geometry.ml";;

let dir = Filename.dirname Sys.argv.(0)

let header = {|# Bevy examples/shader_advanced/render_depth_to_texture.rs
# semantic copy (MIT/Apache bevy): Cuboid(3) WHITE at
# origin rotating; depth-only camera (-4,-5,5)->origin
# copies depth to a texture shown on 10x10 plane at
# bevy (10,4,0) facing +Z; PointLight (5,6,7); main
# Camera3d (5,2,30)->(5,2,0); WASD orbits depth cam.
# Bevy Y-up -> bob Z-up (x,y,z)->(x,-z,y).
# BLOCKED / approximation (registered, not faked):
# - depth-only camera/depth texture: no bob surface;
#   plane shows static 8x8 radial-gradient tile approx
#   of the depth image (neon), not a real depth render.
# - rotation/WASD frozen at t=0; Text excluded (UI).
# Regenerate: (cd examples/shader_advanced_render_depth_to_texture && ocaml gen.ml)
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
light=point:5,-7,6:1,1,1:3000:0
part=cube:cube.glb:plastic:1,1,1
|}

let () =
  Hb_geometry.box_scene (Filename.concat dir "cube.glb") (0., 0., 0.)
    (3., 3., 3.) 0.;
  let oc =
    open_out
      (Filename.concat dir
         "shader_advanced_render_depth_to_texture.humanoc")
  in
  output_string oc header;
  (* 8x8 depth-image tiles on the 10x10 plane, bob centre
     (10,0,4); grey = radial falloff (near = bright) *)
  for i = 0 to 7 do
    for j = 0 to 7 do
      let name = Printf.sprintf "depth_%d_%d" i j in
      let x = 10. -. 5. +. (float i +. 0.5) *. 1.25
      and z = 4. -. 5. +. (float j +. 0.5) *. 1.25 in
      Hb_geometry.box_scene (Filename.concat dir (name ^ ".glb"))
        (x, 0., z) (1.25, 0.05, 1.25) 0.;
      let dx = (float i -. 3.5) /. 4.
      and dz = (float j -. 3.5) /. 4. in
      let d = sqrt (dx *. dx +. dz *. dz) in
      let g = max 0.05 (0.95 -. 0.85 *. d) in
      Printf.fprintf oc "part=%s:%s.glb:neon:%.4f,%.4f,%.4f\n"
        name name g g g
    done
  done;
  close_out oc;
  print_endline "shader_advanced_render_depth_to_texture: 65"
