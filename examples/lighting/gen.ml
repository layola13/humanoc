(* Bevy examples/3d/lighting.rs -> GLB parts (MIT/Apache upstream).
   Semantics copied (see lighting.humanoc for lights/camera and the
   blocked spot/ambient/emissive/texture approximations): white
   10x10 ground, two indigo 5x5 walls 0.15 thick, deep-pink unit
   cube, limegreen sphere r=0.5, bevy-logo plate, and r=0.1 marker
   spheres at the red/green/blue light positions. Bevy Y-up is
   mapped to humanoc Z-up, (x,y,z) -> (x,-z,y); the coordinates
   below are the resulting humanoc (Z-up) centres/sizes, baked
   into the GLB parts. Flat ground/walls/plate get a small
   thickness so every part is a closed solid (verify: volume > 0).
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
  (* ground slab: top face at z=0, 0.05 thick below it *)
  Glb.write_box "ground.glb" (0., 0., -0.025) (10., 10., 0.05) 0.;
  (* indigo walls, 5 wide x 5 high (z 0..5), 0.15 thick *)
  Glb.write_box "wall_left.glb" (2.5, 0., 2.5) (0.15, 5., 5.) 0.;
  Glb.write_box "wall_back.glb" (0., 2.5, 2.5) (5., 0.15, 5.) 0.;
  (* bevy-logo plate: 2.0 long x 0.5 high x 0.02 thick, centre
     (-2.2,-1,0.5), yawed pi/8 about Z (long axis
     (cos pi/8, sin pi/8, 0)); the alpha-mask logo texture itself
     is blocked, this is the plain plate (see lighting.humanoc) *)
  Glb.write_box "logo_plate.glb" (-2.2, -1., 0.5) (2., 0.02, 0.5) 22.5;
  Glb.write_box "cube.glb" (0., 0., 0.5) (1., 1., 1.) 0.;
  write_sphere "sphere.glb" (1.5, -1.5, 1.) 0.5 24 16;
  (* marker spheres at the light positions (the lights in
     lighting.humanoc sit 0.2 toward the camera, y=-0.2, so the
     marker geometry does not occlude the light centre) *)
  write_sphere "marker_red.glb" (1., 0., 2.) 0.1 16 12;
  write_sphere "marker_green.glb" (-1., 0., 2.) 0.1 16 12;
  write_sphere "marker_blue.glb" (0., 0., 4.) 0.1 16 12;
  print_endline "lighting: 9 glb parts written"
