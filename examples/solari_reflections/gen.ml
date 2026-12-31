(* Bevy examples/3d/solari_reflections.rs -> GLB parts
   (MIT/Apache-2.0 upstream bevy; attribution retained).
   Semantics copied (default state: metallic, roughness
   preset Mirror = 0, phase 0): room 18 wide x 21 deep x
   8 high (floor Plane3d half (9,10.5) at bevy z=1.5,
   walls bevy z=-9/12 and x=+-9 tinted red/blue, ceiling
   bevy y=8, emissive lamp plane half 1.75 at bevy
   (0,7.8,0.5)); test-mirror panel Plane3d half (2,1.5)
   at bevy (2.4,1.7,-3) yaw 0.22 pitch -0.16; two nested
   mirror planes half (1.3,1.9) at bevy (-5.2,2,-3.5) /
   (-1.8,2,-3.5) yaw +-1.04; sliding test sphere r=0.8
   bevy (0,0.9,3.6); orbiting red cube 0.6 at phase-0
   bevy (3.5,1.5,3.1); yellow cube 0.36 at bevy
   (-3.5,2,-4); FlightHelmet at bevy (4.8,0,-1.6) scale 4.
   uv_checker_bw floor texture -> 3x3 checker tiles (one
   part per tile). 2026-12-31 asset audit B (3d q-z): the
   real FlightHelmet glTF (CC0, Microsoft via Khronos;
   bevy assets/models/FlightHelmet) is fetched pinned +
   size/MD5 verified (tools/bevy_asset.ml), never
   committed, and spawned per node preset=gltf in
   main.rt at scene (4.8,1.6,0) scale 4 rot_z 180,
   replacing the shell+visor ellipsoid proxy. Panels are thin boxes
   (bob verify needs watertight pieces); panel pitch -0.16 restored batch E 2026-12-31 via obox
   (yaw sign flips under the frame change). Bevy y-up -> bob z-up: (x,y,z)->
   (x,-z,y). Default part format is GLB, not OBJ
   (AGENTS.md), via tools/hb_geometry.ml (hb_geometry); run with cwd = this
   directory; generated .glb parts are gitignored. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/bevy_asset.ml";;

let pi = acos (-1.)
let fst3 (a, _, _) = a
let snd3 (_, b, _) = b
let thd3 (_, _, c) = c
let box name centre size = Hb_geometry.box_scene name centre size 0.

let () =
  (* Checker floor tiles: scene x -9..9, y -12..9, top z=0. *)
  for row = 0 to 6 do
    for col = 0 to 5 do
      box
        (Printf.sprintf "tile_%d_%d.glb" row col)
        (-7.5 +. 3. *. float_of_int col,
         -10.5 +. 3. *. float_of_int row, -0.05)
        (3., 3., 0.1)
    done
  done;
  box "wall_back.glb" (0., 9.1, 4.) (18., 0.2, 8.);
  box "wall_front.glb" (0., -12.1, 4.) (18., 0.2, 8.);
  box "wall_left.glb" (-9.1, -1.5, 4.) (0.2, 21., 8.);
  box "wall_right.glb" (9.1, -1.5, 4.) (0.2, 21., 8.);
  box "ceiling.glb" (0., -1.5, 8.05) (18., 21., 0.1);
  box "lamp.glb" (0., -0.5, 7.8) (3.5, 3.5, 0.12);
  (* Mirrors: yaw about bevy Y = -yaw about scene Z.
     Batch E 2026-12-31: test panel pitch -0.16 restored
     via obox (was dropped, panel read matte grey reflecting
     the back wall; pitched normal tilts up and reflects the
     checker floor / lamp toward camera like upstream). *)
  let yaw = -0.22 and pitch = 0.16 in
  let u = (cos yaw, sin yaw, 0.) in
  let n0 = (0., -. cos pitch, sin pitch) in
  let n =
    (fst3 n0 *. cos yaw -. snd3 n0 *. sin yaw,
     fst3 n0 *. sin yaw +. snd3 n0 *. cos yaw, thd3 n0) in
  let v =
    (snd3 n *. thd3 u -. thd3 n *. snd3 u,
     thd3 n *. fst3 u -. fst3 n *. thd3 u,
     fst3 n *. snd3 u -. snd3 n *. fst3 u) in
  Hb_geometry.obox_scene "mirror_panel.glb" (2.4, 3., 1.7)
    (u, v, n) (2., 1.5, 0.04);
  Hb_geometry.box_scene "mirror_nested_l.glb" (-5.2, 3.5, 2.) (2.6, 0.08, 3.8)
    (-1.04 *. 180. /. pi);
  Hb_geometry.box_scene "mirror_nested_r.glb" (-1.8, 3.5, 2.) (2.6, 0.08, 3.8)
    (1.04 *. 180. /. pi);
  Hb_geometry.ellipsoid_scene "test_sphere.glb" (0., -3.6, 0.9)
    (0.8, 0.8, 0.8) 48 32;
  box "cube_red.glb" (3.5, -3.1, 1.5) (0.6, 0.6, 0.6);
  box "cube_yellow.glb" (-3.5, 4., 2.) (0.36, 0.36, 0.36);
  (* Real FlightHelmet asset (CC0), pinned + verified. *)
  Bevy_asset.fetch "assets/models/FlightHelmet"
    [ ("FlightHelmet.gltf", 18511, "4c28b942352dcfcf6c73fdd3d7023f7e");
      ("FlightHelmet.bin", 3227148, "df18920bf2ceeb0ebe12418cee17f805");
      ("FlightHelmet_Materials_GlassPlasticMat_BaseColor.png", 217227,
       "151577847c706bdc6013e2e2ef57ae80");
      ("FlightHelmet_Materials_GlassPlasticMat_Normal.png", 248241,
       "11ab59d7e0498410a5c7f2ca4ffcae05");
      ("FlightHelmet_Materials_GlassPlasticMat_OcclusionRoughMetal.png",
       289819, "ba8e0e0bc13c68fc7ae046b609d31278");
      ("FlightHelmet_Materials_LeatherPartsMat_BaseColor.png", 313659,
       "57608f440f2348720a058d9b0bfbb994");
      ("FlightHelmet_Materials_LeatherPartsMat_Normal.png", 365647,
       "7c8d21a0e4f7fbdd8a60fd0d2564a53d");
      ("FlightHelmet_Materials_LeatherPartsMat_OcclusionRoughMetal.png",
       335246, "9aba89fa197fbc49d0dc4f8eef6dbdf8");
      ("FlightHelmet_Materials_LensesMat_BaseColor.png", 244032,
       "1ecb9b0f5ffd8f622d2232663f082228");
      ("FlightHelmet_Materials_LensesMat_Normal.png", 1322,
       "4a3df689dfbc3581bce07631ac441e67");
      ("FlightHelmet_Materials_LensesMat_OcclusionRoughMetal.png",
       183549, "93c3f9c72b405c7cec78644757d55450");
      ("FlightHelmet_Materials_MetalPartsMat_BaseColor.png", 294185,
       "3f64bc62c864924468853a9171c8a219");
      ("FlightHelmet_Materials_MetalPartsMat_Normal.png", 297070,
       "67cfe304a454c44fcbbbecb859c1241c");
      ("FlightHelmet_Materials_MetalPartsMat_OcclusionRoughMetal.png",
       317273, "81d356505ce1cfb21c842f19fbabf965");
      ("FlightHelmet_Materials_RubberWoodMat_BaseColor.png", 255194,
       "194943aa67d8ebd204fcd9da78fbffe9");
      ("FlightHelmet_Materials_RubberWoodMat_Normal.png", 259025,
       "b4d62794316e542fecad706dbafed690");
      ("FlightHelmet_Materials_RubberWoodMat_OcclusionRoughMetal.png",
       301613, "fede4016ca9a2693d2c9aa7e357070b5") ];
  print_endline "solari_reflections: 54 glb parts + FlightHelmet asset ready"
