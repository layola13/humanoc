(* Bevy examples/asset semantic copy (MIT/Apache-2.0 bevy);
   scene semantics + blocked surfaces are documented in
   main.rt (Rattle ECS scene) and the committed .humanoc
   equivalence baseline. Parts are GLB via hb_geometry
   (tools/hb_geometry.ml); textures via tools/texture_png.ml;
   generated .glb/.png are gitignored, regenerated every render.
   Run: (cd examples/<dir> && ocaml gen.ml) *)
#use "../../tools/hb_geometry.ml";;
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
  Printf.printf "asset_asset_settings: 6 parts + 2 textures written\n"
