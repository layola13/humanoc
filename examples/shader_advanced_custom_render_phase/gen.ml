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
   Parts are GLB via tools/glb.ml; cwd = this directory. *)
#use "../../tools/glb.ml";;

let dir = Filename.dirname Sys.argv.(0)
let pi = 4.0 *. atan 1.0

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

(* UV sphere, centre (cx,cy,cz) bob coords, radius r *)
let write_sphere path (cx, cy, cz) r =
  let nu = 24 and nv = 16 in
  let pt i j =
    let th = 2. *. pi *. float i /. float nu
    and ph = pi *. float j /. float nv in
    let d =
      (sin ph *. cos th, sin ph *. sin th, cos ph)
    in
    let (dx, dy, dz) = d in
    ((cx +. r *. dx, cy +. r *. dy, cz +. r *. dz), d)
  in
  let verts =
    List.concat_map
      (fun j -> List.init nu (fun i -> pt i j))
      (List.init (nv + 1) (fun j -> j))
  in
  let tris = ref [] in
  for j = 0 to nv - 1 do
    for i = 0 to nu - 1 do
      let i2 = (i + 1) mod nu in
      let a = j * nu + i and b = j * nu + i2
      and c = (j + 1) * nu + i and d = (j + 1) * nu + i2 in
      tris := (a, c, b) :: (b, c, d) :: !tris
    done
  done;
  Glb.write path verts !tris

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
camera=-2,-9,4.5:0,0,0:45
light=point:4,-4,8:1,1,1:3000:0
part=base:base.glb:matte:1,1,1
part=cube:cube.glb:neon:1,0,0
part=ball:ball.glb:neon:1,0,0
|}

let () =
  write_disc (Filename.concat dir "base.glb") 4. 0.;
  Glb.write_box (Filename.concat dir "cube.glb") (0., 0., 0.5)
    (1., 1., 1.) 0.;
  write_sphere (Filename.concat dir "ball.glb") (2., 0., 0.5)
    0.5;
  let oc =
    open_out
      (Filename.concat dir
         "shader_advanced_custom_render_phase.humanoc")
  in
  output_string oc humanoc;
  close_out oc;
  print_endline "shader_advanced_custom_render_phase: 3 glb"
