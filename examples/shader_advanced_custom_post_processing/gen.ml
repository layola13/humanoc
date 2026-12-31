(* Bevy examples/shader_advanced/custom_post_processing.rs
   -> GLB parts (MIT/Apache upstream). Semantics copied:
   Cuboid(1) srgb(0.8,0.7,0.6) at bevy (0,0.5,0),
   DirectionalLight illuminance 1000, Camera3d (0,0,5)
   ->origin with clear colour WHITE and a custom
   post-processing pass (assets/shaders/
   post_processing.wesl: chromatic aberration, intensity
   animated sin-based, max 0.015). Cube rotates
   (rotate_x 0.55 rad/s, rotate_z 0.15 rad/s).
   Bevy Y-up -> bob Z-up (x,y,z)->(x,-z,y).
   BLOCKED / approximation (registered, not faked):
   - custom fullscreen post pass / bind groups / view
     target ping-pong: no bob surface. Chromatic
     aberration lowered to the project lens= key (bob
     bundled vignette+fringes+grain; post_processing
     precedent): fringes real, vignette/grain bob-extra,
     per-channel offsets and intensity animation not
     reproduced (static strength).
   - cube rotation animation: no per-part animation
     surface; t=0 pose baked, 5 s video holds it.
   - directional illuminance has no bob unit; sun power
     calibrated for this scale.
   Parts are GLB via tools/hb_geometry.ml (hb_geometry); cwd = this directory. *)
#use "../../tools/hb_geometry.ml";;

let dir = Filename.dirname Sys.argv.(0)

let humanoc = {|# Bevy examples/shader_advanced/custom_post_processing.rs
# semantic copy (MIT/Apache bevy): Cuboid(1)
# srgb(0.8,0.7,0.6) at bevy (0,0.5,0), DirectionalLight
# illuminance 1000, Camera3d (0,0,5)->origin, clear
# WHITE, custom post pass = chromatic aberration
# (intensity animated, max 0.015). Bevy Y-up -> bob
# Z-up (x,y,z)->(x,-z,y): cube bob (0,0,0.5).
# BLOCKED / approximation (registered, not faked):
# - custom post-processing pass: no bob surface; CA
#   lowered to lens=0.25 (bob vignette+fringes+grain
#   bundle; fringes real, vignette/grain bob-extra,
#   channel offsets + intensity animation blocked).
# - cube rotation (0.55/0.15 rad/s): t=0 pose baked.
# Regenerate: (cd examples/shader_advanced_custom_post_processing && ocaml gen.ml)
# Similarity redo (2026-12-30, docs/SIMILARITY.md):
# white clear strength 0.6->5 (was grey), sun
# illuminance-1000 calibration 1.0 + area fill, cube
# yaw 35deg representative rotation pose.
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/shader_advanced_custom_post_processing/shader_advanced_custom_post_processing.humanoc \
#     --out build/examples/shader_advanced_custom_post_processing --fast --size 854x480 \
#     --frames 150 --fps 30 --render shader_advanced_custom_post_processing.gif
schema=humanoc-project/1
character_id=703
topology=bevy-shader-advanced-custom-post-processing/1
params_hash=shader_advanced_custom_post_processing
rig=none
ground=false
background=1,1,1:2.2
camera=0,-4.4,0:0,0,0.4:45
light=sun:0.3,0.85,-0.45:1,1,1:0.8
light=area:0,-6,3:0,0,0.5:1,1,1:12:7,5
lens=0.25
part=cube:cube.glb:matte:0.8,0.7,0.6
|}

let () =
  Hb_geometry.box_scene (Filename.concat dir "cube.glb") (0., 0., 0.5)
    (1., 1., 1.) 35.;
  let oc =
    open_out
      (Filename.concat dir
         "shader_advanced_custom_post_processing.humanoc")
  in
  output_string oc humanoc;
  close_out oc;
  print_endline "shader_advanced_custom_post_processing: 1 glb"
