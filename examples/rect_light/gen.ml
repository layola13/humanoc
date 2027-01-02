(* Generator for examples/rect_light: Bevy
   examples/3d/rect_light.rs semantic copy. White reflective
   floor (metallic 1, roughness 0.6), white r=1 sphere resting
   on it, two rectangular area lights (red 2x1 above-front,
   blue 1.5x4 behind), camera bevy (-8,5,8) looking at (0,1,0);
   lights/camera/materials live in rect_light.humanoc.
   Bevy Y-up (x,y,z) -> humanoc Z-up (x,-z,y); coordinates below
   are scene Z-up (floor box x/y +-10, z -0.1..0; sphere centre
   (0,0,1)).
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
  Glb.write_box "floor.glb" (0., 0., -0.05) (20., 20., 0.1) 0.;
  write_sphere "sphere.glb" (0., 0., 1.) 1. 32 22;
  print_endline "rect_light: 2 glb parts written"
