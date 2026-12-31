(* Generator for examples/pbr: Bevy examples/3d/pbr.rs semantic
   copy. 11x5 grid of r=0.45 spheres, base #ffd891, metallic =
   row/4 (bottom row 0 .. top row 1), perceptual_roughness =
   col/10 (left 0 .. right 1), plus one unlit sphere bottom-left.
   Bevy Y-up (x,y,z) -> humanoc Z-up (x,-z,y): grid lies in XZ
   plane at y=0, camera on -Y; sphere centres below are scene
   Z-up (col-5, 0, row-2+0.5), unlit at (-5,0,-2.5).
   Numeric metallic/roughness are wired in the project form
   (mat=<part>;metallic=..;roughness=.. -> bob mat()), but
   pbr.humanoc still expresses the axes by the older preset
   ladder (glossy dielectric ceramic/plastic -> rubber/clay;
   metal chrome/gold/brass/aluminum -> brushed_steel/steel)
   plus colour grading; unlit -> matte preset
   (neon blew to white; matte keeps the #ffd891 read,
   exact unlit semantics still blocked). That ladder is
   the [cells] table below, verbatim from the committed scene;
   this generator writes both the GLB parts and pbr.humanoc
   (animated_material precedent), with colour spelling
   normalised by [fmt_num] (trailing zeros trimmed) to match
   hb_example_host Extract, so main.rt equivalence is a zero
   diff instead of a spelling-only diff (1,0.847,0.569 and
   0.97,... rather than 1.000 / 0.970 fixed 3-decimal).
   Default part format is GLB, not OBJ (AGENTS.md), via
   tools/glb.ml; run with cwd = this directory
   (tools/humanoc.ml does that on every build/render);
   generated .glb parts are gitignored and regenerated each run. *)
#use "../../tools/glb.ml";;

let pi = acos (-1.)

(* UV sphere, scene Z-up centre + radius, smooth outward normals;
   [segs] around Z, [rings] pole to pole, seam wrapped. *)
let write_sphere path (cx, cy, cz) r segs rings =
  let verts = ref [] in
  for j = 0 to rings do
    let phi = pi *. float_of_int j /. float_of_int rings in
    for i = 0 to segs - 1 do
      let th = 2. *. pi *. float_of_int i /. float_of_int segs in
      let nx = sin phi *. cos th and ny = sin phi *. sin th
      and nz = cos phi in
      verts :=
        ((cx +. r *. nx, cy +. r *. ny, cz +. r *. nz), (nx, ny, nz))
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
  Glb.write path (List.rev !verts) !faces

(* %.3f with trailing zeros/dot trimmed, matching hb_example_host
   Extract fmt_num spelling (1, 0.97, 0.5) for main.rt equivalence.
   Colour values are the committed 3-decimal grading, so %.3f is
   exact; only the spelling is normalised, never the value. *)
let fmt_num v =
  let s = Printf.sprintf "%.3f" v in
  let n = ref (String.length s) in
  while !n > 0 && s.[!n - 1] = '0' do decr n done;
  if !n > 0 && s.[!n - 1] = '.' then decr n;
  let s = String.sub s 0 !n in
  if s = "-0" || s = "" then "0" else s

(* Preset-ladder cells, row-major (row = metallic 0..1 bottom to
   top, col = roughness 0..1 left to right), values verbatim
   from the committed pbr.humanoc / main.rt CELLS. *)
let cells =
  [|
    ("ceramic", (1.000, 0.847, 0.569));
    ("ceramic", (0.982, 0.837, 0.575));
    ("ceramic", (0.964, 0.828, 0.581));
    ("plastic", (0.946, 0.818, 0.587));
    ("plastic", (0.928, 0.809, 0.592));
    ("plastic", (0.911, 0.799, 0.597));
    ("rubber", (0.893, 0.790, 0.601));
    ("rubber", (0.876, 0.780, 0.605));
    ("rubber", (0.859, 0.770, 0.609));
    ("clay", (0.842, 0.761, 0.613));
    ("clay", (0.825, 0.751, 0.616));
    ("ceramic", (1.000, 0.847, 0.569));
    ("ceramic", (0.976, 0.832, 0.570));
    ("ceramic", (0.952, 0.816, 0.570));
    ("plastic", (0.928, 0.801, 0.570));
    ("plastic", (0.905, 0.786, 0.569));
    ("leather", (0.882, 0.771, 0.568));
    ("leather", (0.860, 0.756, 0.567));
    ("leather", (0.838, 0.741, 0.566));
    ("clay", (0.816, 0.727, 0.564));
    ("clay", (0.795, 0.713, 0.562));
    ("clay", (0.774, 0.698, 0.560));
    ("aluminum", (1.000, 0.847, 0.569));
    ("aluminum", (0.970, 0.826, 0.564));
    ("brass", (0.940, 0.804, 0.558));
    ("brass", (0.910, 0.783, 0.553));
    ("brass", (0.881, 0.762, 0.546));
    ("brushed_steel", (0.853, 0.742, 0.540));
    ("brushed_steel", (0.824, 0.721, 0.533));
    ("brushed_steel", (0.797, 0.701, 0.526));
    ("steel", (0.770, 0.680, 0.518));
    ("steel", (0.743, 0.660, 0.510));
    ("steel", (0.717, 0.641, 0.502));
    ("chrome", (1.000, 0.847, 0.569));
    ("chrome", (0.963, 0.820, 0.558));
    ("gold", (0.927, 0.792, 0.547));
    ("gold", (0.891, 0.765, 0.535));
    ("gold", (0.856, 0.738, 0.523));
    ("brushed_steel", (0.821, 0.711, 0.511));
    ("brushed_steel", (0.786, 0.684, 0.498));
    ("brushed_steel", (0.752, 0.657, 0.485));
    ("steel", (0.719, 0.631, 0.471));
    ("steel", (0.685, 0.604, 0.457));
    ("steel", (0.652, 0.578, 0.442));
    ("chrome", (1.000, 0.847, 0.569));
    ("chrome", (0.957, 0.813, 0.553));
    ("gold", (0.914, 0.780, 0.536));
    ("gold", (0.872, 0.746, 0.518));
    ("brass", (0.829, 0.713, 0.500));
    ("brass", (0.787, 0.679, 0.481));
    ("brass", (0.746, 0.645, 0.462));
    ("brushed_steel", (0.704, 0.611, 0.443));
    ("brushed_steel", (0.663, 0.578, 0.423));
    ("brushed_steel", (0.622, 0.544, 0.402));
    ("steel", (0.581, 0.510, 0.381));
  |]

let header = {|
# Bevy examples/3d/pbr.rs semantic copy (MIT/Apache-2.0 bevy):
# 11x5 grid of r=0.45 spheres base #ffd891; metallic rises
# bottom->top (0,0.25,0.5,0.75,1), perceptual_roughness rises
# left->right (0..1 step 0.1); unlit sphere bottom-left;
# directional light from bevy (50,50,50) + environment map.
# Bevy Y-up mapped to humanoc Z-up: (x,y,z)->(x,-z,y).
# Approximations / blocked (no env-map texture, no UI):
# - metallic/roughness axes: WIRED in the project form --
#   mat=<part>;metallic=0..1;roughness=0..1 (plus clearcoat/
#   alpha/emissive/emission) lowers to bob mat() via
#   MaterialSpec/pipe_writer, and background=r,g,b[:strength]
#   lowers to bob world(color=) (clear colour + ambient, not a
#   pure clear). This scene still uses the older preset ladder
#   (ceramic/plastic/rubber/clay dielectric, chrome/gold/brass/
#   aluminum/brushed_steel/steel metal) + colour grading;
#   rebaking it onto numeric mat= axes is a scene change, not
#   done here. Verified on a copy: numeric axes + black
#   background render measurably different (corner 182,189,201
#   -> 1,0,0; mean vs background-only 149,135,106 ->
#   153,141,113 at 427x240 spp8).
# - unlit:true -> matte preset in base colour (neon blew
#   to white); not exact unlit, semantics still blocked.
# - ground=false + flat ClearColor background (0.169,0.173,
#   0.184 @1.9) replaces the gradient world/ground shadow;
#   exposure=0.9 registered compensation so the metallic
#   rows read env-gold, not dark copper (2026-12-31 line3:
#   interim 600/350 + exposure 0.35 + bg 2.5 was too dark).
# - pisa EnvironmentMapLight (intensity 900) -> two large area
#   panels front/top as environment approximation; ktx2 blocked.
# - orthographic camera -> perspective fov 26 at distance 15.5
#   framing the same 11x~6 grid; axis labels (UI) excluded.
# Parts are GLB from gen.ml; preset ladder + colour grading
# below are written by gen.ml (fmt trims trailing zeros, the
# hb_example_host Extract spelling, so main.rt equivalence is
# a zero diff).
# Regenerate: (cd examples/pbr && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/pbr/pbr.humanoc \
#     --out build/examples/pbr --fast --size 854x480 \
#     --frames 150 --fps 30 --render pbr.gif
schema=humanoc-project/1
character_id=5
topology=bevy-pbr/1
params_hash=pbr
rig=none
ground=false
camera=0,-15.5,-0.25:0,0,-0.25:26
light=sun:-0.577,0.577,-0.577:1,1,1:1.503
light=area:0,-9,3:0,0,0:1,0.97,0.92:900:12,7
light=area:0,2,9:0,0,0:0.92,0.95,1:500:12,6
background=0.169,0.173,0.184:1.9
exposure=0.9
|}

let write_humanoc () =
  let oc = open_out "pbr.humanoc" in
  output_string oc (String.sub header 1 (String.length header - 1));
  for row = 0 to 4 do
    for col = 0 to 10 do
      let (preset, (r, g, b)) = cells.((row * 11) + col) in
      Printf.fprintf oc "part=s_c%02d_r%d:sphere_c%02d_r%d.glb:%s:%s,%s,%s\n"
        col row col row preset (fmt_num r) (fmt_num g) (fmt_num b)
    done
  done;
  Printf.fprintf oc "part=s_unlit:sphere_unlit.glb:matte:%s,%s,%s\n"
    (fmt_num 1.) (fmt_num 0.847) (fmt_num 0.569);
  close_out oc

let () =
  for row = 0 to 4 do
    let cz = float_of_int (row - 2) +. 0.5 in
    for col = 0 to 10 do
      let cx = float_of_int (col - 5) in
      write_sphere
        (Printf.sprintf "sphere_c%02d_r%d.glb" col row)
        (cx, 0., cz) 0.45 20 14
    done
  done;
  write_sphere "sphere_unlit.glb" (-5., 0., -2.5) 0.45 20 14;
  write_humanoc ();
  print_endline "pbr: 56 glb parts + humanoc written"
