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
  Hb_geometry.box_scene (dir ^ "/canvas.glb") (0., 0., 1.) (4.6, 0.12, 2.9) 0.;
  Hb_geometry.box_scene (dir ^ "/palette_0.glb") (-3.2, 0., -1.15) (0.62, 0.3, 0.62) 0.;
  Hb_geometry.box_scene (dir ^ "/palette_1.glb") (-2.4, 0., -1.15) (0.62, 0.3, 0.62) 0.;
  Hb_geometry.box_scene (dir ^ "/palette_2.glb") (-1.6, 0., -1.15) (0.62, 0.3, 0.62) 0.;
  Hb_geometry.box_scene (dir ^ "/palette_3.glb") (-0.8, 0., -1.15) (0.62, 0.3, 0.62) 0.;
  Hb_geometry.box_scene (dir ^ "/palette_4.glb") (0., 0., -1.15) (0.62, 0.3, 0.62) 0.;
  Hb_geometry.box_scene (dir ^ "/palette_5.glb") (0.8, 0., -1.15) (0.62, 0.3, 0.62) 0.;
  Hb_geometry.box_scene (dir ^ "/palette_6.glb") (1.6, 0., -1.15) (0.62, 0.3, 0.62) 0.;
  Hb_geometry.box_scene (dir ^ "/palette_7.glb") (2.4, 0., -1.15) (0.62, 0.3, 0.62) 0.;
  Hb_geometry.box_scene (dir ^ "/palette_8.glb") (3.2, 0., -1.15) (0.62, 0.3, 0.62) 0.;
  Texture_png.write_texture dir "canvas.png" "paint" 460 290;
  (* Similarity redo line6 (docs/SIMILARITY.md): caption plate +
     stroke label naming the mechanism (no-label cap), white neon
     on dark plate; each stroke segment is its own part. *)
  Hb_geometry.box_scene "caption_plate.glb" (0.000, -0.550, -1.950) (7.600, 0.160, 0.600) 0.;
  Stroke_scene.text "white" (-3.500, -0.670, -2.140) (0.3415, 0., 0.) (0., 0., 0.380) 0.035 "PAINT SAVE IMAGE";
  Printf.printf "asset_asset_saving: 10 parts + 1 textures written\n"
