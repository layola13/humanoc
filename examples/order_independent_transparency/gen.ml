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
   Parts are GLB via tools/glb.ml (AGENTS.md default). *)
#use "../../tools/glb.ml";;

let pi = acos (-1.)
type vec = float * float * float
let sub (a, b, c) (d, e, f) : vec = (a -. d, b -. e, c -. f)
let cross (a, b, c) (d, e, f) : vec =
  ((b *. f) -. (c *. e), (c *. d) -. (a *. f), (a *. e) -. (b *. d))

type mesh = { mutable verts : vec list; mutable faces : (int * int * int) list }
let new_mesh () = { verts = []; faces = [] }
let add_solid m (verts, faces) =
  let base = List.length m.verts in
  m.verts <- m.verts @ verts;
  m.faces <-
    m.faces @ List.map (fun (a, b, c) -> (a + base, b + base, c + base)) faces

let sphere (cx, cy, cz) r segs rings =
  let verts = ref [] in
  for j = 0 to rings do
    let phi = pi *. float_of_int j /. float_of_int rings in
    for i = 0 to segs - 1 do
      let th = 2. *. pi *. float_of_int i /. float_of_int segs in
      verts :=
        ( cx +. (r *. sin phi *. cos th),
          cy +. (r *. sin phi *. sin th),
          cz +. (r *. cos phi) )
        :: !verts
    done
  done;
  let idx i j = (j * segs) + (i mod segs) in
  let faces = ref [] in
  for j = 0 to rings - 1 do
    for i = 0 to segs - 1 do
      let a = idx i j and b = idx i (j + 1) in
      let c = idx (i + 1) (j + 1) and d = idx (i + 1) j in
      faces := (a, b, c) :: (a, c, d) :: !faces
    done
  done;
  (List.rev !verts, List.rev !faces)

let write_mesh path m =
  let verts = Array.of_list m.verts in
  let nv = Array.length verts in
  let normals = Array.make nv (0., 0., 0.) in
  List.iter
    (fun (a, b, c) ->
      let n = cross (sub verts.(b) verts.(a)) (sub verts.(c) verts.(a)) in
      List.iter
        (fun i ->
          let x, y, z = normals.(i) in
          let nx, ny, nz = n in
          normals.(i) <- (x +. nx, y +. ny, z +. nz))
        [ a; b; c ])
    m.faces;
  let vertices =
    Array.to_list
      (Array.mapi
         (fun i p ->
           let x, y, z = normals.(i) in
           let l = sqrt ((x *. x) +. (y *. y) +. (z *. z)) in
           let l = if l < 1e-12 then 1. else l in
           (p, (x /. l, y /. l, z /. l)))
         verts)
  in
  Glb.write path vertices m.faces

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
camera=0,-10,0:0,0,0:45
light=point:4,-4,8:1,1,1:1500:0
light=area:0,-9,5:0,0,0:1,0.98,0.95:400:12,6
|}

let () =
  let dir = Filename.dirname Sys.argv.(0) in
  let parts = ref [] in
  let emit name preset colour solid =
    let m = new_mesh () in
    add_solid m solid;
    write_mesh (dir ^ "/" ^ name ^ ".glb") m;
    parts := Printf.sprintf "part=%s:%s.glb:%s:%s\n" name name preset colour
             :: !parts
  in
  emit "ball_red" "glass" "1,0.55,0.55" (sphere (-1., 0., 0.75) 2. 56 40);
  emit "ball_green" "glass" "0.55,1,0.55" (sphere (0., 0., -0.75) 2. 56 40);
  emit "ball_blue" "glass" "0.55,0.55,1" (sphere (1., 0., 0.75) 2. 56 40);
  let oc = open_out (dir ^ "/order_independent_transparency.humanoc") in
  output_string oc (String.sub header 1 (String.length header - 1));
  List.iter (output_string oc) (List.rev !parts);
  close_out oc;
  Printf.printf "order_independent_transparency: %d parts + .humanoc written\n"
    (List.length !parts)
