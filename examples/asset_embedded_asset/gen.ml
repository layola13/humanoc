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
#use "../../tools/bevy_asset.ml";;

let () =
  let dir = Filename.dirname Sys.argv.(0) in
  Hb_geometry.box_scene (dir ^ "/binary_slab.glb") (0., 0.38, 0.45) (5., 0.55, 3.5) 0.;
  Hb_geometry.obox_scene (dir ^ "/pixel_panel.glb") (-0.35, -0.05, 0.45) ((-1., 0., 0.), (0., 0., -1.), (0., -1., 0.)) (1.275, 1.275, 0.06);
  Hb_geometry.box_scene (dir ^ "/chip.glb") (1.95, -0.05, 1.55) (0.62, 0.2, 0.62) 0.;
  Hb_geometry.box_scene (dir ^ "/chip_pin.glb") (1.95, -0.05, -1.) (0.62, 0.2, 0.24) 0.;
  Bevy_asset.fetch "assets/branding" [ ("icon.png", 15860, "45810e521ac1eee4c0c09b1d40cb7ecd") ];
  (* Similarity redo line6 (docs/SIMILARITY.md): caption plate +
     stroke label naming the mechanism (no-label cap), white neon
     on dark plate; each stroke segment is its own part. *)
  Hb_geometry.box_scene "caption_plate.glb" (0.000, -0.550, -1.950) (7.600, 0.160, 0.600) 0.;
  Stroke_scene.text "white" (-3.500, -0.670, -2.140) (0.2724, 0., 0.) (0., 0., 0.380) 0.035 "EMBEDDED PIXEL ASSET";
  Printf.printf "asset_embedded_asset: 4 parts + 1 textures written\n"
