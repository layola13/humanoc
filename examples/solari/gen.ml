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
   tools/glb.ml; run with cwd = this directory; generated
   .glb parts are gitignored. *)
#use "../../tools/glb.ml";;

let pi = acos (-1.)
let box name centre size = Glb.write_box name centre size 0.

let write_ellipsoid path (cx, cy, cz) (rx, ry, rz) segs rings =
  let verts = ref [] in
  for j = 0 to rings do
    let phi = pi *. float_of_int j /. float_of_int rings in
    for i = 0 to segs - 1 do
      let th = 2. *. pi *. float_of_int i /. float_of_int segs in
      let nx = sin phi *. cos th and ny = sin phi *. sin th
      and nz = cos phi in
      let gx = nx /. rx and gy = ny /. ry and gz = nz /. rz in
      let gl = sqrt (gx *. gx +. gy *. gy +. gz *. gz) in
      verts :=
        ( (cx +. rx *. nx, cy +. ry *. ny, cz +. rz *. nz),
          (gx /. gl, gy /. gl, gz /. gl) )
        :: !verts
    done
  done;
  let idx i j = (j * segs) + (i mod segs) in
  let faces = ref [] in
  for j = 0 to rings - 1 do
    for i = 0 to segs - 1 do
      let a = idx i j and b = idx i (j + 1) in
      let c = idx (i + 1) (j + 1) and d = idx (i + 1) j in
      faces := (a, b, c) :: (a, c, d) :: !faces
    done
  done;
  Glb.write path (List.rev !verts) !faces

(* Triangular prism roof: ridge along x, base centre
   (cx,cy,cz), footprint (sx,sy), height h. Flat normals. *)
let write_roof path (cx, cy, cz) (sx, sy) h =
  let hx = sx /. 2. and hy = sy /. 2. in
  let a = (cx -. hx, cy -. hy, cz) and b = (cx +. hx, cy -. hy, cz) in
  let c = (cx +. hx, cy +. hy, cz) and d = (cx -. hx, cy +. hy, cz) in
  let e = (cx -. hx, cy, cz +. h) and f = (cx +. hx, cy, cz +. h) in
  let slope = sqrt (hy *. hy +. h *. h) in
  let n_front = (0., -.h /. slope, hy /. slope) in
  let n_back = (0., h /. slope, hy /. slope) in
  let verts =
    [ (a, n_front); (b, n_front); (f, n_front); (e, n_front);
      (c, n_back); (d, n_back); (e, n_back); (f, n_back);
      (d, (-1., 0., 0.)); (a, (-1., 0., 0.)); (e, (-1., 0., 0.));
      (b, (1., 0., 0.)); (c, (1., 0., 0.)); (f, (1., 0., 0.));
      (a, (0., 0., -1.)); (d, (0., 0., -1.)); (c, (0., 0., -1.));
      (b, (0., 0., -1.)) ]
  in
  let faces =
    [ (0, 1, 2); (0, 2, 3); (4, 5, 6); (4, 6, 7); (8, 9, 10);
      (11, 12, 13); (14, 15, 16); (14, 16, 17) ]
  in
  Glb.write path verts faces

let house prefix x y w d wall_h roof_h =
  box (prefix ^ "_walls.glb") (x, y, wall_h /. 2.) (w, d, wall_h);
  write_roof (prefix ^ "_roof.glb") (x, y, wall_h) (w +. 0.24, d +. 0.24)
    roof_h;
  box (prefix ^ "_door.glb") (x, y -. d /. 2. -. 0.02, 0.32)
    (0.34, 0.06, 0.64);
  box (prefix ^ "_window.glb")
    (x +. w /. 4., y -. d /. 2. -. 0.02, wall_h *. 0.62)
    (0.36, 0.06, 0.36)

let tree prefix x y s =
  box (prefix ^ "_trunk.glb") (x, y, 0.3 *. s) (0.14 *. s, 0.14 *. s, 0.6 *. s);
  write_ellipsoid (prefix ^ "_canopy.glb") (x, y, 0.95 *. s)
    (0.42 *. s, 0.42 *. s, 0.5 *. s) 28 20

let () =
  (* Diorama island + path (patrol rectangle x -2..2.2,
     scene y -2.1..2.1). *)
  box "island.glb" (0., 0., -0.16) (7.4, 5.6, 0.32);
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
      write_ellipsoid (Printf.sprintf "lamp%d_globe.glb" i)
        (x, -1.25, 1.22) (0.13, 0.13, 0.13) 24 18)
    [ -1.9; 2.1 ];
  (* Robot at patrol start, facing +x: legs, torso, head,
     visor, arms, emissive chest light. *)
  box "robot_leg_l.glb" (-2.0, 1.98, 0.26) (0.20, 0.16, 0.52);
  box "robot_leg_r.glb" (-2.0, 2.22, 0.26) (0.20, 0.16, 0.52);
  box "robot_torso.glb" (-2.0, 2.1, 0.82) (0.46, 0.62, 0.62);
  box "robot_chest_light.glb" (-1.75, 2.1, 0.88) (0.06, 0.34, 0.22);
  box "robot_head.glb" (-2.0, 2.1, 1.36) (0.44, 0.5, 0.42);
  box "robot_visor.glb" (-1.76, 2.1, 1.40) (0.06, 0.38, 0.16);
  box "robot_arm_l.glb" (-2.0, 1.68, 0.80) (0.16, 0.16, 0.66);
  box "robot_arm_r.glb" (-2.0, 2.52, 0.80) (0.16, 0.16, 0.66);
  print_endline "solari: 35 glb parts written"
