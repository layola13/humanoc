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
  Hb_geometry.sphere_scene (dir ^ "/globe.glb") (-2.6, 0., 0.45) 1.15 28 18;
  Hb_geometry.sphere_scene (dir ^ "/hop_1.glb") (-0.95, 0., 1.25) 0.16 28 18;
  Hb_geometry.sphere_scene (dir ^ "/hop_2.glb") (-0.25, 0., 1.5) 0.16 28 18;
  Hb_geometry.box_scene (dir ^ "/picture.glb") (1.75, 0., 0.45) (3., 0.12, 2.3) 0.;
  Texture_png.write_texture dir "globe.png" "globe" 384 192;
  Texture_png.write_texture dir "bird.png" "pixel_dark" 300 230;
  (* Similarity redo line6 (docs/SIMILARITY.md): caption plate +
     stroke label naming the mechanism (no-label cap), white neon
     on dark plate; each stroke segment is its own part. *)
  Hb_geometry.box_scene "caption_plate.glb" (0.000, -0.550, -1.950) (7.600, 0.160, 0.600) 0.;
  Stroke_scene.text "white" (-3.500, -0.670, -2.140) (0.2724, 0., 0.) (0., 0., 0.380) 0.035 "HTTPS WEB ASSET BIRD";
  Printf.printf "asset_web_asset: 4 parts + 2 textures written\n"
