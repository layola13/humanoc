(* Bevy examples/shader_advanced/custom_phase_item.rs ->
   GLB parts (MIT/Apache upstream). Semantics copied: a
   single entity with custom rendering enqueued into the
   BinnedRenderPhase via a custom RenderCommand; the
   geometry is one triangle, vertices bevy
   (-0.866,-0.5,0.5) red, (0.866,-0.5,0.5) green,
   (0,1,0.5) blue, vertex colours interpolated by the
   fragment shader (unlit); Camera3d (0,0,1)->origin.
   Bevy Y-up -> bob Z-up (x,y,z)->(x,-z,y): triangle in
   bob plane y=-0.5, camera (0,-1,0) (upstream framing
   crops the triangle; preserved).
   BLOCKED / approximation (registered, not faked):
   - BinnedRenderPhase / RenderCommand / RawBufferVec
     GPU buffers / pipeline specialization: no bob
     surface; the triangle is baked to GLB.
   - per-vertex colour interpolation: bob parts carry a
     single material colour, so the triangle is
     subdivided (n=12, 144 cells) and each cell coloured
     by its centroid barycentric weights (neon = unlit).
     Gradient is quantised, not per-pixel.
   - 0.02 prism thickness so bob sees closed solids.
   Parts are GLB via tools/hb_geometry.ml (hb_geometry); cwd = this directory. *)
#use "../../tools/hb_geometry.ml";;

let dir = Filename.dirname Sys.argv.(0)

(* subdivided RGB triangle as thin prisms, bob coords *)
let write_triangle oc =
  let a = (-0.866, -0.5) and b = (0.866, -0.5) and c = (0., 1.) in
  let n = 12 in
  let pt i j =
    (* barycentric grid point, i+j<=n; weights (wa,wb,wc) *)
    let wa = float (n - i - j) /. float n
    and wb = float i /. float n
    and wc = float j /. float n in
    ( (wa *. fst a +. wb *. fst b +. wc *. fst c,
       wa *. snd a +. wb *. snd b +. wc *. snd c),
      (wa, wb, wc) )
  in
  let cell = ref 0 in
  let emit p q r =
    let (px, pz), (pwa, pwb, pwc) = p
    and (qx, qz), (qwa, qwb, qwc) = q
    and (rx, rz), (rwa, rwb, rwc) = r in
    let name = Printf.sprintf "tri_%02d" !cell in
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
      (0., 0., 0.5) [];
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
  done;
  !cell

let header = {|# Bevy examples/shader_advanced/custom_phase_item.rs
# semantic copy (MIT/Apache bevy): custom RenderCommand
# enqueued in BinnedRenderPhase draws one triangle,
# bevy (-0.866,-0.5,0.5) red / (0.866,-0.5,0.5) green /
# (0,1,0.5) blue, vertex-colour interpolation, unlit;
# Camera3d (0,0,1)->origin (framing crops the triangle,
# as upstream). Bevy Y-up -> bob Z-up (x,y,z)->(x,-z,y).
# BLOCKED / approximation (registered, not faked):
# - render phase / draw command / GPU vertex+index
#   buffers / pipeline: no bob surface; geometry baked.
# - vertex-colour gradient quantised to 144 subdivided
#   neon cells (centroid barycentric colour), not
#   per-pixel interpolation. Weak sun added only so the
#   project has a light; neon parts are unlit.
# Regenerate: (cd examples/shader_advanced_custom_phase_item && ocaml gen.ml)
# Similarity redo (2026-12-30, docs/SIMILARITY.md):
# n=12 subdivision (finer vertex-colour gradient),
# flat ClearColor background.
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/shader_advanced_custom_phase_item/shader_advanced_custom_phase_item.humanoc \
#     --out build/examples/shader_advanced_custom_phase_item --fast --size 854x480 \
#     --frames 150 --fps 30 --render shader_advanced_custom_phase_item.gif
schema=humanoc-project/1
character_id=702
topology=bevy-shader-advanced-custom-phase-item/1
params_hash=shader_advanced_custom_phase_item
rig=none
ground=false
camera=0,-1,0:0,0,0:45
light=sun:0,-1,-0.2:1,1,1:1
background=0.169,0.173,0.184:1.7
|}

let () =
  let oc =
    open_out
      (Filename.concat dir
         "shader_advanced_custom_phase_item.humanoc")
  in
  output_string oc header;
  let n = write_triangle oc in
  close_out oc;
  Printf.printf "shader_advanced_custom_phase_item: %d cells\n" n
