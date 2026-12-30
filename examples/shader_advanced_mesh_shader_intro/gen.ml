(* Bevy examples/shader_advanced/mesh_shader_intro.rs ->
   GLB parts (MIT/Apache upstream). Semantics copied:
   regular Cuboid(0.5) srgb_u8(124,144,255) at bevy
   (0,0.5,0), PointLight (4,8,4) shadows, Camera3d
   (-9,1,-9)->(9,4,9), Msaa::Off; plus a mesh-shader
   draw: task shader dispatches vec3u(time) mesh
   workgroups (grows unbounded), each mesh shader emits
   a hardcoded cube (half_size 0.1) at integer world
   coords = workgroup id, colour = id/num_workgroups
   times task payload colour (white), primitives culled
   in a sine wave over time.
   Bevy Y-up -> bob Z-up (x,y,z)->(x,-z,y).
   BLOCKED / approximation (registered, not faked):
   - task/mesh shaders (wgpu_mesh_shader): no bob
     surface. Snapshot at t=4 s baked: 4x4x4 grid of
     0.2 cubes at bevy integer coords 0..3, neon colour
     (x/4,y/4,z/4). Growth over time, sine culling and
     eventual GPU-limit disappearance blocked/frozen.
   Parts are GLB via tools/hb_geometry.ml (hb_geometry); cwd = this directory. *)
#use "../../tools/hb_geometry.ml";;

let dir = Filename.dirname Sys.argv.(0)

let header = {|# Bevy examples/shader_advanced/mesh_shader_intro.rs
# semantic copy (MIT/Apache bevy): Cuboid(0.5)
# srgb_u8(124,144,255) at bevy (0,0.5,0), PointLight
# (4,8,4), Camera3d (-9,1,-9)->(9,4,9); mesh shader
# emits 0.2 cubes at integer workgroup coords, count
# vec3u(time) growing, colour id/num_workgroups.
# Bevy Y-up -> bob Z-up (x,y,z)->(x,-z,y).
# BLOCKED / approximation (registered, not faked):
# - task/mesh shaders: no bob surface; t=4 snapshot
#   baked (4x4x4 neon cubes). Growth, sine culling,
#   GPU-limit cutoff frozen/blocked. Msaa::Off no knob.
# Regenerate: (cd examples/shader_advanced_mesh_shader_intro && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/shader_advanced_mesh_shader_intro/shader_advanced_mesh_shader_intro.humanoc \
#     --out build/examples/shader_advanced_mesh_shader_intro --fast --size 854x480 \
#     --frames 150 --fps 30 --render shader_advanced_mesh_shader_intro.gif
schema=humanoc-project/1
character_id=710
topology=bevy-shader-advanced-mesh-shader-intro/1
params_hash=shader_advanced_mesh_shader_intro
rig=none
ground=false
camera=-9,9,1:9,-9,4:45
light=point:4,-4,8:1,1,1:3000:0
part=cube:cube.glb:plastic:0.486,0.565,1
|}

let () =
  Hb_geometry.box_scene (Filename.concat dir "cube.glb") (0., 0., 0.5)
    (0.5, 0.5, 0.5) 0.;
  let oc =
    open_out
      (Filename.concat dir
         "shader_advanced_mesh_shader_intro.humanoc")
  in
  output_string oc header;
  for x = 0 to 3 do
    for y = 0 to 3 do
      for z = 0 to 3 do
        let name = Printf.sprintf "ms_%d_%d_%d" x y z in
        Hb_geometry.box_scene (Filename.concat dir (name ^ ".glb"))
          (float x, float (-z), float y)
          (0.2, 0.2, 0.2) 0.;
        Printf.fprintf oc
          "part=%s:%s.glb:neon:%.4f,%.4f,%.4f\n" name name
          (float x /. 4.) (float y /. 4.) (float z /. 4.)
      done
    done
  done;
  close_out oc;
  print_endline "shader_advanced_mesh_shader_intro: 65 glb"
