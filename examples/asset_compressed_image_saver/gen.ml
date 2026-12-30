(* Bevy examples/asset semantic copy (MIT/Apache-2.0 bevy);
   scene semantics + blocked surfaces are documented in
   main.rt (Rattle ECS scene) and the committed .humanoc
   equivalence baseline. Parts are GLB via hb_geometry
   (tools/hb_geometry.ml); textures via tools/texture_png.ml;
   generated .glb/.png are gitignored, regenerated every render.
   Run: (cd examples/<dir> && ocaml gen.ml) *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;
#use "../../tools/bevy_asset_files.ml";;

let () =
  let dir = Filename.dirname Sys.argv.(0) in
  Hb_geometry.disc_scene (dir ^ "/floor.glb") (0., 0., -0.04) 4. 0.04 48;
  Hb_geometry.sphere_scene (dir ^ "/sand_sphere.glb") (0., 0., 1.08) 1. 28 18;
  Hb_geometry.box_scene (dir ^ "/compressed.glb") (2.45, 1.3, 0.34) (1.0, 0.7, 0.5) 0.;
  Hb_geometry.box_scene (dir ^ "/mip_1.glb") (2.45, 1.3, 0.86) (0.68, 0.48, 0.34) 0.;
  Hb_geometry.box_scene (dir ^ "/mip_2.glb") (2.45, 1.3, 1.26) (0.4, 0.32, 0.24) 0.;
  Bevy_asset_files.fetch "GroundSand005" [ ("GroundSand005_ORM_2K.png", 3935494, "35d40e9589d912ea661b908d84d0f3f4") ];
  (* Similarity redo line6 (docs/SIMILARITY.md): caption plate +
     stroke label naming the mechanism (no-label cap), white neon
     on dark plate; each stroke segment is its own part. *)
  Hb_geometry.box_scene "caption_plate.glb" (0.000, -3.400, 0.900) (7.000, 0.160, 0.600) 0.;
  Stroke_scene.text "white" (-3.200, -3.520, 0.710) (0.3333, 0., 0.) (0., 0., 0.380) 0.035 "KTX2 MIP LEVELS";
  Printf.printf "asset_compressed_image_saver: 5 parts + 1 textures written\n"
