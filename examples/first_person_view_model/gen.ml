(* Bevy examples/camera/first_person_view_model.rs -> GLB parts
   (MIT/Apache upstream). Semantics copied: Plane3d 10x10 white
   floor, Cuboid 2x0.5x1 white at Bevy (0,0.25,-3) and
   (0.75,1.75,0), view-model arm Cuboid 0.1x0.1x0.5
   tailwind TEAL_200 at player-local (0.2,-0.1,-0.25) with the
   player at Bevy (0,1,0) facing -Z, i.e. world Bevy
   (0.2,0.9,-0.25). PointLight ROSE_300 Bevy (-2,4,-0.75) and
   the two cameras live in first_person_view_model.humanoc.
   Bevy y-up -> bob z-up: (x,y,z)->(x,-z,y); centres/sizes below
   are scene Z-up (size (sx,sy,sz) Bevy -> (sx,sz,sy) scene).
   The floor gets 0.02 thickness so bob sees a closed solid;
   the arm is shifted 0.02 away from the eye so its near end
   does not sit exactly in the camera plane.
   Default part format is GLB, not OBJ (AGENTS.md), via
   hb_geometry (tools/hb_geometry.ml -> hb_cli geometry
   cuboid); run with cwd = this directory
   (tools/humanoc.ml does that on every build/render);
   generated .glb parts are gitignored and regenerated each run. *)
#use "../../tools/hb_geometry.ml";;

let () =
  Hb_geometry.box_scene "floor.glb" (0., 0., -0.01) (10., 10., 0.02) 0.;
  Hb_geometry.box_scene "cube_front.glb" (0., 3., 0.25) (2., 1., 0.5) 0.;
  Hb_geometry.box_scene "cube_side.glb" (0.75, 0., 1.75) (2., 1., 0.5) 0.;
  Hb_geometry.box_scene "arm.glb" (0.34, 0.42, 0.68) (0.09, 0.55, 0.09) 0.;
  print_endline "first_person_view_model: 4 glb parts written"
