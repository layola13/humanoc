(* Generator for examples/depth_of_field: Bevy
   examples/3d/depth_of_field.rs semantic copy
   (MIT/Apache-2.0 bevy). Upstream: DepthOfFieldExample.glb
   scene (circuit board + lava/matte spheres and cubes,
   lightmap) under Camera3d at (0,4.5,8.25) -> origin,
   TonyMcMapface tonemapping + Bloom::NATURAL, DepthOfField
   default Bokeh mode, focal_distance 7 m, aperture f/0.125
   (1/8, deliberately unrealistic), max_depth 14; ArrowUp/Down
   focal distance, ArrowLeft/Right f-number, Space cycles
   Bokeh/Gaussian/Off, help text UI; tweak_scene enables
   directional-light shadows and a CircuitBoard lightmap
   (exposure 10000). Bevy Y-up (x,y,z) -> humanoc Z-up
   (x,-z,y): camera (0,-8.25,4.5) -> origin, fov 45 (Bevy
   PerspectiveProjection default).
   Redo 2026-12-30 line3B (88->): real DepthOfFieldExample
   .glb (pinned fetch size+md5 via tools/bevy_asset.ml,
   never committed; 16 mesh nodes preset=gltf, node
   transforms/materials/textures as authored) replaces the
   procedural chip/cap/LED board. Sun/area lights stand in
   for the glTF Sun node + CircuitBoard lightmap (lightmap
   .hdr blocked, not faked). Blur is wired for real via the
   .humanoc aperture=/focus= knobs -> bob camera(aperture=,
   focus=) thin-lens DoF; conversion + residual blocked
   items are registered in depth_of_field.humanoc.
   Run: (cd examples/depth_of_field && ocaml gen.ml) *)
#use "../../tools/bevy_asset.ml";;

let header = {|# Bevy examples/3d/depth_of_field.rs semantic copy
# (MIT/Apache-2.0 bevy): DepthOfFieldExample.glb circuit-
# board scene, camera bevy (0,4.5,8.25)->origin fov 45,
# TonyMcMapface + Bloom::NATURAL, DepthOfField Bokeh by
# default, focal_distance 7 m, aperture f/0.125, max_depth
# 14; directional shadows on, CircuitBoard lightmap
# exposure 10000. Bevy Y-up -> humanoc Z-up (x,-z,y):
# camera (0,-8.25,4.5)->origin.
# Redo 2026-12-30 line3B (88->): real DepthOfFieldExample
# .glb 16 mesh nodes preset=gltf (pinned fetch size+md5,
# never committed) replaces procedural board; sun+area
# stand in for glTF Sun node + lightmap.
# DepthOfField wired via aperture=/focus= knobs -> bob
# camera(aperture=, focus=) thin-lens DoF (project_knobs).
# Conversion: focus = focal_distance = 7 m verbatim.
# bob aperture is a lens diameter in metres, bevy gives
# an f-number: D = f/N. f from bevy default sensor
# height 18.66 mm + fov 45 deg: f = 9.33/tan(22.5 deg)
# = 22.5 mm, so D = 22.5/0.125 = 180 mm -> aperture=0.18
# (deliberately unrealistic upstream, kept 1:1).
# Residual blocked / approximations:
# - Bokeh vs Gaussian mode, max_circle_of_confusion_
#   diameter cap (64 px) and max_depth 14 have no bob
#   knob: bob's own thin-lens kernel stands in, so blur
#   amount is calibrated by the D=f/N conversion above,
#   not pixel-identical to bevy's post-process CoC.
# - --fast draws no lens blur (bob warning, fail-closed
#   in humanoc verify): registered caliber, video AND
#   preview still alike: --no-fast --spp 2, never --fast
#   (preview still may use higher spp for legibility).
# - CircuitBoardLightmap.hdr: lightmap blocked, sun+area
#   stand in; shadow-casting is bob path tracing's own.
# - TonyMcMapface tonemapping + HDR: blocked; Bloom::
#   NATURAL wired as bloom=0.3 (bob render(bloom=), own
#   blur/threshold); Lava emissive strength 20 as authored
#   in the glTF material.
# - Arrow/Space focus+mode keys, help text UI: interactive/
#   UI, blocked/excluded; default Bokeh settings above are
#   the registered state.
# Regenerate: (cd examples/depth_of_field && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/depth_of_field/depth_of_field.humanoc \
#     --out build/examples/depth_of_field --spp 2 --size 854x480 \
#     --frames 150 --fps 30 --render depth_of_field.gif
schema=humanoc-project/1
character_id=12
topology=bevy-depth-of-field/1
params_hash=depth_of_field
rig=none
ground=false
camera=0,-8.25,4.5:0,0,0:45
light=sun:0.35,0.45,-1:1,0.98,0.94:4
light=area:-3.5,-5,5:0,0,0:0.9,0.95,1:250:6,3.5
bloom=0.3
aperture=0.18
focus=7
background=0.169,0.173,0.184:2.05
exposure=-0.2
part=circuit_board:DepthOfFieldExample.glb@CircuitBoard:gltf:1,1,1
part=sphere_000:DepthOfFieldExample.glb@Sphere:gltf:1,1,1
part=cube_000:DepthOfFieldExample.glb@Cube:gltf:1,1,1
part=sphere_001:DepthOfFieldExample.glb@Sphere.001:gltf:1,1,1
part=sphere_002:DepthOfFieldExample.glb@Sphere.002:gltf:1,1,1
part=cube_001:DepthOfFieldExample.glb@Cube.001:gltf:1,1,1
part=sphere_003:DepthOfFieldExample.glb@Sphere.003:gltf:1,1,1
part=sphere_004:DepthOfFieldExample.glb@Sphere.004:gltf:1,1,1
part=cube_002:DepthOfFieldExample.glb@Cube.002:gltf:1,1,1
part=sphere_005:DepthOfFieldExample.glb@Sphere.005:gltf:1,1,1
part=sphere_006:DepthOfFieldExample.glb@Sphere.006:gltf:1,1,1
part=sphere_007:DepthOfFieldExample.glb@Sphere.007:gltf:1,1,1
part=sphere_008:DepthOfFieldExample.glb@Sphere.008:gltf:1,1,1
part=sphere_009:DepthOfFieldExample.glb@Sphere.009:gltf:1,1,1
part=cube_003:DepthOfFieldExample.glb@Cube.003:gltf:1,1,1
part=sphere_010:DepthOfFieldExample.glb@Sphere.010:gltf:1,1,1
|}

let () =
  let dir = Filename.dirname Sys.argv.(0) in
  Bevy_asset.fetch "assets/models/DepthOfFieldExample"
    [ ("DepthOfFieldExample.glb", 1506204,
       "eeee606287050eb3fc1b7d826fad4c7f") ];
  let oc = open_out (Filename.concat dir "depth_of_field.humanoc") in
  output_string oc header;
  close_out oc;
  print_endline "depth_of_field: DepthOfFieldExample.glb 16 nodes + .humanoc written"
