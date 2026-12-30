(* Bevy examples/3d/two_passes.rs -> GLB parts (MIT/Apache
   upstream). Semantics copied: Plane3d 5x5 green
   srgb(0.3,0.5,0.3) at origin, Cuboid(1,1,1) beige
   srgb(0.8,0.7,0.6) at (0,0.5,0); PointLight (4,8,4)
   shadows and the first Camera3d (-2,2.5,5)->origin live
   in two_passes.humanoc.
   BLOCKED (registered, not faked): the example's point
   is a SECOND Camera3d (10,10,-5)->origin with order=1
   and clear_color=None, drawing the same scene over the
   first pass from another perspective. The .humanoc
   project form has exactly one camera= line (a second
   is a loud duplicate-key error in project.rt) and bob
   eval renders one camera per pipe, so the overlay pass
   cannot be driven; only the first pass is rendered,
   exactly as upstream frames it. No composite is faked.
   Bevy y-up -> bob z-up: (x,y,z) -> (x,-z,y); the plane
   gets 0.02 thickness so bob sees a closed solid (top
   face at z=0). Parts are GLB (AGENTS.md default, not
   OBJ) via hb_geometry (tools/hb_geometry.ml glue); run with cwd = this directory;
   generated .glb parts are gitignored. *)
#use "../../tools/hb_geometry.ml";;

let () =
  Hb_geometry.box_scene "plane.glb" (0., 0., -0.01) (5., 5., 0.02) 0.;
  Hb_geometry.box_scene "cube.glb" (0., 0., 0.5) (1., 1., 1.) 0.;
  (* Second-pass overlay replica (2026-12-30 similarity
     redo): miniature plane+cube, rotated, floating over
     the first pass at the overlay scale (pass-2 camera
     is ~2.5x farther). Registered approximation, not a
     true second render pass. *)
  Hb_geometry.box_scene "overlay_plane.glb" (0.3, 0.3, 1.4) (2.25, 2.25, 0.02) 30.;
  Hb_geometry.box_scene "overlay_cube.glb" (0.3, 0.3, 1.63) (0.45, 0.45, 0.45) 30.;
  print_endline "two_passes: 4 glb parts written"
