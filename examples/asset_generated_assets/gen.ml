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
  Hb_geometry.cone_scene (dir ^ "/cone.glb") (-2., 0., -1.) (-2., 0., 1.) 1. 32;
  Hb_geometry.geometry "torus" (dir ^ "/torus.glb")
    (Some "major_radius=1.,minor_radius=0.2,major_resolution=36,minor_resolution=16")
    (Hb_geometry.to_bevy (2., 0., 0.)) [];
  Printf.printf "asset_generated_assets: 2 parts + 0 textures written\n"
