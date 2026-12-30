(* Bevy examples/asset semantic copy (MIT/Apache-2.0 bevy);
   scene semantics + blocked surfaces are documented in
   main.rt (Rattle ECS scene) and the committed .humanoc
   equivalence baseline. Parts are GLB via hb_geometry
   (tools/hb_geometry.ml); textures via tools/texture_png.ml;
   generated .glb/.png are gitignored, regenerated every render.
   Run: (cd examples/<dir> && ocaml gen.ml) *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;
#use "../../tools/texture_png.ml";;

let () =
  let dir = Filename.dirname Sys.argv.(0) in
  Hb_geometry.box_scene (dir ^ "/plane.glb") (0., 0., -0.72) (9.2, 4.4, 0.16) 0.;
  Hb_geometry.sphere_scene (dir ^ "/golf_ball.glb") (-3.6, 0., 0.) 0.68 28 18;
  Hb_geometry.cylinder_bevy (dir ^ "/alien_cake.glb")
    (Hb_geometry.to_bevy (-1.8, 0., -0.14)) 0.75 1.15 32;
  Hb_geometry.cylinder_bevy (dir ^ "/birthday_cake.glb")
    (Hb_geometry.to_bevy (0., 0., -0.24)) 0.8 0.95 32;
  Hb_geometry.sphere_scene (dir ^ "/flight_helmet.glb") (1.8, 0., 0.05) 0.72 28 18;
  Hb_geometry.geometry "torus" (dir ^ "/torus.glb")
    (Some "major_radius=0.62,minor_radius=0.26,major_resolution=36,minor_resolution=16")
    (Hb_geometry.to_bevy (3.6, 0., 0.05)) (Hb_geometry.euler_arg (-90., 0., 0.));
  (* Similarity redo line6 (docs/SIMILARITY.md): caption plate +
     stroke label naming the mechanism (no-label cap), white neon
     on dark plate; each stroke segment is its own part. *)
  Hb_geometry.box_scene "caption_plate.glb" (0.000, -2.450, -0.950) (8.600, 0.160, 0.600) 0.;
  Stroke_scene.text "white" (-3.800, -2.570, -1.140) (0.3115, 0., 0.) (0., 0., 0.380) 0.035 "MULTI ASSET SYNC OK";
  Printf.printf "asset_multi_asset_sync: 6 parts + 0 textures written\n"
