(* Bevy examples/3d/rotate_environment_map.rs -> GLB
   parts (MIT/Apache upstream, attribution retained).
   Semantics copied: gold sphere Sphere r=1 scaled 1.25
   at origin (clearcoat 1, clearcoat roughness 0.3,
   metallic 0.9, roughness 0.1, base GOLD, scratched-gold
   normal texture); pisa skybox + EnvironmentMapLight
   (diffuse+specular ktx2, skybox brightness 5000, env
   intensity 2000) both rotating Quat::from_rotation_y
   (0.2*t); camera bevy (0,0,10) fov 27, Hdr, AcesFitted.
   Humanoc form: gold-preset sphere, pale backdrop
   sphere r=30 and abstract neon environment panels
   (windows / arches / ceiling) around it, so the sphere
   reflects a structured environment like the pisa map;
   panels are a stand-in, not the pisa photo. Frozen at
   t=0 (rotation angle 0); the rotation itself is
   blocked, registered in rotate_environment_map.humanoc.
   Bevy y-up -> bob z-up (x,y,z)->(x,-z,y): camera at
   scene (0,-10,0), panels behind the sphere at +y and
   behind the camera at -y (for front reflections).
   Default part format is GLB, not OBJ (AGENTS.md), via
   tools/hb_geometry.ml (hb_geometry); run with cwd = this directory
   (tools/humanoc.ml does that on every build/render);
   generated .glb parts are gitignored. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/glb.ml";;

(* Flat-normal box: hb_cli cuboid smooths normals across
   edges, which puts a diagonal shading split on large
   facade panels; write our own closed box instead. *)
let flat_box name (cx, cy, cz) (sx, sy, sz) =
  let x0 = cx -. sx /. 2. and x1 = cx +. sx /. 2. in
  let y0 = cy -. sy /. 2. and y1 = cy +. sy /. 2. in
  let z0 = cz -. sz /. 2. and z1 = cz +. sz /. 2. in
  let faces =
    [ ((0., -1., 0.), [ (x0, y0, z0); (x1, y0, z0); (x1, y0, z1); (x0, y0, z1) ]);
      ((0., 1., 0.), [ (x1, y1, z0); (x0, y1, z0); (x0, y1, z1); (x1, y1, z1) ]);
      ((-1., 0., 0.), [ (x0, y1, z0); (x0, y0, z0); (x0, y0, z1); (x0, y1, z1) ]);
      ((1., 0., 0.), [ (x1, y0, z0); (x1, y1, z0); (x1, y1, z1); (x1, y0, z1) ]);
      ((0., 0., -1.), [ (x0, y1, z0); (x1, y1, z0); (x1, y0, z0); (x0, y0, z0) ]);
      ((0., 0., 1.), [ (x0, y0, z1); (x1, y0, z1); (x1, y1, z1); (x0, y1, z1) ]) ]
  in
  let verts = ref [] and tris = ref [] and next = ref 0 in
  List.iter
    (fun (n, quad) ->
      verts := !verts @ List.map (fun p -> (p, n)) quad;
      tris := (!next, !next + 1, !next + 2)
              :: (!next, !next + 2, !next + 3) :: !tris;
      next := !next + 4)
    faces;
  Glb.write name !verts !tris
(* Arch-shaped inset: rectangle + semicircular top, prism
   extruded in y. Centre (cx, cz), width 1.5, total height
   2.95 (straight sides 2.2 + arch radius 0.75). *)
let arch_prism name cx cz =
  let hw = 0.75 and bottom = cz -. 1.475 in
  let spring = bottom +. 2.2 in
  let arc =
    List.init 9 (fun i ->
      let a = Float.pi *. float_of_int i /. 8. in
      (cx +. (hw *. cos a), spring +. (hw *. sin a))) in
  let pts =
    (cx -. hw, bottom) :: (cx +. hw, bottom) :: arc in
  let m = List.length pts in
  let verts = ref [] and tris = ref [] in
  List.iter
    (fun y ->
      let n = if y < 13.8 then (0., -1., 0.) else (0., 1., 0.) in
      verts := !verts @ List.map (fun (x, z) -> ((x, y, z), n)) pts)
    [ 13.7; 13.9 ];
  for i = 1 to m - 2 do
    tris := (0, i, i + 1) :: !tris;
    tris := (m, m + i + 1, m + i) :: !tris
  done;
  for i = 0 to m - 1 do
    let j = (i + 1) mod m in
    tris := (i, m + i, m + j) :: !tris;
    tris := (i, m + j, j) :: !tris
  done;
  Glb.write name !verts !tris

(* Gold sphere + backdrop sphere; pisa courtyard facade behind
   the sphere, front panels behind the camera for reflections.
   Each panel is its own part. *)
let () =
  Hb_geometry.sphere_scene "gold_sphere.glb" (0., 0., 0.) 1.25 56 40;
  Hb_geometry.sphere_scene "backdrop.glb" (0., 0., 0.) 30. 40 28;
  (* Pisa courtyard facade (2026-12-30 P1 redo): stone wall
     filling the frame, 6x3 dark arch insets, sky strip above,
     plaza strip below; front panels behind the camera keep
     structured reflection in the gold sphere. *)
  for trow = 0 to 5 do
    for tcol = 0 to 12 do
      flat_box
        (Printf.sprintf "facade_%d_%d.glb" trow tcol)
        (-12. +. (2. *. float_of_int tcol), 14.,
         -4.58 +. (1.83 *. float_of_int trow))
        (2., 0.2, 1.83)
    done
  done;
  flat_box "sky_strip.glb" (0., 13.9, 7.5) (40., 0.2, 5.4);
  flat_box "plaza_strip.glb" (0., 13.8, -6.) (40., 0.2, 4.8);
  for row = 0 to 2 do
    for col = 0 to 5 do
      let x = -10. +. (4. *. float_of_int col) in
      let z = -2.4 +. (3.3 *. float_of_int row) in
      arch_prism (Printf.sprintf "arch_%d%d.glb" row col) x z
    done
  done;
  for frow = 0 to 3 do
    for fcol = 0 to 6 do
      flat_box
        (Printf.sprintf "front_%d_%d.glb" frow fcol)
        (-9. +. (3. *. float_of_int fcol), -13.,
         -4.5 +. (3. *. float_of_int frow))
        (3., 0.2, 3.)
    done
  done;
  List.iter
    (fun (name, centre, size) ->
      Hb_geometry.box_scene name centre size 0.)
    [ ("env_front_l.glb", (-5., -11., 2.), (2.4, 0.2, 7.));
      ("env_front_r.glb", (5., -11., 2.), (2.4, 0.2, 7.));
      ("env_front_top.glb", (0., -11., 6.), (7., 0.2, 2.2)) ];
  print_endline "rotate_environment_map: glb parts written"
