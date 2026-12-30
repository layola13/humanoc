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
  Hb_geometry.box_scene (dir ^ "/scene_slab.glb") (0., 0., -0.85) (6.6, 2.4, 0.18) 0.;
  Hb_geometry.box_scene (dir ^ "/box_red.glb") (-2.3, 0., 0.) (1.15, 1.15, 1.15) 0.;
  Hb_geometry.box_scene (dir ^ "/sub_red.glb") (-2.3, 0., 0.78) (0.4, 0.4, 0.4) 0.;
  Hb_geometry.box_scene (dir ^ "/box_blue.glb") (0., 0.25, 0.3) (1.15, 1.15, 1.15) 0.;
  Hb_geometry.box_scene (dir ^ "/sub_blue.glb") (0., 0.25, 1.08) (0.4, 0.4, 0.4) 0.;
  Hb_geometry.box_scene (dir ^ "/box_green.glb") (2.3, -0.15, -0.05) (1.15, 1.15, 1.15) 0.;
  Hb_geometry.box_scene (dir ^ "/sub_green.glb") (2.3, -0.15, 0.73) (0.4, 0.4, 0.4) 0.;
  Hb_geometry.box_scene (dir ^ "/box_yellow.glb") (-1.15, -0.35, 1.05) (0.85, 0.85, 0.85) 0.;
  Hb_geometry.box_scene (dir ^ "/sub_yellow.glb") (-1.15, -0.35, 1.68) (0.32, 0.32, 0.32) 0.;
  Hb_geometry.box_scene (dir ^ "/box_violet.glb") (1.2, 0.35, 1.15) (0.85, 0.85, 0.85) 0.;
  Hb_geometry.box_scene (dir ^ "/sub_violet.glb") (1.2, 0.35, 1.78) (0.32, 0.32, 0.32) 0.;
  Printf.printf "asset_asset_saving_with_subassets: 11 parts + 0 textures written\n"
