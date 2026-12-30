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
  Hb_geometry.geometry "torus" (dir ^ "/torus_ghost.glb")
    (Some "major_radius=1.05,minor_radius=0.36,major_resolution=36,minor_resolution=16")
    (Hb_geometry.to_bevy (0.55, 0.85, 0.55)) (Hb_geometry.euler_arg (-90., 0., 0.));
  Hb_geometry.geometry "torus" (dir ^ "/torus.glb")
    (Some "major_radius=1.05,minor_radius=0.36,major_resolution=36,minor_resolution=16")
    (Hb_geometry.to_bevy (-0.25, 0., 0.25)) (Hb_geometry.euler_arg (-90., 0., 0.));
  Hb_geometry.box_scene (dir ^ "/source_file.glb") (-0.25, 0., -1.55) (2.6, 0.9, 0.18) 0.;
  (* Similarity redo line6 (docs/SIMILARITY.md): caption plate +
     stroke label naming the mechanism (no-label cap), white neon
     on dark plate; each stroke segment is its own part. *)
  Hb_geometry.box_scene "caption_plate.glb" (0.000, -1.000, -1.500) (7.000, 0.160, 0.600) 0.;
  Stroke_scene.text "white" (-3.200, -1.120, -1.690) (0.3122, 0., 0.) (0., 0., 0.380) 0.035 "HOT RELOAD TORUS";
  Printf.printf "asset_hot_asset_reloading: 3 parts + 0 textures written\n"
