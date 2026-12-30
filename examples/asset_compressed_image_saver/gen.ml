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
  Hb_geometry.disc_scene (dir ^ "/floor.glb") (0., 0., -0.04) 4. 0.04 48;
  Hb_geometry.sphere_scene (dir ^ "/sand_sphere.glb") (0., 0., 1.08) 1. 28 18;
  Hb_geometry.box_scene (dir ^ "/compressed.glb") (2.7, 1.3, 0.38) (1.25, 0.85, 0.6) 0.;
  Hb_geometry.box_scene (dir ^ "/mip_1.glb") (2.7, 1.3, 1.) (0.85, 0.6, 0.42) 0.;
  Hb_geometry.box_scene (dir ^ "/mip_2.glb") (2.7, 1.3, 1.45) (0.5, 0.4, 0.3) 0.;
  Texture_png.write_texture dir "sand.png" "sand" 384 384;
  Printf.printf "asset_compressed_image_saver: 5 parts + 1 textures written\n"
