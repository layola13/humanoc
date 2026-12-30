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
  Hb_geometry.box_scene (dir ^ "/source_slab.glb") (0., 0.42, 0.5) (4.3, 0.3, 3.3) 0.;
  Hb_geometry.box_scene (dir ^ "/icon_panel.glb") (0., 0., 0.5) (3.2, 0.12, 2.4) 0.;
  Hb_geometry.box_scene (dir ^ "/frame_top.glb") (0., -0.12, 1.94) (3.7, 0.16, 0.3) 0.;
  Hb_geometry.box_scene (dir ^ "/frame_bottom.glb") (0., -0.12, -0.94) (3.7, 0.16, 0.3) 0.;
  Hb_geometry.box_scene (dir ^ "/frame_left.glb") (-1.85, -0.12, 0.5) (0.3, 0.16, 3.) 0.;
  Hb_geometry.box_scene (dir ^ "/frame_right.glb") (1.85, -0.12, 0.5) (0.3, 0.16, 3.) 0.;
  Texture_png.write_texture dir "icon.png" "icon" 320 240;
  Printf.printf "asset_custom_asset_reader: 6 parts + 1 textures written\n"
