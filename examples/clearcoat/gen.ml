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
   Asset audit B (2026-12-31): GolfBall.glb true glTF node
   (preset=gltf) + BlueNoise/ScratchedGold true normal
   textures, pinned fetch size+md5, never committed
   (CREDITS.md no independent lines, bevy MIT/Apache).
   Line3 2026-12-31: numeric clearcoat=1/metallic/
   roughness mat axes wired (upstream values), presets
   retired; skybox/env
   ktx2, HDR/ACES, UI toggle blocked/excluded (humanoc). Parts
   are GLB (AGENTS.md default), written via tools/glb.ml; run
   with cwd = this directory. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/bevy_asset.ml";;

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
  Bevy_asset.fetch "assets/models/GolfBall"
    [ ("GolfBall.glb", 961552, "88fd45e8f97bebf70e95ecfde4b723e2") ];
  Bevy_asset.fetch "assets/textures"
    [ ("BlueNoise-Normal.png", 563870,
       "12f957c99753e220009b012f74e373cc");
      ("ScratchedGold-Normal.png", 1076429,
       "bd46802bf343d4da9b29b07128c190ed") ];
  Hb_geometry.sphere_scene (path "scratched_gold.glb") (1., 0., -1.)
    0.9 48 32;
  (* Backdrop panel behind the grid (pisa skybox stand-in):
     thin closed box at scene y=3..3.2 facing the camera. *)
  Hb_geometry.box_scene (path "backdrop.glb") (0., 3.1, 0.)
    (14., 0.2, 8.) 0.;
  Printf.printf "clearcoat: 3 spheres + backdrop + true GolfBall/normals\n"
