(* Bevy examples/3d/lighting.rs -> GLB parts (MIT/Apache upstream).
   Semantics copied (see lighting.humanoc for lights/camera and the
   blocked spot/ambient/emissive/texture approximations): white
   10x10 ground, two indigo 5x5 walls 0.15 thick, deep-pink unit
   cube, limegreen sphere r=0.5, bevy-logo plate, and r=0.1 marker
   spheres at the red/green/blue light positions. Bevy Y-up is
   mapped to humanoc Z-up, (x,y,z) -> (x,-z,y); the coordinates
   below are the resulting humanoc (Z-up) centres/sizes.
   Flat ground/walls/plate get a small thickness so every part is
   a closed solid (verify: volume > 0).
   Default part format is GLB, not OBJ (AGENTS.md), via
   hb_geometry (tools/hb_geometry.ml -> hb_cli geometry,
   cuboid/sphere-uv primitives; no mesh data generated in OCaml);
   run with cwd = this directory (tools/humanoc.ml does that on
   every build/render); generated .glb parts are gitignored and
   regenerated each run. *)
#use "../../tools/hb_geometry.ml";;

let () =
  Hb_geometry.box_scene "ground.glb" (0., 0., -0.025) (10., 10., 0.05) 0.;
  Hb_geometry.box_scene "wall_left.glb" (2.5, 0., 2.5) (0.15, 5., 5.) 0.;
  Hb_geometry.box_scene "wall_back.glb" (0., 2.5, 2.5) (5., 0.15, 5.) 0.;
  (* bevy-logo plate yawed pi/8 about Z; alpha-mask logo texture
     blocked, plain plate (see lighting.humanoc) *)
  Hb_geometry.box_scene "logo_plate.glb" (-2.2, -1., 0.5) (2., 0.02, 0.5) 22.5;
  Hb_geometry.box_scene "cube.glb" (0., 0., 0.5) (1., 1., 1.) 0.;
  Hb_geometry.sphere_scene "sphere.glb" (1.5, -1.5, 1.) 0.5 24 16;
  (* marker spheres at light positions (lights offset 0.2 toward
     camera in lighting.humanoc so markers do not occlude) *)
  Hb_geometry.sphere_scene "marker_red.glb" (1., 0., 2.) 0.1 16 12;
  Hb_geometry.sphere_scene "marker_green.glb" (-1., 0., 2.) 0.1 16 12;
  Hb_geometry.sphere_scene "marker_blue.glb" (0., 0., 4.) 0.1 16 12;
  print_endline "lighting: 9 glb parts written"
