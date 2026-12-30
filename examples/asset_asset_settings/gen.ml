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
  Hb_geometry.box_scene (dir ^ "/panel_default.glb") (-2.35, 0., -0.35) (2.1, 0.12, 1.55) 0.;
  Hb_geometry.box_scene (dir ^ "/panel_meta.glb") (2.35, 0., -0.35) (2.1, 0.12, 1.55) 0.;
  Hb_geometry.box_scene (dir ^ "/panel_settings.glb") (0., 0., 1.85) (2.1, 0.12, 1.55) 0.;
  Hb_geometry.box_scene (dir ^ "/tag_default.glb") (-2.35, 0., -1.35) (1.2, 0.18, 0.22) 0.;
  Hb_geometry.box_scene (dir ^ "/tag_meta.glb") (2.35, 0., -1.35) (1.2, 0.18, 0.22) 0.;
  Hb_geometry.box_scene (dir ^ "/tag_settings.glb") (0., 0., 0.85) (1.2, 0.18, 0.22) 0.;
  Texture_png.write_texture dir "pixel_default.png" "pixel_dark" 256 192;
  Texture_png.write_texture dir "pixel_nearest.png" "pixel_big" 256 192;
  (* Similarity redo line6 (docs/SIMILARITY.md): caption plate +
     stroke label naming the mechanism (no-label cap), white neon
     on dark plate; each stroke segment is its own part. *)
  Hb_geometry.box_scene "caption_plate.glb" (0.000, -0.550, -1.950) (7.600, 0.160, 0.600) 0.;
  Stroke_scene.text "white" (-3.500, -0.670, -2.140) (0.2593, 0., 0.) (0., 0., 0.380) 0.035 "DEFAULT META SETTINGS";
  Printf.printf "asset_asset_settings: 6 parts + 2 textures written\n"
