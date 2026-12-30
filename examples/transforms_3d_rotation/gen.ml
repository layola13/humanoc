(* Bevy examples/transforms/3d_rotation.rs semantic copy
   (MIT/Apache upstream): white Cuboid::default() (1x1x1) at
   origin, Rotatable speed 0.3 rotations/s about its Y axis;
   Camera3d (0,10,20) -> origin, DirectionalLight default at
   (3,3,3) -> origin. Bevy y-up -> bob z-up (x,y,z)->(x,-z,y):
   the Y spin axis becomes scene Z, camera/light live in the
   .humanoc. The cube is bound to a vertical custom-rig bone
   and really rotates via bob pose()/bind() every frame.
   BLOCKED / approximation (registered, not faked): bob clip
   swings ease there-and-back (0->180 deg at half period,
   then reverse), so continuous 0.3 rot/s (1.5 turns over
   the 5 s video, seamless) has no surface; the cube turns
   180 deg and back instead. Directional illuminance has no
   bob unit; sun power is bob's default 3.
   Default part format is GLB via hb_geometry (tools/hb_geometry.ml glue); run with
   cwd = this directory; generated .glb is gitignored. *)
#use "../../tools/hb_geometry.ml";;

let () =
  Hb_geometry.box_scene "cube.glb" (0., 0., 0.) (1., 1., 1.) 0.;
  print_endline "transforms_3d_rotation: 1 glb part written"
