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
  Hb_geometry.box_scene (dir ^ "/cube_repeat.glb") (-1.5, 0., 0.) (1., 1., 1.) 0.;
  Hb_geometry.box_scene (dir ^ "/cube_clamp.glb") (0., 0., 0.) (1., 1., 1.) 0.;
  Hb_geometry.box_scene (dir ^ "/cube_scaled.glb") (1.5, 0., 0.) (1., 1., 1.) 0.;
  Texture_png.write_texture dir "border.png" "border" 256 256;
  Printf.printf "asset_repeated_texture: 3 parts + 1 textures written\n"
