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
  Hb_geometry.box_scene (dir ^ "/default_slab.glb") (-2.15, 0.35, 0.45) (3.7, 0.4, 3.) 0.;
  Hb_geometry.box_scene (dir ^ "/default_panel.glb") (-2.15, 0., 0.45) (3., 0.12, 2.3) 0.;
  Hb_geometry.box_scene (dir ^ "/extra_slab.glb") (2.15, 0.35, 0.45) (3.7, 0.4, 3.) 0.;
  Hb_geometry.box_scene (dir ^ "/extra_panel.glb") (2.15, 0., 0.45) (3., 0.12, 2.3) 0.;
  Hb_geometry.box_scene (dir ^ "/divider.glb") (0., 0., 0.45) (0.16, 0.3, 3.1) 0.;
  Texture_png.write_texture dir "pixel_dark.png" "pixel_dark" 300 230;
  Texture_png.write_texture dir "pixel_light.png" "pixel_light" 300 230;
  (* Similarity redo line6 (docs/SIMILARITY.md): caption plate +
     stroke label naming the mechanism (no-label cap), white neon
     on dark plate; each stroke segment is its own part. *)
  Hb_geometry.box_scene "caption_plate.glb" (0.000, -0.550, -1.950) (7.600, 0.160, 0.600) 0.;
  Stroke_scene.text "white" (-3.500, -0.670, -2.140) (0.2473, 0., 0.) (0., 0., 0.380) 0.035 "DEFAULT + EXTRA SOURCE";
  Printf.printf "asset_extra_source: 5 parts + 2 textures written\n"
