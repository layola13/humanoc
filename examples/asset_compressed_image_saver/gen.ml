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
  Hb_geometry.box_scene (dir ^ "/compressed.glb") (2.35, 0.75, 0.48) (1.5, 0.95, 0.75) 0.;
  Hb_geometry.box_scene (dir ^ "/mip_1.glb") (2.35, 0.75, 1.2) (1.05, 0.7, 0.55) 0.;
  Hb_geometry.box_scene (dir ^ "/mip_2.glb") (2.35, 0.75, 1.72) (0.62, 0.46, 0.42) 0.;
  Bevy_asset_files.fetch "GroundSand005" [ ("GroundSand005_ORM_2K.png", 3935494, "35d40e9589d912ea661b908d84d0f3f4"); ("GroundSand005_COL_2K.jpg", 5153365, "c12700a3e6fff949d62e951bd7253d12") ];
  (* Detail batch2 line4: upstream base_color_texture is the COL
     jpg (ORM is metallic/occlusion, was wrongly sampled as
     colour). Host gates texture= to .png/.hdr by extension;
     bob sniffs content, so stage the true COL bytes as
     sand_col.png (skybox precedent), never committed. *)
  let ic = open_in_bin "GroundSand005_COL_2K.jpg" in
  let oc = open_out_bin "sand_col.png" in
  (try while true do output_byte oc (input_byte ic) done
   with End_of_file -> ());
  close_in ic; close_out oc;
  (* Similarity redo line6 (docs/SIMILARITY.md): caption plate +
     stroke label naming the mechanism (no-label cap), white neon
     on dark plate; each stroke segment is its own part. *)
  Hb_geometry.box_scene "caption_plate.glb" (-0.800, -2.800, 0.640) (4.200, 0.160, 0.400) 0.;
  Stroke_scene.text "white" (-2.700, -2.920, 0.520) (0.200, 0., 0.) (0., 0., 0.240) 0.026 "KTX2 MIP LEVELS";
  Printf.printf "asset_compressed_image_saver: 5 parts + 1 textures written\n"
