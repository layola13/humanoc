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
   Asset audit B (2026-12-31): icon.png is the TRUE upstream
   texture (pinned fetch size+md5 via tools/bevy_asset.ml,
   never committed; bevy branding, CREDITS.md no independent
   line, MIT/Apache登记) sampled on both patch slabs
   (texture=...;file=icon.png;uv=true in the project).
   BLOCKED / approximation (registered, not faked): bob and
   the .humanoc project form have no clustered-decal
   surface: no decal clustering/projection in the PBR
   shader, no custom WESL material extension or tag field.
   Each decal is baked as a tinted patch slab where its
   axis ray (start->origin) enters the rotated cube
   (ray/OBB intersection computed below), patch width =
   decal footprint size/2, colour = the shader's
   mix(silver, red|blue, 0.5) multiplying the true icon
   texels (upstream shader discards icon RGB and fills the
   alpha silhouette with the mix colour; bob texture=
   multiplies, registered residual). The patch is flat on
   the entry face: upstream wraps the projection over
   every surface inside the decal box.
   Cube rotate_y(0.02/frame) animation, mouse drag
   move/scale/roll, feathers radio/number-input UI and
   help text: static t=0 snapshot, UI excluded per
   AGENTS.md, input blocked.
   Default part format is GLB, not OBJ (AGENTS.md), via
   hb_geometry (tools/hb_geometry.ml glue); run with cwd = this directory
   (tools/humanoc.ml does that on every build/render);
   generated .glb parts are gitignored, regenerated each run. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/bevy_asset.ml";;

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

(* Oriented box in Bevy coords via hb_geometry cuboid under
   --basis; square-section bar via hb_geometry bar_scene on
   scene-mapped endpoints. Placement math stays here. *)
let write_obox path centre axes half =
  Hb_geometry.obox_bevy path centre axes half

let write_bar path a b h =
  Hb_geometry.bar_scene path (map a) (map b) h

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

(* One decal: true-icon patch + 12 gizmo edge bars. *)
let emit_decal tag start size =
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
       write_bar (Printf.sprintf "%s_gizmo_%d.glb" tag i)
         corners.(a) corners.(b) 0.007)
    edges

let () =
  Bevy_asset.fetch "assets/branding"
    [ ("icon.png", 15860, "45810e521ac1eee4c0c09b1d40cb7ecd") ];
  write_obox "cube.glb" (0., 0., 0.) cube_axes (1.5, 1.5, 1.5);
  (* A: tag 1 red tint; B: tag 2 blue tint *)
  emit_decal "decal_a" (1., 3., 5.) 1.1;
  emit_decal "decal_b" (-2., -1., 4.) 2.0;
  print_endline "clustered_decals: cube + 2 true-icon patches + 24 gizmo bars"
