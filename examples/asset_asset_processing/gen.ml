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
  Hb_geometry.box_scene (dir ^ "/node_a.glb") (-2.7, 0., 1.05) (1.15, 0.7, 1.15) 0.;
  Hb_geometry.box_scene (dir ^ "/node_e.glb") (-0.95, 0., 1.05) (1.15, 0.7, 1.15) 0.;
  Hb_geometry.box_scene (dir ^ "/node_b.glb") (-2.7, 0., -0.75) (1.15, 0.7, 1.15) 0.;
  Hb_geometry.box_scene (dir ^ "/node_c.glb") (-0.95, 0., -0.75) (1.15, 0.7, 1.15) 0.;
  Hb_geometry.box_scene (dir ^ "/link_ab.glb") (-2.7, 0., 0.15) (0.18, 0.3, 0.7) 0.;
  Hb_geometry.box_scene (dir ^ "/link_ae.glb") (-1.82, 0., 1.05) (0.65, 0.3, 0.18) 0.;
  Hb_geometry.box_scene (dir ^ "/link_bc.glb") (-1.82, 0., -0.75) (0.65, 0.3, 0.18) 0.;
  Hb_geometry.box_scene (dir ^ "/link_out.glb") (0.35, 0., 0.15) (1.1, 0.3, 0.18) 0.;
  Hb_geometry.box_scene (dir ^ "/processed_panel.glb") (2.45, 0., 0.3) (2.7, 0.12, 2.6) 0.;
  Texture_png.write_texture dir "processed.png" "textlines" 320 300;
  (* Similarity redo line6 (docs/SIMILARITY.md): caption plate +
     stroke label naming the mechanism (no-label cap), white neon
     on dark plate; each stroke segment is its own part. *)
  Hb_geometry.box_scene "caption_plate.glb" (0.000, -0.550, -1.950) (7.600, 0.160, 0.600) 0.;
  Stroke_scene.text "white" (-3.500, -0.670, -2.140) (0.3415, 0., 0.) (0., 0., 0.380) 0.035 "ASSET PROCESSING";
  Printf.printf "asset_asset_processing: 9 parts + 1 textures written\n"
