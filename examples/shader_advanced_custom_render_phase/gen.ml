(* Bevy examples/shader_advanced/custom_render_phase.rs
   -> GLB parts (MIT/Apache upstream). Semantics copied:
   Circle r=4 white base; Cuboid(1) srgb_u8(124,144,255)
   at bevy (0,0.5,0) and Sphere r=0.5 srgb_u8(124,255,144)
   at (2,0.5,0), both marked DrawStencil; PointLight
   (4,8,4) shadows; Camera3d (-2,4.5,9)->origin, Msaa::Off.
   A custom SortedRenderPhase (Stencil3d) redraws the
   marked meshes with assets/shaders/custom_stencil.wesl,
   whose fragment outputs unlit red (1,0,0,1): the visible
   result is an unlit red cube and sphere on the white
   disc. Bevy Y-up -> bob Z-up (x,y,z)->(x,-z,y).
   BLOCKED / approximation (registered, not faked):
   - custom render phase / stencil pipeline / phase
     sorting / GPU preprocessing: no bob surface. The
     phase's visible output (unlit red overdraw) is
     reproduced with the neon preset; the underlying
     blue/green StandardMaterials never show upstream
     either (overdrawn), so nothing visible is lost.
   - shadow maps -> bob path-traced shadows; Msaa::Off
     has no bob knob (bob AA is its own).
   Parts are GLB via tools/hb_geometry.ml (hb_geometry); cwd = this directory. *)
#use "../../tools/hb_geometry.ml";;

let dir = Filename.dirname Sys.argv.(0)

let humanoc = {|# Bevy examples/shader_advanced/custom_render_phase.rs
# semantic copy (MIT/Apache bevy): Circle r=4 white,
# Cuboid(1) at bevy (0,0.5,0) + Sphere r=0.5 at
# (2,0.5,0) marked DrawStencil, PointLight (4,8,4),
# Camera3d (-2,4.5,9)->origin. Custom Stencil3d phase
# redraws marked meshes unlit red (custom_stencil.wesl
# fragment = (1,0,0,1)). Bevy Y-up -> bob Z-up
# (x,y,z)->(x,-z,y).
# BLOCKED / approximation (registered, not faked):
# - custom phase/stencil pipeline: no bob surface; its
#   visible unlit-red overdraw = neon preset here. The
#   blue/green base materials are overdrawn upstream
#   too, so no visible loss. Shadow maps -> bob
#   path-traced shadows; Msaa::Off no bob knob.
# Regenerate: (cd examples/shader_advanced_custom_render_phase && ocaml gen.ml)
# Similarity redo (2026-12-30, docs/SIMILARITY.md):
# flat ClearColor background, point 1002W + area fill.
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/shader_advanced_custom_render_phase/shader_advanced_custom_render_phase.humanoc \
#     --out build/examples/shader_advanced_custom_render_phase --fast --size 854x480 \
#     --frames 150 --fps 30 --render shader_advanced_custom_render_phase.gif
schema=humanoc-project/1
character_id=704
topology=bevy-shader-advanced-custom-render-phase/1
params_hash=shader_advanced_custom_render_phase
rig=none
ground=false
camera=-0.9,-4.3,2.2:0.8,0,0.35:45
light=point:4,-4,8:1,1,1:1002:0
light=area:-2,-8,6:0,0,0:1,1,1:150:8,5
background=0.169,0.173,0.184:1.7
part=base:base.glb:matte:1,1,1
part=cube:cube.glb:neon:1,0,0
part=ball:ball.glb:neon:1,0,0
|}

let () =
  Hb_geometry.disc_scene (Filename.concat dir "base.glb") (0., 0., 0.) 4. 0.02 48;
  Hb_geometry.box_scene (Filename.concat dir "cube.glb") (0., 0., 0.5)
    (1., 1., 1.) 0.;
  Hb_geometry.sphere_scene (Filename.concat dir "ball.glb") (2., 0., 0.5)
    0.5 24 16;
  let oc =
    open_out
      (Filename.concat dir
         "shader_advanced_custom_render_phase.humanoc")
  in
  output_string oc humanoc;
  close_out oc;
  print_endline "shader_advanced_custom_render_phase: 3 glb"
