(* Bevy examples/shader_advanced/custom_vertex_attribute.rs
   -> GLB parts (MIT/Apache upstream). Semantics copied:
   Cuboid(1) at bevy (0,0.5,0) with a custom vertex
   attribute BlendColor (id 988540917, Float32x4) =
   [1,0,0,1] on all 24 vertices; CustomMaterial uniform
   colour WHITE; shader (custom_vertex_attribute.wesl)
   fragment = material.color * blend_color, i.e. unlit
   pure red; Camera3d (-2,2.5,5)->origin; no lights.
   Bevy Y-up -> bob Z-up (x,y,z)->(x,-z,y).
   BLOCKED / approximation (registered, not faked):
   - custom vertex attribute / vertex buffer layout
     specialization / AsBindGroup uniform: no bob
     surface (GLB parts carry position+normal only).
     The attribute's visible result (uniform red,
     unlit) is reproduced with the neon preset; a
     non-uniform attribute would need subdivision.
   Parts are GLB via tools/hb_geometry.ml (hb_geometry); cwd = this directory. *)
#use "../../tools/hb_geometry.ml";;

let dir = Filename.dirname Sys.argv.(0)

let humanoc = {|# Bevy examples/shader_advanced/custom_vertex_attribute.rs
# semantic copy (MIT/Apache bevy): Cuboid(1) at bevy
# (0,0.5,0), custom BlendColor attribute [1,0,0,1] on
# all 24 vertices, material uniform WHITE, fragment =
# colour * blend_color (unlit red); Camera3d
# (-2,2.5,5)->origin, no lights. Bevy Y-up -> bob Z-up
# (x,y,z)->(x,-z,y): cube bob (0,0,0.5).
# BLOCKED / approximation (registered, not faked):
# - custom vertex attribute/layout/bind group: no bob
#   surface; visible result (unlit red) = neon preset.
#   Weak sun only so the project has a light.
# Regenerate: (cd examples/shader_advanced_custom_vertex_attribute && ocaml gen.ml)
# Similarity redo (2026-12-30, docs/SIMILARITY.md):
# flat ClearColor background (was gradient world).
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/shader_advanced_custom_vertex_attribute/shader_advanced_custom_vertex_attribute.humanoc \
#     --out build/examples/shader_advanced_custom_vertex_attribute --fast --size 854x480 \
#     --frames 150 --fps 30 --render shader_advanced_custom_vertex_attribute.gif
schema=humanoc-project/1
character_id=706
topology=bevy-shader-advanced-custom-vertex-attribute/1
params_hash=shader_advanced_custom_vertex_attribute
rig=none
ground=false
camera=-2,-5,2.5:0,0,0:45
light=sun:-0.35,0.3,-0.89:1,1,1:1
background=0.169,0.173,0.184:1.7
part=cube:cube.glb:neon:1,0,0
|}

let () =
  Hb_geometry.box_scene (Filename.concat dir "cube.glb") (0., 0., 0.5)
    (1., 1., 1.) 0.;
  let oc =
    open_out
      (Filename.concat dir
         "shader_advanced_custom_vertex_attribute.humanoc")
  in
  output_string oc humanoc;
  close_out oc;
  print_endline "shader_advanced_custom_vertex_attribute: 1 glb"
