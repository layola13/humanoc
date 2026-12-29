(* Bevy examples/3d/fog.rs -> GLB parts (MIT/Apache upstream).
   Semantics copied: stone srgba 28221B pillars Cuboid(1,3,1) at
   (+-1.5, 1.5, +-1.5), orb Sphere::default() (r=0.5) scaled 1.75
   (r=0.875) at (0,4,0), 50 pyramid steps Cuboid(2*half, 0.5,
   2*half), half=i/2+3, centre y=-i/2+0.25 for i=0..49. Each
   pillar/step is its own GLB part (bob verify requires one piece
   per part); the sky cuboid (scale 1e6, unlit, cull none), point
   light, orbiting fog camera live in / are registered blocked in
   fog.humanoc. Bevy y-up -> bob z-up: (x,y,z)->(x,-z,y), so
   centres/sizes below are scene Z-up (pillar at Bevy (x,1.5,z)
   -> scene (x,-z,1.5) size (1,1,3); step centre height
   -i/2+0.25, size (2*half,2*half,0.5); orb at scene (0,0,4)).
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
  List.iter
    (fun (name, x, z) ->
      Glb.write_box name (x, -.z, 1.5) (1., 1., 3.) 0.)
    [ ("pillar_nx_nz.glb", -1.5, -1.5); ("pillar_px_nz.glb", 1.5, -1.5);
      ("pillar_px_pz.glb", 1.5, 1.5); ("pillar_nx_pz.glb", -1.5, 1.5) ];
  write_sphere "orb.glb" (0., 0., 4.) 0.875 48 32;
  for i = 0 to 49 do
    let half = float_of_int i /. 2. +. 3. in
    Glb.write_box
      (Printf.sprintf "step%02d.glb" i)
      (0., 0., -.float_of_int i /. 2. +. 0.25)
      (2. *. half, 2. *. half, 0.5) 0.
  done;
  print_endline "fog: 55 glb parts written"
