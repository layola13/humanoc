(* Bevy examples/transforms/transform.rs semantic copy
   (MIT/Apache upstream): centre Sphere r=3 (ico 32) YELLOW
   at origin, Center scale shrinks 1.0 -> 0.1 as the cube
   travels (scale_factor 0.05 per unit distance); white
   Cuboid::default() spawns at (0,0,-10) rotY(PI/2), moves
   forward at 2.0 while turning toward the centre
   (turn_speed 0.2 lerp), i.e. it orbits the sphere;
   Camera3d (0,10,20) -> origin, DirectionalLight default
   at (3,3,3) -> origin. Bevy y-up -> bob z-up
   (x,y,z)->(x,-z,y): cube spawn (0,10,0), camera/light in
   the .humanoc. humanoc form: sphere GLB bound to a static
   centre bone, cube bound to a child orbit bone (vertical
   axis through origin) swinging 0->180 deg, so the cube
   really orbits at radius 10 via bob pose()/bind().
   BLOCKED / approximation (registered, not faked): the
   forward+lerp-turn orbit is a continuous circle; clip
   swings ease there-and-back over a half circle and
   reverse. Centre sphere scale-down with travel distance
   has no scale surface; sphere stays at scale 1 (t=0
   size, r=3). Ico-sphere tessellation -> UV sphere here.
   Directional illuminance -> bob sun power 3.
   Default part format is GLB via tools/glb.ml; run with
   cwd = this directory; generated .glb are gitignored. *)
#use "../../tools/glb.ml";;

let pi = 4.0 *. atan 1.0

(* UV sphere, smooth normals, CCW from outside. *)
let write_sphere path (cx, cy, cz) r =
  let rings = 24 and segs = 36 in
  let vertex i j =
    let phi = pi *. float_of_int i /. float_of_int rings in
    let th = 2.0 *. pi *. float_of_int j /. float_of_int segs in
    let n =
      (sin phi *. cos th, sin phi *. sin th, cos phi)
    in
    let (nx, ny, nz) = n in
    ((cx +. r *. nx, cy +. r *. ny, cz +. r *. nz), n)
  in
  let vertices =
    List.concat_map
      (fun i -> List.init segs (fun j -> vertex i j))
      (List.init (rings + 1) (fun i -> i))
  in
  let idx i j = i * segs + (j mod segs) in
  let triangles =
    List.concat_map
      (fun i ->
         List.concat_map
           (fun j ->
              [ (idx i j, idx (i + 1) j, idx (i + 1) (j + 1));
                (idx i j, idx (i + 1) (j + 1), idx i (j + 1)) ])
           (List.init segs (fun j -> j)))
      (List.init rings (fun i -> i))
  in
  Glb.write path vertices triangles

let () =
  write_sphere "sphere.glb" (0., 0., 0.) 3.0;
  (* cube spawn bevy (0,0,-10) -> scene (0,10,0); rotY(PI/2)
     is axis-symmetric on a cube, baked as rotZ 90. *)
  Glb.write_box "cube.glb" (0., 10., 0.) (1., 1., 1.) 90.;
  print_endline "transforms_transform: 2 glb parts written"
