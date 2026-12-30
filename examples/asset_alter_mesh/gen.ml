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
  Hb_geometry.box_scene (dir ^ "/left_cube.glb") (-3., 0., 0.) (2.4, 2.4, 2.4) 0.;
  Hb_geometry.sphere_scene (dir ^ "/right_sphere.glb") (3., 0., 0.) 1.2 28 18;
  Hb_geometry.box_scene (dir ^ "/scale_marker.glb") (-3., 0., 1.75) (0.45, 0.45, 0.45) 0.;
  Printf.printf "asset_alter_mesh: 3 parts + 0 textures written\n"
