(* Generator for examples/clearcoat: Bevy examples/3d/clearcoat.rs
   semantic copy (MIT/Apache-2.0 bevy). Four r=0.9 spheres in a
   2x2 grid: blue car paint (clearcoat 1, cc-rough 0.1, metallic
   0.9, rough 0.5, BlueNoise normal map), coated glass bubble
   (clearcoat 1, metallic 0.5, rough 0.1, srgba 0.9,0.9,0.9,0.3
   AlphaMode::Blend), golf ball (GolfBall.glb, KHR_materials_
   clearcoat, clearcoat+main normal maps), scratched gold
   (clearcoat 1, cc-rough 0.3, metallic 0.9, rough 0.1, GOLD,
   ScratchedGold clearcoat normal map). Camera bevy (0,0,10)
   fov 27deg, Hdr + AcesFitted, pisa skybox/env-map, white point
   light intensity 100000 orbiting, spheres rotating 0.8 rad/s.
   Bevy Y-up (x,y,z) -> humanoc Z-up (x,-z,y): grid in XZ plane
   at y=0, camera on -Y. Run:
     (cd examples/clearcoat && ocaml gen.ml)
   Project form carries only material preset+colour, so the
   clearcoat layer itself is expressed by glossy presets (chrome
   tinted blue = metallic car paint under a glossy coat, glass =
   coated bubble, ceramic = golf ball, gold = scratched gold);
   golf dimples are baked into the geometry. Numeric clearcoat /
   clearcoat_perceptual_roughness, normal textures, glTF asset,
   skybox/env-map ktx2, HDR/ACES and the UI light toggle are
   blocked / excluded, registered in clearcoat.humanoc. Parts
   are GLB (AGENTS.md default), written via tools/glb.ml; run
   with cwd = this directory. *)
#use "../../tools/hb_geometry.ml";;

let dir = Filename.dirname Sys.argv.(0)
let path name = Filename.concat dir name

let () =
  (* bevy (-1,1,0) car paint, (-1,-1,0) glass bubble,
     (1,1,0) golf ball, (1,-1,0) scratched gold; scale 0.9.
     Scene centres (x,0,z_bevy_y): sphere cx cz in old form. *)
  Hb_geometry.sphere_scene (path "car_paint.glb") (-1., 0., 1.)
    0.9 48 32;
  Hb_geometry.sphere_scene (path "glass_bubble.glb") (-1., 0., -1.)
    0.9 48 32;
  (* Golf dimples: ~140 fibonacci centres, radius pulled in
     near each centre (hb_geometry dimpled-sphere). *)
  Hb_geometry.geometry "dimpled-sphere" (path "golf_ball.glb")
    (Some "radius=0.9,sectors=96,stacks=64,dimples=140,dimple_radius=0.16,depth=0.035")
    (Hb_geometry.to_bevy (1., 0., 1.)) [];
  Hb_geometry.sphere_scene (path "scratched_gold.glb") (1., 0., -1.)
    0.9 48 32;
  (* Backdrop panel behind the grid (pisa skybox stand-in):
     thin closed box at scene y=3..3.2 facing the camera. *)
  Hb_geometry.box_scene (path "backdrop.glb") (0., 3.1, 0.)
    (14., 0.2, 8.) 0.;
  Printf.printf "clearcoat: 4 spheres + backdrop written\n"
