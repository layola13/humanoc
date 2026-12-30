(* Bevy examples/shader_advanced/compute_mesh.rs -> GLB parts
   (MIT/Apache upstream). Semantics copied: one mesh handle
   whose vertex/index buffers are filled on the GPU by a
   compute shader (assets/shaders/compute_mesh.wesl) with a
   hardcoded cube, half_size 1.5 (3x3x3); two users of the
   handle at bevy (-2.5,1.5,0) RED_400 and (2.5,1.5,0)
   SKY_400; Circle r=4 white base; PointLight (4,8,4)
   shadows; Camera3d (-2.5,4.5,9)->origin; ClearColor
   BLACK. Bevy Y-up -> bob Z-up (x,y,z)->(x,-z,y).
   BLOCKED / approximation (registered, not faked):
   - compute shader + mesh_allocator slab / storage-buffer
     fill: bob has no GPU compute or render-world mesh
     surface; the exact cube the shader writes is baked
     into GLB parts on the CPU instead. The visible result
     (two 3-cubes sharing one geometry) is preserved, the
     GPU generation mechanism is not.
   - point-light shadow maps: bob path-traced shadows.
   Parts are GLB (AGENTS.md default, not OBJ) via
   tools/glb.ml; run with cwd = this directory. *)
#use "../../tools/glb.ml";;

let dir = Filename.dirname Sys.argv.(0)
let pi = 4.0 *. atan 1.0

(* flat disc (Circle r, 0.02 thick so bob sees a solid) *)
let write_disc path r z =
  let n = 48 in
  let ring zz =
    List.init n (fun i ->
      let a = 2. *. pi *. float i /. float n in
      (r *. cos a, r *. sin a, zz))
  in
  let top = ring (z +. 0.01) and bot = ring (z -. 0.01) in
  let verts =
    ((0., 0., z +. 0.01), (0., 0., 1.))
    :: ((0., 0., z -. 0.01), (0., 0., -1.))
    :: List.map (fun p -> (p, (0., 0., 1.))) top
    @ List.map (fun p -> (p, (0., 0., -1.))) bot
  in
  let tris = ref [] in
  for i = 0 to n - 1 do
    let j = (i + 1) mod n in
    tris := (0, 2 + i, 2 + j) :: (1, 2 + n + j, 2 + n + i) :: !tris;
    tris :=
      (2 + i, 2 + n + i, 2 + n + j) :: (2 + i, 2 + n + j, 2 + j)
      :: !tris
  done;
  Glb.write path verts !tris

let humanoc = {|# Bevy examples/shader_advanced/compute_mesh.rs semantic
# copy (MIT/Apache bevy): compute shader fills a mesh
# buffer with a hardcoded 3x3x3 cube (half_size 1.5);
# two users at bevy (-2.5,1.5,0) tailwind RED_400 and
# (2.5,1.5,0) SKY_400, Circle r=4 white base, PointLight
# (4,8,4), Camera3d (-2.5,4.5,9)->origin, ClearColor
# BLACK. Bevy Y-up -> bob Z-up (x,y,z)->(x,-z,y):
# cubes bob (+-2.5,0,1.5), camera (-2.5,-9,4.5).
# BLOCKED / approximation (registered, not faked):
# - GPU compute mesh generation (mesh_allocator slabs,
#   storage buffers, render-world-only mesh): no bob
#   surface; the shader's exact cube is CPU-baked to GLB.
#   Mechanism blocked, visible geometry preserved.
# - shadow maps -> bob path-traced shadows.
# Regenerate: (cd examples/shader_advanced_compute_mesh && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/shader_advanced_compute_mesh/shader_advanced_compute_mesh.humanoc \
#     --out build/examples/shader_advanced_compute_mesh --fast --size 854x480 \
#     --frames 150 --fps 30 --render shader_advanced_compute_mesh.gif
schema=humanoc-project/1
character_id=701
topology=bevy-shader-advanced-compute-mesh/1
params_hash=shader_advanced_compute_mesh
rig=none
ground=false
background=0,0,0
camera=-2.5,-9,4.5:0,0,0:45
light=point:4,-4,8:1,1,1:3000:0
part=cube_red:cube_red.glb:plastic:0.973,0.443,0.443
part=cube_sky:cube_sky.glb:plastic:0.220,0.741,0.973
part=base:base.glb:matte:1,1,1
|}

let () =
  Glb.write_box (Filename.concat dir "cube_red.glb")
    (-2.5, 0., 1.5) (3., 3., 3.) 0.;
  Glb.write_box (Filename.concat dir "cube_sky.glb")
    (2.5, 0., 1.5) (3., 3., 3.) 0.;
  write_disc (Filename.concat dir "base.glb") 4. 0.;
  let oc =
    open_out
      (Filename.concat dir "shader_advanced_compute_mesh.humanoc")
  in
  output_string oc humanoc;
  close_out oc;
  print_endline "shader_advanced_compute_mesh: 3 glb + humanoc"
