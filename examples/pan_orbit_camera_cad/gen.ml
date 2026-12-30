(* Bevy examples/camera/pan_orbit_camera_cad.rs -> GLB parts
   (MIT/Apache upstream). Upstream loads a web glTF CAD model
   (PlaneEngine/scene.gltf, scale 2) with pisa environment
   maps; neither the remote asset nor ktx2 envmaps can be
   driven here, so the inspected model is a procedural
   stand-in engine assembly (crankcase, cylinder block, head,
   four cylinder caps, exhaust manifold, oil pan, flywheel),
   registered as such in pan_orbit_camera_cad.humanoc.
   Scene Z-up, model centred on the origin (the orbit focus),
   parts abut flush, never interpenetrate (bob verify
   fail-closes on overlap warnings). Default part format is
   GLB, not OBJ (AGENTS.md), via hb_geometry primitives via tools/hb_geometry.ml (hb_cli geometry); run with cwd =
   this directory (tools/humanoc.ml does that on every
   build/render); generated .glb parts are gitignored and
   regenerated each run. *)
#use "../../tools/hb_geometry.ml";;

let () =
  Hb_geometry.box_scene "crankcase.glb" (0., 0., -0.1) (1.6, 0.9, 0.7) 0.;
  Hb_geometry.box_scene "cyl_block.glb" (0., 0., 0.45) (1.5, 0.8, 0.4) 0.;
  Hb_geometry.box_scene "head.glb" (0., 0., 0.8) (1.55, 0.85, 0.3) 0.;
  Hb_geometry.box_scene "oil_pan.glb" (0., 0., -0.55) (1.2, 0.7, 0.2) 0.;
  Hb_geometry.box_scene "flywheel.glb" (0.9, 0., 0.) (0.2, 0.9, 0.9) 0.;
  Hb_geometry.box_scene "manifold.glb" (0., 0.49, 0.55) (1.4, 0.18, 0.18) 0.;
  (* cylinder caps: hb_geometry cylinder disc, top at z=1.07 *)
  List.iteri
    (fun i cx ->
       Hb_geometry.disc_scene (Printf.sprintf "cap_%d.glb" i)
         (cx, 0., 1.07 -. 0.06) 0.16 0.12 32)
    [ -0.55; -0.18; 0.18; 0.55 ];
  print_endline "pan_orbit_camera_cad: 10 glb parts written"
