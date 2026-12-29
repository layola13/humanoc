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
   part per tile); FlightHelmet asset NOT copied, rebuilt
   as shell + visor ellipsoids. Panels are thin boxes
   (bob verify needs watertight pieces); panel pitch is
   dropped, yaw kept as scene-Z rotation (sign flips under
   the frame change). Bevy y-up -> bob z-up: (x,y,z)->
   (x,-z,y). Default part format is GLB, not OBJ
   (AGENTS.md), via tools/glb.ml; run with cwd = this
   directory; generated .glb parts are gitignored. *)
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
  (* Mirrors: yaw about bevy Y = -yaw about scene Z. *)
  Glb.write_box "mirror_panel.glb" (2.4, 3., 1.7) (4., 0.08, 3.)
    (-0.22 *. 180. /. pi);
  Glb.write_box "mirror_nested_l.glb" (-5.2, 3.5, 2.) (2.6, 0.08, 3.8)
    (-1.04 *. 180. /. pi);
  Glb.write_box "mirror_nested_r.glb" (-1.8, 3.5, 2.) (2.6, 0.08, 3.8)
    (1.04 *. 180. /. pi);
  write_ellipsoid "test_sphere.glb" (0., -3.6, 0.9) (0.8, 0.8, 0.8) 48 32;
  box "cube_red.glb" (3.5, -3.1, 1.5) (0.6, 0.6, 0.6);
  box "cube_yellow.glb" (-3.5, 4., 2.) (0.36, 0.36, 0.36);
  (* FlightHelmet stand-in at scene (4.8,1.6,0). *)
  write_ellipsoid "helmet_shell.glb" (4.8, 1.6, 1.05)
    (0.95, 1.05, 1.05) 40 28;
  write_ellipsoid "helmet_visor.glb" (4.8, 0.72, 1.15)
    (0.72, 0.42, 0.62) 36 24;
  box "helmet_base.glb" (4.8, 1.6, 0.12) (1.5, 1.7, 0.24);
  print_endline "solari_reflections: 57 glb parts written"
