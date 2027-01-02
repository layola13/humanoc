(* Generator for examples/order_independent_transparency:
   Bevy examples/3d/order_independent_transparency.rs
   semantic copy (MIT/Apache-2.0 bevy). Upstream shows
   five switchable scenes (keys A/S, radio UI) with OIT
   (OrderIndependentTransparencySettings, key T) and
   DepthPrepass (key D) toggles, Msaa::Off, drag-orbit
   camera (0,0,10)->origin, PointLight (4,8,4) no
   shadows. Default scene 1 "Three balls": r=2 spheres,
   alpha 0.25, RED Blend at (-1,0.75,0), GREEN
   Premultiplied at (0,-0.75,0), BLUE Add at (1,0.75,0).
   Bevy Y-up (x,y,z) -> humanoc Z-up (x,-z,y).
   PIPELINE/ALPHA BLOCKED, not faked: bob project form
   is preset+colour only, no alpha surface, and no OIT
   fragment-list pipeline / depth prepass / MSAA switch.
   The three balls are glass preset tinted their base
   colours: bob path tracing resolves overlaps physically
   with no draw-order sorting artifact, so the image
   resembles the OIT-correct result by a different
   mechanism -- not OIT execution, and alpha=0.25 /
   Blend vs Premultiplied vs Add compositing equations
   are not reproduced (glass refraction instead).
   Blocked: scenes 2-5 (stacked quads, opaque occlusion
   test, auto-instancing textured cubes, custom/extended
   checkered+noisy torus shaders), T/D/A/S keys, radio
   UI, drag orbit. Only the default scene is baked.
   No backdrop: bob default world/ground stands in for
   the default clear colour (no background key); a dark
   enclosing sphere made the glass balls read black.
   Run: (cd examples/order_independent_transparency && ocaml gen.ml)
   Parts are GLB via hb_geometry primitives via tools/hb_geometry.ml (hb_cli geometry) (AGENTS.md default). *)
#use "../../tools/hb_geometry.ml";;

let header = {|
# Bevy examples/3d/order_independent_transparency.rs
# semantic copy (MIT/Apache-2.0 bevy), default scene 1
# "Three balls": r=2 spheres alpha 0.25 -- RED Blend at
# bevy (-1,0.75,0), GREEN Premultiplied (0,-0.75,0), BLUE
# Add (1,0.75,0); camera (0,0,10)->origin fov 45,
# PointLight (4,8,4) shadows off, Msaa::Off, OIT +
# DepthPrepass on. Bevy Y-up -> humanoc Z-up (x,-z,y).
# PIPELINE/ALPHA BLOCKED: no alpha surface in bob
# project form (preset+colour) and no OIT fragment-list
# pipeline / depth prepass / MSAA switch. Balls are
# glass tinted base colours; bob path tracing resolves
# overlaps physically with no sorting artifact, so the
# image resembles the OIT-correct result by a different
# mechanism -- not OIT execution; alpha=0.25 and Blend/
# Premultiplied/Add equations not reproduced (refraction
# instead of alpha compositing).
# Blocked: scenes 2-5 (stacked quads, opaque occlusion,
# instancing, custom/extended torus shaders), T/D/A/S
# keys, radio UI, drag orbit; default scene only.
# Bob default world stands in for default clear colour.
# Regenerate: (cd examples/order_independent_transparency && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/order_independent_transparency/order_independent_transparency.humanoc \
#     --out build/examples/order_independent_transparency --fast --size 854x480 \
#     --frames 150 --fps 30 --render order_independent_transparency.gif
schema=humanoc-project/1
character_id=17
topology=bevy-order-independent-transparency/1
params_hash=order_independent_transparency
rig=none
ground=false
camera=0,-10,0:0,0,0:45
light=point:4,-4,8:1,1,1:1002:0
background=0.169,0.173,0.184:1.7
|}


let () =
  let dir = Filename.dirname Sys.argv.(0) in
  let parts = ref [] in
  let emit name preset colour centre =
    Hb_geometry.sphere_scene (dir ^ "/" ^ name ^ ".glb") centre 2. 56 40;
    parts := Printf.sprintf "part=%s:%s.glb:%s:%s\nmat=%s;alpha=0.4\n" name name preset colour name
             :: !parts
  in
  emit "ball_red" "plastic" "1,0.15,0.15" (-1., 0., 0.75);
  emit "ball_green" "plastic" "0.15,1,0.15" (0., 0., -0.75);
  emit "ball_blue" "plastic" "0.15,0.15,1" (1., 0., 0.75);
  let oc = open_out (dir ^ "/order_independent_transparency.humanoc") in
  output_string oc (String.sub header 1 (String.length header - 1));
  List.iter (output_string oc) (List.rev !parts);
  close_out oc;
  Printf.printf "order_independent_transparency: %d parts + .humanoc written\n"
    (List.length !parts)
