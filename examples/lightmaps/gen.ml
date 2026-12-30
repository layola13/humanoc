(* Bevy examples/3d/lightmaps.rs -> GLB parts + baked lightmaps
   (MIT/Apache upstream). Semantics copied: CornellBox.glb scene
   (cornell_box red/green/grey walls, large_box, small_box,
   emissive Light quad) lit ONLY by baked lightmaps
   (CornellBox-{Box,Large,Small}.zstd.ktx2, lightmap_exposure
   250, optional bicubic / deferred via CLI args),
   GlobalAmbientLight::NONE, no light entities at all, Camera3d
   at bevy (-278,273,800) looking down -Z, default fov. Asset
   geometry read from the upstream GLB bounds and rebuilt
   parametrically, normalised by 548.8 to a unit box (wall
   colours grey 0.4 / red 0.5,0,0 / green 0,0.5,0, boxes grey
   0.5, light quad 130x105 emissive strength 100); classic
   Cornell rotations 15 / -18 degrees stand in for the asset's
   baked vertex rotation.

   Lightmap path (2026-12-30, probed, docs/tracks/
   line-lightmap.md): bob has no lightmap slot and no UV1
   channel selection (mat(texture=, uv=true) samples UV0), and
   bevy itself does not bake (the ktx2 maps are external). The
   baker below is ours: per part it integrates the ceiling
   area light (6x5 samples, cos_i*cos_l/d^2, soft shadows
   from the two boxes as OBB occluders) plus a one-bounce
   colour-bleeding term from the room planes plus a
   four-quadrant open-front spill plane (box fronts are lit
   by floor/front bounce upstream, near-black without it), multiplies
   by albedo, exposure-scales and gamma-encodes into
   <part>_lightmap.png (96x96, generated, gitignored like
   the GLB parts). The project then carries NO light line and
   background=ClearColor srgb(43,44,47) at strength 1
   (no ambient: diffuse is 0, world only paints margins): each part
   is mat(emissive=1,1,1;emission=1) + texture=<part>_lightmap
   .png;uv=true with diffuse colour 0,0,0, so bob displays the
   baked radiance texture as the sole illumination (probed:
   emissive multiplies texture, texture alone in a black world
   renders black, colour 0 kills diffuse double-counting).
   emission= is the lightmap_exposure analogue (bevy's 250 is
   its HDR ktx2 scale; our PNG is LDR pre-exposed by the
   baker). Residuals, registered not faked: UV0 stands in for
   bevy's UV1 (cuboid UV0 is 0..1 per face, so the primary
   visible face gets a full lightmap; box side/top faces share
   the front-face bake), no bicubic sampling flag, no deferred
   prepasses, and bob path tracing still bounces the emissive
   lightmap surfaces onto each other (extra soft GI on top of
   the bake, not in bevy). The old live-GI area-light form is
   replaced: the bake is now the illumination, like upstream.
   Bevy Y-up -> bob Z-up: (x,y,z) -> (x,-z,y); parts below are
   already in bob scene coordinates (box interior x[-0.5,0.5],
   y[-0.5,0.5] back wall at y=0.5, z[0,1]).
   Parts are GLB via hb_geometry; run with cwd = this
   directory: (cd examples/lightmaps && ocaml gen.ml) *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/texture_png.ml";;

let header = {|
# Bevy examples/3d/lightmaps.rs semantic copy (MIT/Apache-2.0
# bevy): CornellBox.glb (grey/red/green walls, large_box,
# small_box, emissive ceiling Light quad) lit only by baked
# lightmaps CornellBox-{Box,Large,Small}.zstd.ktx2 with
# lightmap_exposure=250; GlobalAmbientLight::NONE, no lights;
# camera bevy (-278,273,800) looking -Z, default fov 45.
# Geometry normalised by 548.8 to a unit box, colours from the
# asset materials (grey 0.4, red 0.5/0/0, green 0/0.5/0, boxes
# 0.5). Bevy Y-up -> bob Z-up: (x,y,z)->(x,-z,y), camera at
# (0,-1.96,0.5) looking +Y. Geometry + lightmaps baked by
# gen.ml (which also writes this file).
# Lightmap form (probed 2026-12-30, docs/tracks/
# line-lightmap.md): gen.ml bakes each part's lightmap PNG
# (ceiling area-light integration + box soft shadows + one-
# bounce colour bleeding incl. open-front spill quadrants
# for the box fronts, times albedo, exposure + gamma;
# baker recalibrated 2026-12-30: muted walls, light box
# fronts, roughness=1 kills specular hotspots).
# No light= line; background=0.169,0.173,0.184:1 is bevy
# ClearColor srgb(43,44,47) for the margins (diffuse 0, so
# no ambient enters): the baked texture is the sole
# illumination, shown via mat emissive=1,1,1 emission=1
# (lightmap_exposure analogue) + texture uv=true.
# Residuals, not faked: bob has no lightmap slot / UV1 /
# bicubic flag (UV0 0..1 per cuboid face stands in; box
# top/visible-side faces are thin overlay slabs with their
# own bakes), --deferred
# prepasses blocked, emissive surfaces still bounce in bob
# PT (extra soft GI over the bake). Emitter quad: neon +
# emissive override (no HDR strength 100); its baked effect
# is in the lightmaps, it is not a runtime light.
# Regenerate: (cd examples/lightmaps && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/lightmaps/lightmaps.humanoc \
#     --out build/examples/lightmaps --fast --size 854x480 \
#     --frames 150 --fps 30 --render lightmaps.gif
schema=humanoc-project/1
character_id=19
topology=bevy-lightmaps/1
params_hash=lightmaps
rig=none
ground=false
camera=0,-1.96,0.5:0,-0.96,0.5:45
background=0.169,0.173,0.184:1
part=floor:floor.glb:matte:0,0,0
part=ceiling:ceiling.glb:matte:0,0,0
part=back:back.glb:matte:0,0,0
part=left:left.glb:matte:0,0,0
part=right:right.glb:matte:0,0,0
part=large_box:large_box.glb:matte:0,0,0
part=small_box:small_box.glb:matte:0,0,0
part=emitter:emitter.glb:neon:1,0.99,0.96
part=large_top:large_top.glb:matte:0,0,0
part=large_left:large_left.glb:matte:0,0,0
part=small_top:small_top.glb:matte:0,0,0
part=small_right:small_right.glb:matte:0,0,0
texture=floor;file=floor_lightmap.png;uv=true
texture=ceiling;file=ceiling_lightmap.png;uv=true
texture=back;file=back_lightmap.png;uv=true
texture=left;file=left_lightmap.png;uv=true
texture=right;file=right_lightmap.png;uv=true
texture=large_box;file=large_box_lightmap.png;uv=true
texture=small_box;file=small_box_lightmap.png;uv=true
texture=large_top;file=large_top_lightmap.png;uv=true
texture=large_left;file=large_left_lightmap.png;uv=true
texture=small_top;file=small_top_lightmap.png;uv=true
texture=small_right;file=small_right_lightmap.png;uv=true
mat=floor;roughness=1;emissive=1,1,1;emission=1
mat=ceiling;roughness=1;emissive=1,1,1;emission=1
mat=back;roughness=1;emissive=1,1,1;emission=1
mat=left;roughness=1;emissive=1,1,1;emission=1
mat=right;roughness=1;emissive=1,1,1;emission=1
mat=large_box;roughness=1;emissive=1,1,1;emission=1
mat=small_box;roughness=1;emissive=1,1,1;emission=1
mat=emitter;emissive=1,0.99,0.96;emission=1.2
mat=large_top;roughness=1;emissive=1,1,1;emission=1
mat=large_left;roughness=1;emissive=1,1,1;emission=1
mat=small_top;roughness=1;emissive=1,1,1;emission=1
mat=small_right;roughness=1;emissive=1,1,1;emission=1
|}

(* ---- lightmap baker (offline, deterministic) ---- *)
type vec = float * float * float
let add (a : vec) (b : vec) : vec =
  let (x1, y1, z1) = a and (x2, y2, z2) = b in (x1 +. x2, y1 +. y2, z1 +. z2)
let sub (a : vec) (b : vec) : vec =
  let (x1, y1, z1) = a and (x2, y2, z2) = b in (x1 -. x2, y1 -. y2, z1 -. z2)
let scale s (a : vec) : vec =
  let (x, y, z) = a in (s *. x, s *. y, s *. z)
let dot (a : vec) (b : vec) =
  let (x1, y1, z1) = a and (x2, y2, z2) = b in
  x1 *. x2 +. y1 *. y2 +. z1 *. z2
let mul (a : vec) (b : vec) : vec =
  let (x1, y1, z1) = a and (x2, y2, z2) = b in (x1 *. x2, y1 *. y2, z1 *. z2)
let pi = 3.14159265358979

(* Box occluders (scene frame): centre, half extents, rotZ rad. *)
let large = ((-0.166, 0.130, 0.300), (0.15, 0.15, 0.30), 15. *. pi /. 180.)
let small = ((0.167, -0.202, 0.150), (0.15, 0.15, 0.15), -18. *. pi /. 180.)

(* Segment p->q against a rotZ OBB (slab test in box frame). *)
let occluded p q (centre, half, ang) =
  let c = cos (-.ang) and s = sin (-.ang) in
  let rot (x, y, z) = (c *. x -. s *. y, s *. x +. c *. y, z) in
  let o = rot (sub p centre) and d = rot (sub q p) in
  let (ox, oy, oz) = o and (dx, dy, dz) = d and (hx, hy, hz) = half in
  let slab o d h (t0, t1) =
    if abs_float d < 1e-9 then (if abs_float o > h then (1., 0.) else (t0, t1))
    else
      let ta = (-.h -. o) /. d and tb = (h -. o) /. d in
      (max t0 (min ta tb), min t1 (max ta tb)) in
  let (t0, t1) = slab ox dx hx (0.001, 0.999) in
  let (t0, t1) = slab oy dy hy (t0, t1) in
  let (t0, t1) = slab oz dz hz (t0, t1) in
  t0 <= t1

(* Ceiling light quad: centre (0,0,0.995), 0.237 x 0.191,
   radiance L (warm white), integrated on a 6x5 grid.
   Scalar form: gen.ml runs interpreted on every render, so
   the baker avoids per-sample tuple allocation. *)
let light_samples =
  let nx = 6 and ny = 5 in
  Array.init (nx * ny) (fun k ->
    let i = k mod nx and j = k / nx in
    (-0.1185 +. 0.237 *. (float i +. 0.5) /. float nx,
     -0.0955 +. 0.191 *. (float j +. 0.5) /. float ny))
let direct (px, py, pz) (nx_, ny_, nz_) skip =
  let da = 0.237 *. 0.191 /. 30. in
  let acc = ref 0. in
  for k = 0 to 29 do
    let (lx, ly) = light_samples.(k) in
    let dx = lx -. px and dy = ly -. py and dz = 0.995 -. pz in
    let d2 = dx *. dx +. dy *. dy +. dz *. dz in
    let d = sqrt d2 in
    let cos_i = (nx_ *. dx +. ny_ *. dy +. nz_ *. dz) /. d in
    let cos_l = dz /. d in
    if cos_i > 0. && cos_l > 0. then begin
      let q = (lx, ly, 0.995) and p = (px, py, pz) in
      let blocked =
        (skip <> 1 && occluded p q large)
        || (skip <> 2 && occluded p q small) in
      if not blocked then acc := !acc +. cos_i *. cos_l *. da /. d2
    end
  done;
  scale !acc (3.8, 3.72, 3.61)

(* One-bounce colour bleeding: five room planes with preset
   mean exitance (albedo x mean irradiance), form-factor
   approximated by cos_i*cos_j*area/(d^2+area). *)
let bounce_planes =
  [ ((-0.5, 0., 0.5), (1., 0., 0.), (0.55, 0.04, 0.04), 1.0);
    ((0.5, 0., 0.5), (-1., 0., 0.), (0.04, 0.55, 0.04), 1.0);
    ((0., 0.5, 0.5), (0., -1., 0.), (0.32, 0.32, 0.32), 1.0);
    ((0., 0., 0.), (0., 0., 1.), (0.30, 0.30, 0.30), 1.0);
    ((0., 0., 1.), (0., 0., -1.), (0.30, 0.30, 0.30), 1.0);
    ((-0.25, -0.5, 0.25), (0., 1., 0.), (1.15, 1.15, 1.15), 0.25);
    ((0.25, -0.5, 0.25), (0., 1., 0.), (1.15, 1.15, 1.15), 0.25);
    ((-0.25, -0.5, 0.75), (0., 1., 0.), (1.15, 1.15, 1.15), 0.25);
    ((0.25, -0.5, 0.75), (0., 1., 0.), (1.15, 1.15, 1.15), 0.25) ]

let bounce p n =
  List.fold_left (fun acc (centre, pn, exitance, area) ->
    let dvec = sub centre p in
    let d2 = dot dvec dvec in
    let d = sqrt (max d2 1e-6) in
    let dir = scale (1. /. d) dvec in
    let cos_i = max 0. (dot n dir) in
    let cos_j = max 0. (dot pn (scale (-1.) dir)) in
    let f = cos_i *. cos_j *. area /. (d2 +. area) /. pi in
    add acc (scale f exitance)) (0., 0., 0.) bounce_planes

(* Baked radiance -> LDR PNG texel: albedo/pi * E, exposure,
   gamma 1/2.2. Exposure is the baker-side half of bevy's
   lightmap_exposure (emission=1 is the display half). *)
let exposure = 7.0
let texel albedo p n skip =
  let e = add (direct p n skip) (bounce p n) in
  let e = add e (0.06, 0.06, 0.06) in
  let r = scale (exposure /. pi) (mul albedo e) in
  let enc v =
    let v = min 1. (max 0. v) in
    int_of_float (255. *. (v ** (1. /. 2.2)) +. 0.5) in
  let (r, g, b) = r in (enc r, enc g, enc b)

let bake file albedo face skip =
  Texture_png.write_png file 96 96 (fun x y ->
    let u = (float x +. 0.5) /. 96. and v = (float y +. 0.5) /. 96. in
    let (p, n) = face u v in
    texel albedo p n skip);
  Printf.printf "lightmaps: baked %s\n" file

let rotz ang (x, y, z) =
  let c = cos ang and s = sin ang in (c *. x -. s *. y, s *. x +. c *. y, z)

let () =
  let oc = open_out "lightmaps.humanoc" in
  output_string oc (String.sub header 1 (String.length header - 1));
  close_out oc;
  Hb_geometry.box_scene "floor.glb" (0., 0., -0.01) (1., 1., 0.02) 0.;
  Hb_geometry.box_scene "ceiling.glb" (0., 0., 1.01) (1., 1., 0.02) 0.;
  Hb_geometry.box_scene "back.glb" (0., 0.51, 0.5) (1., 0.02, 1.) 0.;
  Hb_geometry.box_scene "left.glb" (-0.51, 0., 0.5) (0.02, 1., 1.) 0.;
  Hb_geometry.box_scene "right.glb" (0.51, 0., 0.5) (0.02, 1., 1.) 0.;
  Hb_geometry.box_scene "large_box.glb" (-0.166, 0.130, 0.300)
    (0.3, 0.3, 0.6) 15.;
  Hb_geometry.box_scene "small_box.glb" (0.167, -0.202, 0.150)
    (0.3, 0.3, 0.3) (-18.);
  Hb_geometry.box_scene "emitter.glb" (0., 0., 0.997) (0.237, 0.191, 0.006) 0.;
  (* Box top/side face overlays: thin slabs 1mm proud of the
     face, each with its own bake (the box part's texture is
     the front-face bake on every face). *)
  let overlay file (centre, half, ang) local size rot_deg =
    Hb_geometry.box_scene file (add centre (rotz ang local)) size rot_deg in
  overlay "large_top.glb" large (0., 0., 0.301) (0.3, 0.3, 0.002) 15.;
  overlay "large_left.glb" large (-0.151, 0., 0.) (0.002, 0.3, 0.6) 15.;
  overlay "small_top.glb" small (0., 0., 0.151) (0.3, 0.3, 0.002) (-18.);
  overlay "small_right.glb" small (0.151, 0., 0.) (0.002, 0.3, 0.3) (-18.);
  (* Primary visible face (u,v) -> scene point/normal, from
     hb_geometry cuboid face UVs (0..1 per face) through the
     bevy->scene frame map; PNG row 0 = v 0 (probed). *)
  let grey = (0.4, 0.4, 0.4) and box_grey = (0.5, 0.5, 0.5) in
  bake "floor_lightmap.png" grey
    (fun u v -> ((u -. 0.5, v -. 0.5, 0.), (0., 0., 1.))) 0;
  bake "ceiling_lightmap.png" grey
    (fun u v -> ((u -. 0.5, 0.5 -. v, 1.), (0., 0., -1.))) 0;
  bake "back_lightmap.png" grey
    (fun u v -> ((u -. 0.5, 0.5, v), (0., -1., 0.))) 0;
  bake "left_lightmap.png" (0.42, 0.06, 0.06)
    (fun u v -> ((-0.5, u -. 0.5, v), (1., 0., 0.))) 0;
  bake "right_lightmap.png" (0.07, 0.26, 0.07)
    (fun u v -> ((0.5, 0.5 -. u, v), (-1., 0., 0.))) 0;
  let box_face (centre, half, ang) u v =
    let (hx, hy, hz) = half in
    let local = ((u -. 0.5) *. 2. *. hx, -.hy, (v -. 0.5) *. 2. *. hz) in
    (add centre (rotz ang local), rotz ang (0., -1., 0.)) in
  bake "large_box_lightmap.png" box_grey (box_face large) 1;
  bake "small_box_lightmap.png" box_grey (box_face small) 2;
  let top_face (centre, half, ang) u v =
    let (hx, hy, hz) = half in
    let local = ((u -. 0.5) *. 2. *. hx, (0.5 -. v) *. 2. *. hy, hz) in
    (add centre (rotz ang local), (0., 0., 1.)) in
  let side_face sign (centre, half, ang) u v =
    let (hx, hy, hz) = half in
    let local =
      (sign *. hx, (u -. 0.5) *. 2. *. hy, (v -. 0.5) *. 2. *. hz) in
    (add centre (rotz ang local), rotz ang (sign, 0., 0.)) in
  bake "large_top_lightmap.png" box_grey (top_face large) 1;
  bake "large_left_lightmap.png" box_grey (side_face (-1.) large) 1;
  bake "small_top_lightmap.png" box_grey (top_face small) 2;
  bake "small_right_lightmap.png" box_grey (side_face 1. small) 2;
  print_endline "lightmaps: 12 parts + 11 baked lightmaps"
