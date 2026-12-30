(* Bevy examples/3d/solari.rs -> GLB parts (MIT/Apache-2.0
   upstream bevy; attribution retained).
   Semantics copied (default scene, no --many-lights):
   pica_pica mini_diorama_01.glb at scale 10 + robot_01.glb
   at scale 2, bevy (-2,0.05,-2.1) rotY PI/2, patrolling a
   rectangle; DirectionalLight FULL_DAYLIGHT with shadow
   maps OFF (Solari replaces them); camera bevy
   (0.219,2.576,6.972) looking into the diorama, black
   clear colour; robot "Lights" material emissive
   srgb(0.941,0.714,0.043) x 1e6 (on by default).
   The remote diorama/robot assets are NOT copied: a
   miniature diorama is rebuilt procedurally (island base,
   3 houses with prism roofs, trees, lamp posts, path)
   and the robot from boxes with an emissive chest light,
   at the upstream patrol start. One GLB part per piece.
   Bevy y-up -> bob z-up: (x,y,z)->(x,-z,y): robot scene
   (-2,2.1,0.05) facing +x, camera (0.219,-6.972,2.576).
   Default part format is GLB, not OBJ (AGENTS.md), via
   tools/hb_geometry.ml (hb_geometry); run with cwd = this directory; generated
   .glb parts are gitignored. *)
#use "../../tools/hb_geometry.ml";;

let box name centre size = Hb_geometry.box_scene name centre size 0.

(* Triangular prism roof: ridge along x, base centre
   (cx,cy,cz), footprint (sx,sy), height h. hb_geometry
   extrusion of the (scene y,z) triangle profile, basis-mapped
   to bevy: local X (scene y) -> bevy -Z, local Y (scene z)
   -> bevy +Y, local Z (depth, scene x) -> bevy +X. *)
let write_roof path (cx, cy, cz) (sx, sy) h =
  let hy = sy /. 2. in
  Hb_geometry.geometry "extrusion" path
    (Some (Printf.sprintf
             "profile=triangle2d,a=%s:0,b=%s:0,c=0:%s,half_depth=%s"
             (Hb_geometry.num (-.hy)) (Hb_geometry.num hy)
             (Hb_geometry.num h) (Hb_geometry.num (sx /. 2.))))
    (cx, cz, -.cy)
    (Hb_geometry.basis_arg
       ((0., 0., -1.), (0., 1., 0.), (1., 0., 0.)))

let house prefix x y w d wall_h roof_h =
  box (prefix ^ "_walls.glb") (x, y, wall_h /. 2.) (w, d, wall_h);
  write_roof (prefix ^ "_roof.glb") (x, y, wall_h) (w +. 0.24, d +. 0.24)
    roof_h;
  box (prefix ^ "_door.glb") (x, y -. d /. 2. -. 0.02, 0.32)
    (0.34, 0.06, 0.64);
  box (prefix ^ "_window.glb")
    (x +. w /. 4., y -. d /. 2. -. 0.02, wall_h *. 0.62)
    (0.36, 0.06, 0.36);
  box (prefix ^ "_chimney.glb")
    (x +. w /. 4., y +. 0.1, wall_h +. roof_h *. 0.62)
    (0.22, 0.22, 0.6);
  box (prefix ^ "_window2.glb")
    (x -. w /. 4., y -. d /. 2. -. 0.02, wall_h *. 0.62)
    (0.36, 0.06, 0.36)

let tree prefix x y s =
  box (prefix ^ "_trunk.glb") (x, y, 0.3 *. s) (0.14 *. s, 0.14 *. s, 0.6 *. s);
  Hb_geometry.ellipsoid_scene (prefix ^ "_canopy.glb") (x, y, 0.95 *. s)
    (0.42 *. s, 0.42 *. s, 0.5 *. s) 28 20

let () =
  (* Diorama island + path (patrol rectangle x -2..2.2,
     scene y -2.1..2.1). *)
  box "island.glb" (0., 0., -0.16) (7.4, 5.6, 0.32);
  (* tapered island underside (diorama chunk, softens the
     hard slab edge against the black clear colour) *)
  Hb_geometry.ellipsoid_scene "island_under.glb" (0., 0., -0.62)
    (3.1, 2.2, 0.55) 28 20;
  List.iteri
    (fun i (x, y, r) ->
      Hb_geometry.ellipsoid_scene
        (Printf.sprintf "bush%d.glb" i) (x, y, r *. 0.75)
        (r, r, r *. 0.8) 20 14)
    [ (-3.0, 0.6, 0.26); (-1.35, 0.75, 0.22); (0.95, 0.7, 0.24);
      (2.9, 0.55, 0.27); (-3.15, -0.15, 0.2); (2.35, -0.1, 0.21) ];
  box "path.glb" (0.1, -0.4, 0.015) (5.2, 1.1, 0.03);
  box "plaza.glb" (0.1, 1.15, 0.015) (5.2, 1.0, 0.03);
  house "house_l" (-2.3) 1.55 1.7 1.3 1.05 0.55;
  house "house_c" 0.15 1.75 2.0 1.5 1.3 0.65;
  house "house_r" 2.55 1.5 1.6 1.25 0.95 0.5;
  tree "tree0" (-3.1) (-0.9) 1.1;
  tree "tree1" 3.2 (-1.1) 1.25;
  tree "tree2" (-1.15) 0.55 0.85;
  tree "tree3" 1.55 0.5 0.95;
  (* Lamp posts with emissive globes (GI sources). *)
  List.iteri
    (fun i x ->
      box (Printf.sprintf "lamp%d_post.glb" i) (x, -1.25, 0.55)
        (0.07, 0.07, 1.1);
      Hb_geometry.ellipsoid_scene (Printf.sprintf "lamp%d_globe.glb" i)
        (x, -1.25, 1.22) (0.13, 0.13, 0.13) 24 18)
    [ -1.9; 2.1 ];
  (* Robot at a representative front patrol position
     (patrol start back-left is hidden behind the houses
     in a still frame), facing +x: legs, torso, head,
     visor, arms, emissive chest light. *)
  box "robot_leg_l.glb" (-1.7, -1.72, 0.26) (0.20, 0.16, 0.52);
  box "robot_leg_r.glb" (-1.7, -1.48, 0.26) (0.20, 0.16, 0.52);
  box "robot_torso.glb" (-1.7, -1.6, 0.82) (0.46, 0.62, 0.62);
  box "robot_chest_light.glb" (-1.45, -1.6, 0.88) (0.06, 0.34, 0.22);
  box "robot_head.glb" (-1.7, -1.6, 1.36) (0.44, 0.5, 0.42);
  box "robot_visor.glb" (-1.46, -1.6, 1.40) (0.06, 0.38, 0.16);
  box "robot_arm_l.glb" (-1.7, -2.02, 0.80) (0.16, 0.16, 0.66);
  box "robot_arm_r.glb" (-1.7, -1.18, 0.80) (0.16, 0.16, 0.66);
  print_endline "solari: 48 glb parts written"
