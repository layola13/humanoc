(* Bevy examples/3d/clustered_decals.rs -> GLB parts
   (MIT/Apache upstream). Semantics copied (Bevy coords,
   y-up; mapped to bob z-up (x,y,z)->(x,-z,y) at emission):
   - silver (css SILVER) Cuboid 3x3x3 rotated rotate_y(PI/3),
     custom ExtendedMaterial whose fragment shader
     (assets/shaders/custom_clustered_decal.wesl) tints
     clustered decals by tag: tag 1 mixes base colour with
     red 0.5, tag 2 with blue 0.5;
   - decal A: ClusteredDecal icon.png texture, tag 1, from
     start (1,3,5) looking at origin, size 1.1;
     decal B: tag 2, from (-2,-1,4), size 2.0. Upstream
     calculate_initial_decal_transform: centre = midpoint
     start->origin, scale = (size/2, size/2, |start|), so
     the decal box footprint is size/2 wide;
   - gizmo cuboid outlines of both decal boxes: ORANGE_RED
     for A, LIME for B, half extents = scale/2;
   - Camera3d (0,2.5,9)->origin, DirectionalLight at
     (4,8,4) looking at origin (in clustered_decals.humanoc,
     written below).
   BLOCKED / approximation (registered, not faked): bob and
   the .humanoc project form have no clustered-decal
   surface: no decal clustering/projection in the PBR
   shader, no base_color_texture sampling, no custom WESL
   material extension or tag field. Each decal is baked as
   a tinted patch slab where its axis ray (start->origin)
   enters the rotated cube (ray/OBB intersection computed
   below), patch width = decal footprint size/2, colour =
   the shader's mix(silver, red|blue, 0.5); a paler raised
   diamond stands in for the icon.png artwork (bird glyph
   not reproduced, alpha silhouette not clipped). The
   patch is flat on the entry face: upstream wraps the
   projection over every surface inside the decal box.
   Cube rotate_y(0.02/frame) animation, mouse drag
   move/scale/roll, feathers radio/number-input UI and
   help text: static t=0 snapshot, UI excluded per
   AGENTS.md, input blocked.
   Default part format is GLB, not OBJ (AGENTS.md), via
   tools/glb.ml; run with cwd = this directory
   (tools/humanoc.ml does that on every build/render);
   generated .glb parts are gitignored, regenerated each run. *)
#use "../../tools/glb.ml";;

type vec3 = float * float * float

let add (a, b, c) (d, e, f) : vec3 = (a +. d, b +. e, c +. f)
let sub (a, b, c) (d, e, f) : vec3 = (a -. d, b -. e, c -. f)
let scale s (a, b, c) : vec3 = (s *. a, s *. b, s *. c)
let cross (a, b, c) (d, e, f) : vec3 =
  (b *. f -. c *. e, c *. d -. a *. f, a *. e -. b *. d)
let dot (a, b, c) (d, e, f) = a *. d +. b *. e +. c *. f
let length v = sqrt (dot v v)

let normalize v =
  let l = length v in
  if l < 1e-12 then failwith "clustered_decals gen: zero vector"
  else scale (1. /. l) v

(* Bevy y-up -> scene z-up *)
let map (x, y, z) : vec3 = (x, -.z, y)

(* Oriented box in Bevy coords: centre, right-handed axes
   (u,v,w), half extents. 24 vertices, flat outward normals. *)
let write_obox path centre (u, v, w) (ha, hb, hc) =
  let corner (x, y, z) =
    add centre (add (scale (x *. ha) u)
                  (add (scale (y *. hb) v) (scale (z *. hc) w))) in
  let faces =
    [ (scale (-1.) w,
       [ (-.1., -.1., -.1.); (-.1., 1., -.1.); (1., 1., -.1.);
         (1., -.1., -.1.) ]);
      (w,
       [ (-.1., -.1., 1.); (1., -.1., 1.); (1., 1., 1.);
         (-.1., 1., 1.) ]);
      (scale (-1.) v,
       [ (-.1., -.1., -.1.); (1., -.1., -.1.); (1., -.1., 1.);
         (-.1., -.1., 1.) ]);
      (v,
       [ (-.1., 1., -.1.); (-.1., 1., 1.); (1., 1., 1.);
         (1., 1., -.1.) ]);
      (scale (-1.) u,
       [ (-.1., -.1., -.1.); (-.1., -.1., 1.); (-.1., 1., 1.);
         (-.1., 1., -.1.) ]);
      (u,
       [ (1., -.1., -.1.); (1., 1., -.1.); (1., 1., 1.);
         (1., -.1., 1.) ]) ] in
  let vertices =
    List.concat_map
      (fun (n, quad) ->
         List.map (fun p -> (map (corner p), map n)) quad)
      faces in
  let triangles =
    List.concat_map
      (fun f -> let b = 4 * f in
                [ (b, b + 1, b + 2); (b, b + 2, b + 3) ])
      [ 0; 1; 2; 3; 4; 5 ] in
  Glb.write path vertices triangles

(* Square-section bar centred on segment a->b (Bevy coords),
   half-thickness [h]; gizmo line stand-in (lines precedent). *)
let write_bar path a b h =
  let u = normalize (sub b a) in
  let seed = if abs_float (dot u (0., 1., 0.)) < 0.9
             then (0., 1., 0.) else (1., 0., 0.) in
  let v = normalize (cross u seed) in
  let w = cross u v in
  let corner p sv sw =
    add p (add (scale (sv *. h) v) (scale (sw *. h) w)) in
  let faces =
    [ (scale (-1.) u,
       [ corner a (-1.) (-1.); corner a 1. (-1.);
         corner a 1. 1.; corner a (-1.) 1. ]);
      (u,
       [ corner b (-1.) (-1.); corner b (-1.) 1.;
         corner b 1. 1.; corner b 1. (-1.) ]);
      (scale (-1.) v,
       [ corner a (-1.) (-1.); corner a (-1.) 1.;
         corner b (-1.) 1.; corner b (-1.) (-1.) ]);
      (v,
       [ corner a 1. (-1.); corner b 1. (-1.);
         corner b 1. 1.; corner a 1. 1. ]);
      (scale (-1.) w,
       [ corner a (-1.) (-1.); corner b (-1.) (-1.);
         corner b 1. (-1.); corner a 1. (-1.) ]);
      (w,
       [ corner a (-1.) 1.; corner a 1. 1.;
         corner b 1. 1.; corner b (-1.) 1. ]) ] in
  let vertices =
    List.concat_map
      (fun (n, quad) -> List.map (fun p -> (map p, map n)) quad)
      faces in
  let triangles =
    List.concat_map
      (fun f -> let b0 = 4 * f in
                [ (b0, b0 + 2, b0 + 1); (b0, b0 + 3, b0 + 2) ])
      [ 0; 1; 2; 3; 4; 5 ] in
  Glb.write path vertices triangles

(* Cube axes after rotate_y(PI/3) *)
let cube_axes =
  let th = Float.pi /. 3. in
  ((cos th, 0., -.sin th), (0., 1., 0.), (sin th, 0., cos th))

(* Ray origin+dir*t against the rotated cube (half 1.5):
   slab test in cube-local coords. Returns (entry point,
   entry face outward normal). *)
let cube_entry origin dir =
  let (u, v, w) = cube_axes in
  let axes = [| u; v; w |] in
  let tmin = ref (-1e30) and hit_axis = ref 0 and hit_sign = ref 1. in
  for i = 0 to 2 do
    let o = dot origin axes.(i) and d = dot dir axes.(i) in
    if abs_float d < 1e-12 then begin
      if abs_float o > 1.5 then
        failwith "clustered_decals gen: decal ray misses cube"
    end else begin
      let t1 = (-1.5 -. o) /. d and t2 = (1.5 -. o) /. d in
      let t_near = min t1 t2 in
      if t_near > !tmin then begin
        tmin := t_near;
        hit_axis := i;
        hit_sign := if d > 0. then -1. else 1.
      end
    end
  done;
  if !tmin < 0. then failwith "clustered_decals gen: entry behind start";
  (add origin (scale !tmin dir), scale !hit_sign axes.(!hit_axis))

let header = {|
# Bevy examples/3d/clustered_decals.rs semantic copy
# (MIT/Apache-2.0 bevy): silver Cuboid 3x3x3 rotate_y(PI/3)
# with a custom material shader tinting clustered decals
# by tag (1 = mix base with red 0.5, 2 = mix with blue
# 0.5); decal A icon.png tag 1 from (1,3,5) size 1.1,
# decal B tag 2 from (-2,-1,4) size 2.0, both looking at
# origin (centre midpoint, scale (size/2,size/2,|start|));
# ORANGE_RED / LIME gizmo cuboid outlines of the decal
# boxes; Camera3d (0,2.5,9)->origin fov 45, DirectionalLight
# (4,8,4)->origin. Bevy Y-up -> bob Z-up: (x,y,z)->(x,-z,y);
# geometry baked into GLB parts by gen.ml (which also
# writes this file).
# BLOCKED / approximation (registered, not faked): no
# clustered-decal surface in bob/project form -- no decal
# clustering/projection, no texture sampling, no custom
# WESL extension/tag. Decals are baked as tinted patch
# slabs on the cube entry face of each decal axis ray
# (width size/2, colour mix(silver,red|blue,0.5) per the
# shader), paler diamond = icon artwork stand-in (bird
# glyph/alpha not reproduced); patch does not wrap other
# faces inside the decal box. Cube rotation animation,
# drag move/scale/roll and feathers UI: static t=0, UI
# excluded, input blocked. Gizmo lines are 0.02 neon bars.
# Regenerate: (cd examples/clustered_decals && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/clustered_decals/clustered_decals.humanoc \
#     --out build/examples/clustered_decals --fast --size 854x480 \
#     --frames 150 --fps 30 --render clustered_decals.gif
schema=humanoc-project/1
character_id=17
topology=bevy-clustered-decals/1
params_hash=clustered_decals
rig=none
ground=false
camera=0,-9,2.5:0,0,0:45
light=sun:-0.408,0.408,-0.816:1,1,1:2.5
part=cube:cube.glb:matte:0.752,0.752,0.752
|}

(* One decal: patch + emblem + 12 gizmo edge bars.
   [colour]/[emblem_colour] are the baked tag tints. *)
let emit_decal oc tag start size colour emblem_colour gizmo_colour =
  let dir = normalize (scale (-1.) start) in
  let len = length start in
  let centre = scale 0.5 start in
  (* decal basis: w back toward start, u/v footprint axes *)
  let w = scale (-1.) dir in
  let u = normalize (cross (0., 1., 0.) w) in
  let v = cross w u in
  (* patch on cube entry face *)
  let entry, normal = cube_entry start dir in
  let a1 = normalize (sub u (scale (dot u normal) normal)) in
  let a2 = cross normal a1 in
  let half = size /. 4. in (* footprint size/2, half of that *)
  write_obox (tag ^ "_patch.glb")
    (add entry (scale 0.012 normal)) (a1, a2, normal)
    (half, half, 0.01);
  Printf.fprintf oc "part=%s_patch:%s_patch.glb:matte:%s\n"
    tag tag colour;
  (* emblem diamond, rotated 45 deg in the patch plane *)
  let d1 = normalize (add a1 a2) and d2 = normalize (sub a2 a1) in
  write_obox (tag ^ "_emblem.glb")
    (add entry (scale 0.03 normal)) (d1, d2, normal)
    (half *. 0.55, half *. 0.55, 0.008);
  Printf.fprintf oc "part=%s_emblem:%s_emblem.glb:matte:%s\n"
    tag tag emblem_colour;
  Printf.printf "%s: entry (%.3f,%.3f,%.3f) normal (%.3f,%.3f,%.3f)\n"
    tag (let (x, _, _) = entry in x) (let (_, y, _) = entry in y)
    (let (_, _, z) = entry in z) (let (x, _, _) = normal in x)
    (let (_, y, _) = normal in y) (let (_, _, z) = normal in z);
  (* gizmo cuboid outline: half extents = scale/2 *)
  let (ha, hb, hc) = (size /. 4., size /. 4., len /. 2.) in
  let corner sx sy sz =
    add centre (add (scale (sx *. ha) u)
                  (add (scale (sy *. hb) v) (scale (sz *. hc) w))) in
  let corners =
    Array.init 8 (fun i ->
      corner (if i land 1 = 0 then -1. else 1.)
        (if i land 2 = 0 then -1. else 1.)
        (if i land 4 = 0 then -1. else 1.)) in
  let edges =
    [ (0, 1); (2, 3); (4, 5); (6, 7); (0, 2); (1, 3);
      (4, 6); (5, 7); (0, 4); (1, 5); (2, 6); (3, 7) ] in
  List.iteri
    (fun i (a, b) ->
       let name = Printf.sprintf "%s_gizmo_%d" tag i in
       write_bar (name ^ ".glb") corners.(a) corners.(b) 0.01;
       Printf.fprintf oc "part=%s:%s.glb:neon:%s\n" name name
         gizmo_colour)
    edges

let () =
  let oc = open_out "clustered_decals.humanoc" in
  output_string oc (String.sub header 1 (String.length header - 1));
  write_obox "cube.glb" (0., 0., 0.) cube_axes (1.5, 1.5, 1.5);
  (* A: tag 1 red tint mix(silver,red,.5); ORANGE_RED gizmo *)
  emit_decal oc "decal_a" (1., 3., 5.) 1.1
    "0.876,0.376,0.376" "0.95,0.7,0.7" "1,0.271,0";
  (* B: tag 2 blue tint mix(silver,blue,.5); LIME gizmo *)
  emit_decal oc "decal_b" (-2., -1., 4.) 2.0
    "0.376,0.376,0.876" "0.7,0.7,0.95" "0,1,0";
  close_out oc;
  print_endline "clustered_decals: cube + 2 patches/emblems + 24 gizmo bars"
