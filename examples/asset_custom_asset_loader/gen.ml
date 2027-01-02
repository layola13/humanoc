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
  Hb_geometry.box_scene (dir ^ "/loader_crate.glb") (-2.5, 0., 0.35) (1.5, 1.1, 1.9) 0.;
  Hb_geometry.box_scene (dir ^ "/loader_slot.glb") (-2.5, -0.58, 0.75) (1., 0.14, 0.28) 0.;
  Hb_geometry.cone_scene (dir ^ "/flow.glb") (-1.15, 0., -0.075) (-1.15, 0., 0.775) 0.3 32;
  Hb_geometry.box_scene (dir ^ "/value_panel.glb") (1.35, 0., 0.5) (3.3, 0.12, 2.5) 0.;
  (* Similarity redo line6 (docs/SIMILARITY.md): caption plate +
     stroke label naming the mechanism (no-label cap), white neon
     on dark plate; each stroke segment is its own part. *)
  Hb_geometry.box_scene "caption_plate.glb" (0.000, -0.550, -1.950) (7.600, 0.160, 0.600) 0.;
  Stroke_scene.text "white" (-3.300, -0.670, -2.140) (0.3300, 0., 0.) (0., 0., 0.380) 0.035 "LOADER VALUE 42";
  Stroke_scene.text "gold" (0.09, -0.12, -0.25) (1.1, 0., 0.) (0., 0., 1.5) 0.09 "42";
  Printf.printf "asset_custom_asset_loader: 4 parts + 1 textures written\n"
