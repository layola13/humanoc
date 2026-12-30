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
  Hb_geometry.box_scene (dir ^ "/data_panel.glb") (0., 0., 0.85) (4.6, 0.12, 2.3) 0.;
  Hb_geometry.sphere_scene (dir ^ "/color_sphere.glb") (0., 0., -1.05) 0.48 28 18;
  Texture_png.write_texture dir "data.png" "bars_green" 460 230;
  Printf.printf "asset_custom_asset: 2 parts + 1 textures written\n"
