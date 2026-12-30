(* Bevy examples/transforms/translation.rs semantic copy
   (MIT/Apache upstream): white Cuboid::default() (1x1x1)
   spawning at origin, Movable speed 2.0 along local X,
   reversing when farther than max_distance 5.0 from spawn
   (so it patrols x in [-5,5]); Camera3d (0,10,20) ->
   origin, DirectionalLight default at (3,3,3) -> origin.
   Bevy y-up -> bob z-up (x,y,z)->(x,-z,y); camera/light
   live in the .humanoc.
   humanoc form: no per-part translation surface exists, so
   the cube is bound to a vertical rig=custom bone whose
   axis stands 25 m away at (0,-25): swinging it +-11.54
   deg (asin(5/25)) carries the cube along x in [-5,5]
   really via bob pose()/bind(), on a shallow arc (0.5 m
   sag toward the camera at the extremes).
   BLOCKED / approximation (registered, not faked): exact
   straight-line constant-speed patrol with bounce at +-5
   has no surface; motion is the arc above, cosine-eased
   there-and-back starting at x=-5, not constant 2 m/s
   from x=0. Directional illuminance -> bob sun power 3.
   Default part format is GLB via hb_geometry (tools/hb_geometry.ml glue); run with
   cwd = this directory; generated .glb is gitignored. *)
#use "../../tools/hb_geometry.ml";;

let () =
  Hb_geometry.box_scene "cube.glb" (0., 0., 0.) (1., 1., 1.) 0.;
  print_endline "transforms_translation: 1 glb part written"
