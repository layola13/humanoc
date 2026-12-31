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
  Hb_geometry.box_scene (dir ^ "/source_slab.glb") (0., 0.42, 0.5) (4.3, 0.3, 3.3) 0.;
  Hb_geometry.obox_scene (dir ^ "/icon_panel.glb") (0., 0., 0.5) ((-1., 0., 0.), (0., 0., -1.), (0., -1., 0.)) (1.2, 1.2, 0.06);
  Hb_geometry.box_scene (dir ^ "/frame_top.glb") (0., -0.12, 1.94) (3.7, 0.16, 0.3) 0.;
  Hb_geometry.box_scene (dir ^ "/frame_bottom.glb") (0., -0.12, -0.94) (3.7, 0.16, 0.3) 0.;
  Hb_geometry.box_scene (dir ^ "/frame_left.glb") (-1.85, -0.12, 0.5) (0.3, 0.16, 3.) 0.;
  Hb_geometry.box_scene (dir ^ "/frame_right.glb") (1.85, -0.12, 0.5) (0.3, 0.16, 3.) 0.;
  Bevy_asset.fetch "assets/branding" [ ("icon.png", 15860, "45810e521ac1eee4c0c09b1d40cb7ecd") ];
  (* Similarity redo line6 (docs/SIMILARITY.md): caption plate +
     stroke label naming the mechanism (no-label cap), white neon
     on dark plate; each stroke segment is its own part. *)
  Hb_geometry.box_scene "caption_plate.glb" (0.000, -0.550, -1.950) (7.600, 0.160, 0.600) 0.;
  Stroke_scene.text "white" (-3.500, -0.670, -2.140) (0.3030, 0., 0.) (0., 0., 0.380) 0.035 "CUSTOM READER ICON";
  Printf.printf "asset_custom_asset_reader: 6 parts + 1 textures written\n"
