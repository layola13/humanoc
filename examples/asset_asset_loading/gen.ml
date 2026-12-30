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
  Hb_geometry.geometry "torus" (dir ^ "/torus.glb")
    (Some "major_radius=0.8,minor_radius=0.35,major_resolution=36,minor_resolution=16")
    (Hb_geometry.to_bevy (-3., 0., 0.)) (Hb_geometry.euler_arg (-90., 0., 0.));
  Hb_geometry.box_scene (dir ^ "/cube.glb") (0., 0., 0.) (1.4, 1.4, 1.4) 0.;
  Hb_geometry.sphere_scene (dir ^ "/sphere_shape.glb") (3., 0., 0.) 0.9 28 18;
  Printf.printf "asset_asset_loading: 3 parts + 0 textures written\n"
