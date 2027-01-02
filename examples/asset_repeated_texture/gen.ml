(* Bevy examples/asset semantic copy (MIT/Apache-2.0 bevy);
   scene semantics + blocked surfaces are documented in
   main.rt (Rattle ECS scene) and the committed .humanoc
   equivalence baseline. Parts are GLB via hb_geometry
   (tools/hb_geometry.ml); textures via tools/texture_png.ml;
   generated .glb/.png are gitignored, regenerated every render.
   Run: (cd examples/<dir> && ocaml gen.ml) *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;
#use "../../tools/bevy_asset.ml";;
#use "../../tools/png_palette.ml";;

let () =
  let dir = Filename.dirname Sys.argv.(0) in
  Hb_geometry.box_scene (dir ^ "/cube_repeat.glb") (-1.5, 0., 0.) (1., 1., 1.) 0.;
  Hb_geometry.box_scene (dir ^ "/cube_clamp.glb") (0., 0., 0.) (1., 1., 1.) 0.;
  Hb_geometry.box_scene (dir ^ "/cube_scaled.glb") (1.5, 0., 0.) (1., 1., 1.) 0.;
  Bevy_asset.fetch "assets/textures/fantasy_ui_borders" [ ("panel-border-010.png", 170, "551e1003a18e0e36b3d764c5df2dff69") ];
  Png_palette.recode_rgb8 "panel-border-010.png" "panel-border-010-rgb.png";
  (* Similarity redo line6 (docs/SIMILARITY.md): caption plate +
     stroke label naming the mechanism (no-label cap), white neon
     on dark plate; each stroke segment is its own part. *)
  Hb_geometry.box_scene "caption_plate.glb" (0.000, -0.850, -1.050) (5.600, 0.160, 0.550) 0.;
  Stroke_scene.text "white" (-2.500, -0.970, -1.230) (0.2049, 0., 0.) (0., 0., 0.380) 0.035 "REPEAT CLAMP SCALED";
  Printf.printf "asset_repeated_texture: 3 parts + 1 textures written\n"
