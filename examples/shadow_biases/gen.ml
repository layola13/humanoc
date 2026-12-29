(* Bevy examples/3d/shadow_biases.rs -> GLB parts
   (MIT/Apache upstream). Semantics copied (see
   shadow_biases.humanoc for lights/camera and the blocked
   shadow-bias concept gap): 151 white spheres r=0.25 in a
   row receding from the camera -- bevy z = 0,-2,...,-300,
   height 2 when z mod 4 = 0 else resting height 0.25, so
   high/low alternate -- over a white 600x600 ground plane.
   Upstream all spheres share one mesh handle and one white
   material; here each instance is its own GLB part
   (sphere_y000..sphere_y300 by humanoc y) because bob
   verify requires one piece per part -- a merged spheres
   part fails "part pieces != 1" (tried, registered).
   Bevy Y-up is mapped to humanoc Z-up, (x,y,z) -> (x,-z,y):
   the row runs along +y (0..300), heights become z. The
   ground slab top is at z=0, 0.1 thick, so every part is
   a closed solid (verify: volume > 0). Default part
   format is GLB, not OBJ (AGENTS.md), via tools/glb.ml;
   run with cwd = this directory (tools/humanoc.ml does
   that on every build/render); generated .glb parts are
   gitignored and regenerated each run. *)
#use "../../tools/glb.ml";;

let pi = acos (-1.)

(* UV sphere, scene Z-up centre + radius, smooth outward
   normals; [segs] around Z, [rings] pole to pole, seam
   wrapped. *)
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
  (* bevy z_i32 = -300..0 step 2, i.e. humanoc y = 300..0;
     iterate k = 0..150 from the camera end: y = 2k,
     height 2 for even k (bevy z mod 4 = 0), else 0.25 *)
  for k = 0 to 150 do
    let y = 2 * k in
    let z = if k mod 2 = 0 then 2. else 0.25 in
    write_sphere
      (Printf.sprintf "sphere_y%03d.glb" y)
      (0., float_of_int y, z) 0.25 16 12
  done;
  (* white ground plane, bevy size 600x600 at origin *)
  Glb.write_box "ground.glb" (0., 0., -0.05) (600., 600., 0.1) 0.;
  print_endline "shadow_biases: 152 glb parts written (151 spheres + ground)"
