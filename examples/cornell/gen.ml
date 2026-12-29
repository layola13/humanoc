(* Cornell box GLB parts: axis boxes, tall/short rotated about Z.
   Default part format is GLB, not OBJ (AGENTS.md). Run with cwd =
   this directory (tools/humanoc.ml does that on every build/render);
   generated .glb parts are gitignored and regenerated each run. *)
#use "../../tools/glb.ml";;

let () =
  Glb.write_box "floor.glb" (0., 0., -0.01) (1., 1., 0.02) 0.;
  Glb.write_box "ceiling.glb" (0., 0., 1.01) (1., 1., 0.02) 0.;
  Glb.write_box "back.glb" (0., 0.51, 0.5) (1., 0.02, 1.) 0.;
  Glb.write_box "left.glb" (-0.51, 0., 0.5) (0.02, 1., 1.) 0.;
  Glb.write_box "right.glb" (0.51, 0., 0.5) (0.02, 1., 1.) 0.;
  Glb.write_box "tall.glb" (-0.18, 0.18, 0.3) (0.3, 0.3, 0.6) 15.;
  Glb.write_box "short.glb" (0.2, -0.15, 0.15) (0.3, 0.3, 0.3) (-18.)
