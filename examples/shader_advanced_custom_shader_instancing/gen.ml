(* Bevy examples/shader_advanced/custom_shader_instancing.rs
   -> GLB parts (MIT/Apache upstream). Semantics copied:
   one Cuboid(0.5) mesh drawn 100 times in a single
   instanced draw call; instance data for x,y in
   0.1..1.0 step 0.1: position bevy (x*10-5, y*10-5, 0),
   colour hsla(x*360, y, 0.5, 1); Camera3d (0,0,15)
   ->origin, NoFrustumCulling + NoIndirectDrawing.
   Bevy Y-up -> bob Z-up (x,y,z)->(x,-z,y): cube grid in
   bob XZ plane. Custom shader is unlit instance colour.
   BLOCKED / approximation (registered, not faked):
   - custom instancing (instance buffer, draw_indexed
     with instance count, phase item): no bob surface;
     100 instances baked as 100 GLB parts (neon = unlit).
     Visible grid/colours preserved, one-draw-call
     mechanism blocked.
   Parts are GLB via tools/hb_geometry.ml (hb_geometry); cwd = this directory. *)
#use "../../tools/hb_geometry.ml";;

let dir = Filename.dirname Sys.argv.(0)

(* Hsla(h degrees, s, l=0.5) -> sRGB *)
let hsl_rgb h s =
  let h = mod_float (mod_float h 360. +. 360.) 360. in
  let c = s in
  let x = c *. (1. -. abs_float (mod_float (h /. 60.) 2. -. 1.)) in
  let m = 0.5 -. c /. 2. in
  let (r, g, b) =
    if h < 60. then (c, x, 0.)
    else if h < 120. then (x, c, 0.)
    else if h < 180. then (0., c, x)
    else if h < 240. then (0., x, c)
    else if h < 300. then (x, 0., c)
    else (c, 0., x)
  in
  (r +. m, g +. m, b +. m)

let header = {|# Bevy examples/shader_advanced/custom_shader_instancing.rs
# semantic copy (MIT/Apache bevy): Cuboid(0.5) drawn as
# 100 instances in one draw call; x,y in 0.1..1.0,
# position bevy (x*10-5,y*10-5,0), colour
# hsla(x*360,y,0.5); Camera3d (0,0,15)->origin. Bevy
# Y-up -> bob Z-up (x,y,z)->(x,-z,y).
# BLOCKED / approximation (registered, not faked):
# - custom instancing mechanism: no bob surface; 100
#   instances baked as GLB parts, neon = unlit shader
#   colour. Weak sun only so the project has a light.
# Regenerate: (cd examples/shader_advanced_custom_shader_instancing && ocaml gen.ml)
# Similarity redo (2026-12-30, docs/SIMILARITY.md):
# flat ClearColor background (was gradient world).
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/shader_advanced_custom_shader_instancing/shader_advanced_custom_shader_instancing.humanoc \
#     --out build/examples/shader_advanced_custom_shader_instancing --fast --size 854x480 \
#     --frames 150 --fps 30 --render shader_advanced_custom_shader_instancing.gif
schema=humanoc-project/1
character_id=705
topology=bevy-shader-advanced-custom-shader-instancing/1
params_hash=shader_advanced_custom_shader_instancing
rig=none
ground=false
camera=0,-15,0:0,0,0:45
light=sun:0,-1,-0.2:1,1,1:1
background=0.169,0.173,0.184:1.7
|}

let () =
  let oc =
    open_out
      (Filename.concat dir
         "shader_advanced_custom_shader_instancing.humanoc")
  in
  output_string oc header;
  for xi = 1 to 10 do
    for yi = 1 to 10 do
      let x = float xi /. 10. and y = float yi /. 10. in
      let name = Printf.sprintf "inst_%d_%d" xi yi in
      Hb_geometry.box_scene (Filename.concat dir (name ^ ".glb"))
        (x *. 10. -. 5., 0., y *. 10. -. 5.)
        (0.5, 0.5, 0.5) 0.;
      let (r, g, b) = hsl_rgb (x *. 360.) y in
      Printf.fprintf oc "part=%s:%s.glb:neon:%.4f,%.4f,%.4f\n"
        name name r g b
    done
  done;
  close_out oc;
  print_endline "shader_advanced_custom_shader_instancing: 100"
