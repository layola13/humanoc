(* Bevy examples/transforms/scale.rs semantic copy
   (MIT/Apache upstream): white Cuboid::default() (1x1x1)
   at origin with rotation Quat::from_rotation_y(PI/4);
   Scaling cycles scale_direction X->Y->Z (zxy rotation on
   hitting the floor), scale_speed 2.0, element size
   bounded [1,5] with floor/ceil snaps at the bounds;
   Camera3d (0,10,20) -> origin, DirectionalLight default
   at (3,3,3) -> origin. Bevy y-up -> bob z-up
   (x,y,z)->(x,-z,y): rotY(45 deg) becomes rotZ(+45 deg)
   (write_box rot_deg), camera/light in the .humanoc.
   BLOCKED / approximation (registered, not faked): bob /
   project form has no per-part scale surface (pose()/bind()
   carry rotation only), so the cycling scale animation
   cannot run; a representative mid-cycle pose is baked:
   scale (3,1,1) in the cube's local frame (first X leg,
   halfway to max 5), i.e. box size (3,1,1) rotated 45 deg
   about scene Z. The 5 s video holds that frame.
   Directional illuminance -> bob sun power 3.
   Default part format is GLB via tools/glb.ml; run with
   cwd = this directory; generated .glb is gitignored. *)
#use "../../tools/glb.ml";;

let () =
  Glb.write_box "cube.glb" (0., 0., 0.) (3., 1., 1.) 45.;
  print_endline "transforms_scale: 1 glb part written"
