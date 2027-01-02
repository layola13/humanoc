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
   Default part format is GLB via hb_geometry (tools/hb_geometry.ml glue); run with
   cwd = this directory; generated .glb are gitignored. *)
#use "../../tools/hb_geometry.ml";;

let () =
  Hb_geometry.sphere_scene "sphere.glb" (0., 0., 0.) 3.0 36 24;
  (* cube spawn bevy (0,0,-10) -> scene (0,10,0); rotY(PI/2)
     is axis-symmetric on a cube, baked as rotZ 90. *)
  Hb_geometry.box_scene "cube.glb" (0., 10., 0.) (1., 1., 1.) 90.;
  print_endline "transforms_transform: 2 glb parts written"
