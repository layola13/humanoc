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
  Hb_geometry.box_scene (dir ^ "/archive.glb") (-2.3, 0., 0.3) (1.3, 1.3, 1.3) 0.;
  Hb_geometry.box_scene (dir ^ "/strap.glb") (-2.3, 0., 0.3) (1.42, 1.42, 0.3) 0.;
  Hb_geometry.cone_scene (dir ^ "/flow.glb") (-0.85, 0., -0.15) (-0.85, 0., 0.75) 0.32 32;
  Hb_geometry.box_scene (dir ^ "/picture.glb") (1.2, 0., 0.5) (3.4, 0.12, 2.5) 0.;
  Texture_png.write_texture dir "picture.png" "icon" 320 240;
  (* Similarity redo line6 (docs/SIMILARITY.md): caption plate +
     stroke label naming the mechanism (no-label cap), white neon
     on dark plate; each stroke segment is its own part. *)
  Hb_geometry.box_scene "caption_plate.glb" (0.000, -0.550, -1.950) (7.600, 0.160, 0.600) 0.;
  Stroke_scene.text "white" (-3.500, -0.670, -2.140) (0.2869, 0., 0.) (0., 0., 0.380) 0.035 "DECOMPRESS TO IMAGE";
  Printf.printf "asset_asset_decompression: 4 parts + 1 textures written\n"
