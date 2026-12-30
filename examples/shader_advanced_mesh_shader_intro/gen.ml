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
#use "../../tools/glb.ml";;

let dir = Filename.dirname Sys.argv.(0)

let header = {|# Bevy examples/shader_advanced/mesh_shader_intro.rs
# semantic copy (MIT/Apache bevy): Cuboid(0.5)
# srgb_u8(124,144,255) at bevy (0,0.5,0), PointLight
# (4,8,4), Camera3d (-9,1,-9)->(9,4,9); mesh shader
# emits 0.2 cubes at integer workgroup coords, count
# vec3u(time) growing, colour id/num_workgroups.
# Bevy Y-up -> bob Z-up (x,y,z)->(x,-z,y).
# BLOCKED / approximation (registered, not faked):
# - task/mesh shaders: no bob surface; t=9 snapshot
#   baked (9x9 merged neon rows). Growth, sine culling,
#   GPU-limit cutoff frozen/blocked. Msaa::Off no knob.
# Regenerate: (cd examples/shader_advanced_mesh_shader_intro && ocaml gen.ml)
# Similarity redo (2026-12-30, docs/SIMILARITY.md):
# representative later snapshot t=9 (9x9 rows of
# 0.45 cubes merged per row, colour x/9,y/9,0.3),
# flat ClearColor background, point 1002W.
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
light=point:4,-4,8:1,1,1:1002:0
background=0.169,0.173,0.184:1.7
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
  (* t=9 snapshot: 9x9 rows (x,y), each merging the
     9 cubes at bevy z=0..8 (bob y=0..-8) of half_size
     0.225 into one GLB; colour (x/9, y/9, 0.3) keeps
     the front-face id/num_workgroups gradient. *)
  let cube_verts (cx, cy, cz) h =
    let faces =
      [ ((1.,0.,0.), [(1.,-1.,-1.);(1.,1.,-1.);(1.,1.,1.);(1.,-1.,1.)]);
        ((-1.,0.,0.), [(-1.,1.,-1.);(-1.,-1.,-1.);(-1.,-1.,1.);(-1.,1.,1.)]);
        ((0.,1.,0.), [(1.,1.,-1.);(-1.,1.,-1.);(-1.,1.,1.);(1.,1.,1.)]);
        ((0.,-1.,0.), [(-1.,-1.,-1.);(1.,-1.,-1.);(1.,-1.,1.);(-1.,-1.,1.)]);
        ((0.,0.,1.), [(-1.,-1.,1.);(1.,-1.,1.);(1.,1.,1.);(-1.,1.,1.)]);
        ((0.,0.,-1.), [(-1.,1.,-1.);(1.,1.,-1.);(1.,-1.,-1.);(-1.,-1.,-1.)]) ]
    in
    List.concat_map (fun (n, quad) ->
      List.map (fun (dx, dy, dz) ->
        ((cx +. h *. dx, cy +. h *. dy, cz +. h *. dz), n)) quad)
      faces
  in
  for x = 0 to 8 do
    for y = 0 to 8 do
      let name = Printf.sprintf "ms_%d_%d" x y in
      let verts = ref [] and tris = ref [] in
      for z = 0 to 8 do
        let base = List.length !verts in
        verts := !verts @ cube_verts
          (float x, float (-z), float y) 0.225;
        for f = 0 to 5 do
          let b = base + f * 4 in
          tris := (b, b+1, b+2) :: (b, b+2, b+3) :: !tris
        done
      done;
      Glb.write (Filename.concat dir (name ^ ".glb"))
        !verts (List.rev !tris);
      Printf.fprintf oc
        "part=%s:%s.glb:neon:%.4f,%.4f,0.3000\n" name name
        (float x /. 9.) (float y /. 9.)
    done
  done;
  close_out oc;
  print_endline "shader_advanced_mesh_shader_intro: 82 glb"
