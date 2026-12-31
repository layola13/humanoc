(* Bevy examples/shader_advanced/fullscreen_material.rs ->
   GLB parts (MIT/Apache upstream). Semantics copied:
   Cuboid(1) srgb(0.8,0.7,0.6) at origin, DirectionalLight
   illuminance 1000, Camera3d (0,0,5)->origin carrying a
   FullscreenEffect (FullscreenMaterialPlugin) whose
   shader (fullscreen_effect.wesl) is chromatic
   aberration with intensity animated by sine
   (FREQUENCY 2, MAX_INTENSITY 0.015), toggled with T;
   on-screen Text label. Bevy Y-up -> bob Z-up
   (x,y,z)->(x,-z,y).
   BLOCKED / approximation (registered, not faked):
   - FullscreenMaterial plugin/pass: no bob surface; CA
     lowered to lens=0.5 (bob vignette+fringes+grain
     bundle, post_processing precedent): fringes real,
     vignette/grain bob-extra, channel offsets and the
     sine intensity animation / T toggle blocked.
   - Text UI label excluded (UI).
   Parts are GLB via tools/hb_geometry.ml (hb_geometry); cwd = this directory. *)
#use "../../tools/hb_geometry.ml";;

let dir = Filename.dirname Sys.argv.(0)

let humanoc = {|# Line8 redo (<80): camera -2.3, lens 0.85 (audit 79 tiny square).
# Bevy examples/shader_advanced/fullscreen_material.rs
# semantic copy (MIT/Apache bevy): Cuboid(1)
# srgb(0.8,0.7,0.6) at origin, DirectionalLight 1000,
# Camera3d (0,0,5)->origin, FullscreenMaterial =
# chromatic aberration, intensity sine-animated
# (freq 2, max 0.015), T toggles. Bevy Y-up -> bob
# Z-up (x,y,z)->(x,-z,y).
# BLOCKED / approximation (registered, not faked):
# - fullscreen material pass: no bob surface; CA
#   lowered to lens=0.5 (bob bundle: fringes real,
#   vignette/grain extra, offsets/animation/toggle
#   blocked). Text label excluded (UI).
# Regenerate: (cd examples/shader_advanced_fullscreen_material && ocaml gen.ml)
# Similarity redo (2026-12-30, docs/SIMILARITY.md):
# flat ClearColor background, sun illuminance-1000
# calibration 1.0 + front area fill.
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/shader_advanced_fullscreen_material/shader_advanced_fullscreen_material.humanoc \
#     --out build/examples/shader_advanced_fullscreen_material --fast --size 854x480 \
#     --frames 150 --fps 30 --render shader_advanced_fullscreen_material.gif
schema=humanoc-project/1
character_id=708
topology=bevy-shader-advanced-fullscreen-material/1
params_hash=shader_advanced_fullscreen_material
rig=none
ground=false
camera=0,-2.3,0:0,0,0:45
light=sun:-0.35,0.3,-0.89:1,1,1:1
light=area:0,-6,3:0,0,0:1,1,1:140:7,5
background=0.169,0.173,0.184:1.7
lens=0.85
part=cube:cube.glb:matte:0.8,0.7,0.6
|}

let () =
  Hb_geometry.box_scene (Filename.concat dir "cube.glb") (0., 0., 0.)
    (1., 1., 1.) 0.;
  let oc =
    open_out
      (Filename.concat dir
         "shader_advanced_fullscreen_material.humanoc")
  in
  output_string oc humanoc;
  close_out oc;
  print_endline "shader_advanced_fullscreen_material: 1 glb"
