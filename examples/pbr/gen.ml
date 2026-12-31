(* Generator for examples/pbr: Bevy examples/3d/pbr.rs semantic
   copy. 11x5 grid of r=0.45 spheres, base #ffd891, metallic =
   row/4 (bottom row 0 .. top row 1), perceptual_roughness =
   col/10 (left 0 .. right 1), plus one unlit sphere bottom-left.
   Bevy Y-up (x,y,z) -> humanoc Z-up (x,-z,y): grid lies in XZ
   plane at y=0, camera on -Y; sphere centres below are scene
   Z-up (col-5, 0, row-2+0.5), unlit at (-5,0,-2.5).
   Line3 2026-12-31: true numeric metallic/roughness mat=
   axes (mat=<part>;metallic=row/4;roughness=col/10 -> bob
   mat()) replace the older preset ladder + colour grading;
   base #ffd891 all cells; unlit = emissive base x1.2.
   This generator writes both the GLB parts and pbr.humanoc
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


let header = {|
# Bevy examples/3d/pbr.rs semantic copy (MIT/Apache-2.0 bevy):
# 11x5 grid of r=0.45 spheres base #ffd891; metallic rises
# bottom->top (0,0.25,0.5,0.75,1), perceptual_roughness rises
# left->right (0..1 step 0.1); unlit sphere bottom-left;
# directional light from bevy (50,50,50) + environment map.
# Bevy Y-up mapped to humanoc Z-up: (x,y,z)->(x,-z,y).
# Approximations / blocked (no env-map texture, no UI):
# - metallic/roughness axes: true numeric mat= lines
#   (metallic=row/4, roughness=col/10) lowering to bob mat()
#   (line3 2026-12-31, preset ladder retired); background
#   lowers to bob world(color=) (clear colour + ambient).
# - unlit:true -> emissive base colour, emission 1.2.
# - ground=false + flat ClearColor background (0.169,0.173,
#   0.184 @1.9) replaces the gradient world/ground shadow;
#   exposure=0.45 + area 450/250 (line3 probe: cream wash
#   on dielectric rows and dark-copper metal rows reduced).
# - pisa EnvironmentMapLight (intensity 900) -> two large area
#   panels front/top as environment approximation; ktx2 blocked.
# - orthographic camera -> perspective fov 26 at distance 15.5
#   framing the same 11x~6 grid; axis labels (UI) excluded.
# Parts are GLB from gen.ml; numeric mat= axes below are
# written by gen.ml (fmt trims trailing zeros, the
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
light=area:0,-9,3:0,0,0:1,0.97,0.92:450:12,7
light=area:0,2,9:0,0,0:0.92,0.95,1:250:12,6
background=0.169,0.173,0.184:1.9
exposure=0.45
|}

let write_humanoc () =
  let oc = open_out "pbr.humanoc" in
  output_string oc (String.sub header 1 (String.length header - 1));
  for row = 0 to 4 do
    for col = 0 to 10 do
      Printf.fprintf oc "part=s_c%02d_r%d:sphere_c%02d_r%d.glb:matte:1,0.847,0.569\n"
        col row col row;
      Printf.fprintf oc "mat=s_c%02d_r%d;metallic=%s;roughness=%s\n"
        col row (fmt_num (float_of_int row /. 4.))
        (fmt_num (float_of_int col /. 10.))
    done
  done;
  Printf.fprintf oc "part=s_unlit:sphere_unlit.glb:matte:1,0.847,0.569\n";
  Printf.fprintf oc "mat=s_unlit;emissive=1,0.847,0.569;emission=1.2\n";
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
