(* Generator for examples/pbr: Bevy examples/3d/pbr.rs semantic copy.
   11x5 grid of r=0.45 spheres, base #ffd891, metallic = row/4
   (bottom row 0 .. top row 1), perceptual_roughness = col/10
   (left 0 .. right 1), plus one unlit sphere bottom-left.
   Bevy Y-up (x,y,z) -> humanoc Z-up (x,-z,y): grid lies in XZ
   plane at y=0, camera on -Y. Run from repo root:
     ocaml examples/pbr/gen.ml
   Project form carries only material preset+colour, so the
   metallic/roughness axes are expressed by a preset ladder
   (glossy dielectric ceramic/plastic -> rubber/clay;
   metal chrome/gold/brass/aluminum -> brushed_steel/steel)
   plus colour grading: roughness desaturates toward grey,
   rough metal darkens. Unlit -> neon preset (emissive-ish). *)

let pi = acos (-1.)

let write_sphere path cx cz r segs rings =
  let oc = open_out path in
  Printf.fprintf oc
    "# sphere r=%.3f centre (%.3f,0,%.3f) Z-up, UV %dx%d, smooth normals\n"
    r cx cz segs rings;
  for j = 0 to rings do
    let phi = pi *. float_of_int j /. float_of_int rings in
    for i = 0 to segs do
      let th = 2. *. pi *. float_of_int i /. float_of_int segs in
      let nx = sin phi *. cos th and ny = sin phi *. sin th
      and nz = cos phi in
      Printf.fprintf oc "v %.6f %.6f %.6f\n" (cx +. r *. nx)
        (r *. ny) (cz +. r *. nz);
      Printf.fprintf oc "vn %.6f %.6f %.6f\n" nx ny nz
    done
  done;
  let idx i j = (j * (segs + 1)) + i + 1 in
  for j = 0 to rings - 1 do
    for i = 0 to segs - 1 do
      let a = idx i j and b = idx i (j + 1)
      and c = idx (i + 1) (j + 1) and d = idx (i + 1) j in
      Printf.fprintf oc "f %d//%d %d//%d %d//%d %d//%d\n" a a b b c c d d
    done
  done;
  close_out oc

let preset m r =
  if m < 0.125 then
    if r < 0.25 then "ceramic"
    else if r < 0.55 then "plastic"
    else if r < 0.85 then "rubber"
    else "clay"
  else if m < 0.375 then
    if r < 0.25 then "ceramic"
    else if r < 0.5 then "plastic"
    else if r < 0.8 then "leather"
    else "clay"
  else if m < 0.625 then
    if r < 0.2 then "aluminum"
    else if r < 0.45 then "brass"
    else if r < 0.75 then "brushed_steel"
    else "steel"
  else if m < 0.875 then
    if r < 0.2 then "chrome"
    else if r < 0.45 then "gold"
    else if r < 0.75 then "brushed_steel"
    else "steel"
  else if r < 0.15 then "chrome"
  else if r < 0.4 then "gold"
  else if r < 0.7 then "brass"
  else if r < 0.95 then "brushed_steel"
  else "steel"

(* base #ffd891, graded by roughness/metallic *)
let colour m r =
  let (br, bg, bb) = (1.0, 0.847, 0.569) in
  let lum = (0.299 *. br) +. (0.587 *. bg) +. (0.114 *. bb) in
  let desat = 0.45 *. r *. (1. -. (0.5 *. m)) in
  let scale = (1. -. (0.4 *. r *. m)) *. (1. -. (0.12 *. r *. (1. -. m))) in
  let mix c = (c +. ((lum -. c) *. desat)) *. scale in
  (mix br, mix bg, mix bb)

let () =
  let dir = "examples/pbr" in
  let oc = open_out (dir ^ "/pbr.humanoc") in
  output_string oc
    "# Bevy examples/3d/pbr.rs semantic copy (MIT/Apache-2.0 bevy):\n\
     # 11x5 grid of r=0.45 spheres base #ffd891; metallic rises\n\
     # bottom->top (0,0.25,0.5,0.75,1), perceptual_roughness rises\n\
     # left->right (0..1 step 0.1); unlit sphere bottom-left;\n\
     # directional light from bevy (50,50,50) + environment map.\n\
     # Bevy Y-up mapped to humanoc Z-up: (x,y,z)->(x,-z,y).\n\
     # Approximations / blocked (project form = preset+colour only,\n\
     # no numeric metallic/roughness, no env-map texture, no UI):\n\
     # - metallic/roughness axes -> preset ladder (ceramic/plastic/\n\
     #   rubber/clay dielectric, chrome/gold/brass/aluminum/\n\
     #   brushed_steel/steel metal) + colour grading; see gen.ml.\n\
     # - unlit:true -> neon preset (emissive-ish), not exact unlit.\n\
     # - pisa EnvironmentMapLight (intensity 900) -> two large area\n\
     #   panels front/top as environment approximation; ktx2 blocked.\n\
     # - orthographic camera -> perspective fov 26 at distance 14\n\
     #   framing the same 11x~6 grid; axis labels (UI) excluded.\n\
     # Regenerate: ocaml examples/pbr/gen.ml\n\
     # Run (480p, 5 s video):\n\
     #   ocaml tools/humanoc.ml render --project examples/pbr/pbr.humanoc \\\n\
     #     --out build/examples/pbr --fast --size 854x480 \\\n\
     #     --frames 150 --fps 30 --render pbr.gif\n\
     schema=humanoc-project/1\n\
     character_id=5\n\
     topology=bevy-pbr/1\n\
     params_hash=pbr\n\
     rig=none\n\
     camera=0,-14,0:0,0,0:26\n\
     light=sun:-0.577,0.577,-0.577:1,1,1:2.5\n\
     light=area:0,-9,3:0,0,0:1,0.97,0.92:900:12,7\n\
     light=area:0,2,9:0,0,0:0.92,0.95,1:500:12,6\n";
  for row = 0 to 4 do
    let m = float_of_int row /. 4. in
    let cz = float_of_int (row - 2) +. 0.5 in
    for col = 0 to 10 do
      let r = float_of_int col /. 10. in
      let cx = float_of_int (col - 5) in
      let file = Printf.sprintf "sphere_c%02d_r%d.obj" col row in
      write_sphere (dir ^ "/" ^ file) cx cz 0.45 20 14;
      let (cr, cg, cb) = colour m r in
      Printf.fprintf oc "part=s_c%02d_r%d:%s:%s:%.3f,%.3f,%.3f\n" col
        row file (preset m r) cr cg cb
    done
  done;
  write_sphere (dir ^ "/sphere_unlit.obj") (-5.) (-2.5) 0.45 20 14;
  output_string oc
    "part=s_unlit:sphere_unlit.obj:neon:1,0.847,0.569\n";
  close_out oc;
  Printf.printf "pbr: 56 spheres + pbr.humanoc written\n"
