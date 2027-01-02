(* Bevy examples/3d/parenting.rs -> GLB parts (MIT/Apache
   upstream). Semantics copied (Bevy coords): one shared
   Cuboid::new(2,2,2) mesh + one shared StandardMaterial
   srgb(0.8,0.7,0.6); parent cube Transform (0,0,1) with
   Rotator, child cube local Transform (0,0,3) under it, so
   at t=0 the child sits at world (0,0,4) -- the parent
   transform propagated to the descendant, which is the
   point of the example. PointLight default (4,5,-4) and
   Camera3d (5,10,10) looking at origin live in
   parenting.humanoc.
   BLOCKED / approximation (registered, not faked):
   rotator_system rotates the parent about its local X axis
   at 3.0 rad/s (child orbits with it, radius 3 in the YZ
   plane); bob / the .humanoc project form has no
   per-part animation or parent-child transform-propagation
   surface (rig=none parts are static load()|mat()), so the
   t=0 pose is baked and the 5 s video holds that frame --
   the rotation is not faked. Parent/child identity is kept
   as separate named parts with the exact t=0 world centres.
   Bevy y-up -> bob z-up: (x,y,z) -> (x,-z,y), so centres
   below are scene Z-up (parent (0,-1,0), child (0,-4,0));
   cube size is axis-symmetric.
   Default part format is GLB, not OBJ (AGENTS.md), via
   hb_geometry cuboid via tools/hb_geometry.ml (hb_cli geometry); run with cwd = this directory
   (tools/humanoc.ml does that on every build/render);
   generated .glb parts are gitignored, regenerated each run. *)
#use "../../tools/hb_geometry.ml";;

let () =
  (* parent: Bevy (0,0,1) -> scene (0,-1,0) *)
  Hb_geometry.box_scene "parent_cube.glb" (0., -1., 0.) (2., 2., 2.) 0.;
  (* child: local (0,0,3) under parent (0,0,1) = world
     Bevy (0,0,4) -> scene (0,-4,0), t=0 pose *)
  Hb_geometry.box_scene "child_cube.glb" (0., -4., 0.) (2., 2., 2.) 0.;
  print_endline "parenting: 2 glb parts written"
