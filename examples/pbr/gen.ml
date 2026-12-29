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
   plus colour grading; unlit -> neon preset. That ladder is
   baked into the committed pbr.humanoc; this generator only
   writes the GLB parts.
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
  print_endline "pbr: 56 glb parts written"
