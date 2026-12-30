(* Bevy examples/camera/custom_projection.rs -> GLB parts
   (MIT/Apache upstream). Semantics copied: Circle::new(4.0)
   white rotated -PI/2 about X (flat on ground), Cuboid 1x1x1
   srgb_u8(124,144,255) at Bevy (0,0.5,0); PointLight Bevy
   (4,8,4) shadows on and the oblique-projection camera live in
   custom_projection.humanoc. Bevy y-up -> bob z-up:
   (x,y,z)->(x,-z,y); geometry below is scene Z-up directly.
   The flat circle gets 0.02 thickness so bob sees a closed
   solid. Default part format is GLB, not OBJ (AGENTS.md), via
   tools/hb_geometry.ml; run with cwd = this directory
   (tools/humanoc.ml does that on every build/render);
   generated .glb parts are gitignored and regenerated each run. *)
#use "../../tools/hb_geometry.ml";;

(* Scene composition lives in main.rt (Rattle ECS); geometry
   through hb_geometry: flat disc = cylinder radius 4,
   thickness 0.02, top at z=0 (64 segments, as before). *)
let () =
  Hb_geometry.disc_scene "circle.glb" (0., 0., -0.01) 4. 0.02 64;
  Hb_geometry.box_scene "cube.glb" (0., 0., 0.5) (1., 1., 1.) 0.;
  print_endline "custom_projection: 2 glb parts written"
