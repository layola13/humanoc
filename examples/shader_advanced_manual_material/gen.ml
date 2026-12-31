(* Bevy examples/shader_advanced/manual_material.rs -> GLB
   parts (MIT/Apache upstream). Semantics copied: a
   manually-implemented material (ErasedRenderAsset +
   MaterialBindGroupAllocator, no Material trait):
   Cuboid(2) at bevy (0,0.5,0) with ImageMaterial
   sampling branding/icon.png (manual_material.wesl
   fragment = texture sample, unlit), PointLight (4,8,4)
   shadows, Camera3d (-2.5,4.5,9)->origin.
   Bevy Y-up -> bob Z-up (x,y,z)->(x,-z,y).
   The icon is the real upstream asset now: pinned fetch
   (size+md5 verified, never committed; texture example
   precedent), sampled by bob UV photo map (cuboid
   GLB UVs, uv=true).
   BLOCKED / approximation (registered, not faked):
   - manual material registration / bind-group allocator
     / specialization: no bob surface. Texture sampling
     lowered to the project texture= key with uv=true:
     the icon fits each face as upstream, but bob's UV
     orientation rotates the birds vs bevy Cuboid UVs
     (boxed mapping was probed first: its tile phase
     cuts the disc across face edges).
   - unlit sample -> matte under point + area fill.
   Parts are GLB via tools/hb_geometry.ml (hb_geometry);
   cwd = this directory. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/bevy_asset.ml";;

let dir = Filename.dirname Sys.argv.(0)

let humanoc = {|# Bevy examples/shader_advanced/manual_material.rs
# semantic copy (MIT/Apache bevy): manual material
# (erased render asset + bind-group allocator) sampling
# branding/icon.png on Cuboid(2) at bevy (0,0.5,0),
# PointLight (4,8,4), Camera3d (-2.5,4.5,9)->origin.
# Bevy Y-up -> bob Z-up (x,y,z)->(x,-z,y).
# Icon is the real upstream asset: pinned fetch by
# gen.ml (size+md5 verified, never committed).
# BLOCKED / approximation (registered, not faked):
# - manual material machinery: no bob surface. Texture
#   lowered to texture= uv=true (bob UV photo map over
#   cuboid GLB UVs): icon fits each face as upstream,
#   but bob UV orientation rotates the birds vs bevy
#   Cuboid UVs (boxed mapping cuts disc across edges).
# - unlit sample -> matte under point + area fill.
# Regenerate: (cd examples/shader_advanced_manual_material && ocaml gen.ml)
# Similarity redo line7 (2026-12-30, docs/SIMILARITY.md):
# stand-in disc/beak icon retired for the real pinned
# branding/icon.png (dark disc + light birds per face);
# flat ClearColor background, point 1002W (/998).
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/shader_advanced_manual_material/shader_advanced_manual_material.humanoc \
#     --out build/examples/shader_advanced_manual_material --fast --size 854x480 \
#     --frames 150 --fps 30 --render shader_advanced_manual_material.gif
schema=humanoc-project/1
character_id=709
topology=bevy-shader-advanced-manual-material/1
params_hash=shader_advanced_manual_material
rig=none
ground=false
camera=-2.5,-9,4.5:0,0,0:45
light=point:4,-4,8:1,1,1:1002:0
light=area:0,-8,5:0,0,0.5:1,1,1:180:9,6
background=0.169,0.173,0.184:1.7
part=cube:cube.glb:matte:1,1,1
texture=cube;file=icon.png;tscale=1;uv=true
|}

let () =
  Hb_geometry.box_scene (Filename.concat dir "cube.glb") (0., 0., 0.5)
    (2., 2., 2.) 0.;
  Bevy_asset.fetch "assets/branding"
    [ ("icon.png", 15860, "45810e521ac1eee4c0c09b1d40cb7ecd") ];
  let oc =
    open_out
      (Filename.concat dir
         "shader_advanced_manual_material.humanoc")
  in
  output_string oc humanoc;
  close_out oc;
  print_endline "shader_advanced_manual_material: 1 glb + icon.png"
