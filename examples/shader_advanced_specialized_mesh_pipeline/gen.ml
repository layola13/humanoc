(* Bevy examples/shader_advanced/specialized_mesh_pipeline.rs
   -> GLB parts (MIT/Apache upstream). Semantics copied:
   custom SpecializedMeshPipeline + RenderCommand draws
   meshes with position+colour vertex layout; triangle
   verts bevy (-0.5,-0.5,0) red, (0.5,-0.5,0) green,
   (0,0.25,0) blue, spawned 3x at (-0.5,-0.25,0),
   (0,0.5,0), (0.5,-0.25,0) to show batching; plus
   Rectangle(0.5,0.5) at (0,-1/3,-1) with no colour
   attribute -> shader fallback white; fragment outputs
   raw vertex colour (unlit); Camera3d (0,0,3)->origin.
   Bevy Y-up -> bob Z-up (x,y,z)->(x,-z,y).
   BLOCKED / approximation (registered, not faked):
   - specialized pipeline / custom render command /
     batching: no bob surface; geometry baked to GLB.
   - vertex-colour interpolation quantised: each
     triangle subdivided n=8 (64 neon cells, centroid
     barycentric colour), not per-pixel.
   - 0.02 prism thickness for closed solids.
   Parts are GLB via tools/hb_geometry.ml (hb_geometry); cwd = this directory. *)
#use "../../tools/hb_geometry.ml";;

let dir = Filename.dirname Sys.argv.(0)

(* one subdivided RGB triangle at bob offset (ox,oy,oz);
   local bevy XY -> bob XZ *)
let write_triangle oc idx (ox, oy, oz) =
  let a = (-0.5, -0.5) and b = (0.5, -0.5) and c = (0., 0.25) in
  let n = 8 in
  let pt i j =
    let wa = float (n - i - j) /. float n
    and wb = float i /. float n
    and wc = float j /. float n in
    ( (ox +. wa *. fst a +. wb *. fst b +. wc *. fst c,
       oz +. wa *. snd a +. wb *. snd b +. wc *. snd c),
      (wa, wb, wc) )
  in
  let cell = ref 0 in
  let emit p q r =
    let (px, pz), (pwa, pwb, pwc) = p
    and (qx, qz), (qwa, qwb, qwc) = q
    and (rx, rz), (rwa, rwb, rwc) = r in
    let name = Printf.sprintf "tri%d_%02d" idx !cell in
    incr cell;
    (* thin triangle prism: hb_geometry extrusion of the
       (x,z) profile, depth in scene Y *)
    let area2 = (qx -. px) *. (rz -. pz) -. (rx -. px) *. (qz -. pz) in
    let (qx, qz, rx, rz) =
      if area2 < 0. then (rx, rz, qx, qz) else (qx, qz, rx, rz) in
    Hb_geometry.geometry "extrusion"
      (Filename.concat dir (name ^ ".glb"))
      (Some (Printf.sprintf
               "profile=triangle2d,a=%s:%s,b=%s:%s,c=%s:%s,half_depth=0.01"
               (Hb_geometry.num px) (Hb_geometry.num pz)
               (Hb_geometry.num qx) (Hb_geometry.num qz)
               (Hb_geometry.num rx) (Hb_geometry.num rz)))
      (0., 0., -.oy) [];
    Printf.fprintf oc "part=%s:%s.glb:neon:%.4f,%.4f,%.4f\n" name
      name
      ((pwa +. qwa +. rwa) /. 3.)
      ((pwb +. qwb +. rwb) /. 3.)
      ((pwc +. qwc +. rwc) /. 3.)
  in
  for i = 0 to n - 1 do
    for j = 0 to n - 1 - i do
      emit (pt i j) (pt (i + 1) j) (pt i (j + 1));
      if i + j < n - 1 then
        emit (pt (i + 1) j) (pt (i + 1) (j + 1)) (pt i (j + 1))
    done
  done

let header = {|# Bevy examples/shader_advanced/specialized_mesh_pipeline.rs
# semantic copy (MIT/Apache bevy): specialized mesh
# pipeline draws RGB triangle (-0.5,-0.5)red/(0.5,-0.5)
# green/(0,0.25)blue at bevy (-0.5,-0.25,0),(0,0.5,0),
# (0.5,-0.25,0); Rectangle 0.5 at (0,-1/3,-1) no colour
# attr -> white fallback; unlit; Camera3d (0,0,3).
# Bevy Y-up -> bob Z-up (x,y,z)->(x,-z,y).
# BLOCKED / approximation (registered, not faked):
# - specialized pipeline/render command/batching: no
#   bob surface. Vertex-colour gradient quantised to
#   64 neon cells per triangle. Weak sun for a light.
# Regenerate: (cd examples/shader_advanced_specialized_mesh_pipeline && ocaml gen.ml)
# Similarity redo (2026-12-30, docs/SIMILARITY.md):
# flat ClearColor background, subdivision n=8.
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/shader_advanced_specialized_mesh_pipeline/shader_advanced_specialized_mesh_pipeline.humanoc \
#     --out build/examples/shader_advanced_specialized_mesh_pipeline --fast --size 854x480 \
#     --frames 150 --fps 30 --render shader_advanced_specialized_mesh_pipeline.gif
schema=humanoc-project/1
character_id=712
topology=bevy-shader-advanced-specialized-mesh-pipeline/1
params_hash=shader_advanced_specialized_mesh_pipeline
rig=none
ground=false
camera=0,-3,0:0,0,0:45
light=sun:0,-1,-0.2:1,1,1:1
background=0.169,0.173,0.184:1.7
part=rect:rect.glb:neon:1,1,1
|}

let () =
  (* rectangle bevy (0,-1/3,-1) -> bob (0,1,-1/3) *)
  Hb_geometry.box_scene (Filename.concat dir "rect.glb")
    (0., 1., -1. /. 3.) (0.5, 0.02, 0.5) 0.;
  let oc =
    open_out
      (Filename.concat dir
         "shader_advanced_specialized_mesh_pipeline.humanoc")
  in
  output_string oc header;
  write_triangle oc 0 (-0.5, 0., -0.25);
  write_triangle oc 1 (0., 0., 0.5);
  write_triangle oc 2 (0.5, 0., -0.25);
  close_out oc;
  print_endline "shader_advanced_specialized_mesh_pipeline: 109"
