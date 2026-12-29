(* Bevy examples/3d/orthographic.rs -> GLB parts (MIT/Apache
   upstream). Semantics copied: Plane3d 5x5 srgb(0.3,0.5,0.3) on
   y=0, four Cuboid::default() (1x1x1) srgb(0.8,0.7,0.6) at
   (+-1.5, 0.5, +-1.5); PointLight (3,8,5) and the orthographic
   camera live in orthographic.humanoc. Bevy y-up -> bob z-up:
   (x,y,z)->(x,-z,y), so centres/sizes below are scene Z-up
   (cube at Bevy (x,0.5,z) -> scene (x,-z,0.5)). The flat plane
   gets 0.02 thickness so bob sees a closed solid.
   Default part format is GLB, not OBJ (AGENTS.md), via
   tools/glb.ml; run with cwd = this directory
   (tools/humanoc.ml does that on every build/render);
   generated .glb parts are gitignored and regenerated each run. *)
#use "../../tools/glb.ml";;

let () =
  Glb.write_box "plane.glb" (0., 0., -0.01) (5., 5., 0.02) 0.;
  List.iter
    (fun (name, x, z) ->
      Glb.write_box name (x, -.z, 0.5) (1., 1., 1.) 0.)
    [ ("cube_px_pz.glb", 1.5, 1.5); ("cube_px_nz.glb", 1.5, -1.5);
      ("cube_nx_pz.glb", -1.5, 1.5); ("cube_nx_nz.glb", -1.5, -1.5) ];
  print_endline "orthographic: 5 glb parts written"
