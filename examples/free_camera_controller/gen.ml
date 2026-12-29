(* Bevy examples/camera/free_camera_controller.rs -> GLB parts
   (MIT/Apache upstream). Semantics copied: Plane3d 10x10 white
   floor (plus its flipped underside at Bevy y=-0.01), Sphere
   r=0.5 BLUE_700 at Bevy (3,1.5,0), wall Cuboid 0.2x4x3 white
   at Bevy (-3,2,0), Cuboid 1x1x1 BLUE_700 at Bevy (-4.2,0.5,0)
   behind the wall, Cuboid 1x1x1 RED_950 at Bevy (3,-2,0)
   rotated Euler YXZEx (pi/4,pi/4,0) under the floor. Lights
   and the FreeCamera live in free_camera_controller.humanoc.
   Bevy y-up -> bob z-up: (x,y,z)->(x,-z,y); geometry below is
   scene Z-up directly (centre/size mapped by the same rule).
   The floor gets 0.02 thickness so bob sees a closed solid
   from above and below, covering the upstream underside copy.
   Default part format is GLB, not OBJ (AGENTS.md), via
   tools/glb.ml; run with cwd = this directory
   (tools/humanoc.ml does that on every build/render);
   generated .glb parts are gitignored and regenerated each run. *)
#use "../../tools/glb.ml";;

let pi = 4.0 *. atan 1.0

(* UV sphere radius [r] at scene centre [c], smooth normals. *)
let write_sphere path (cx, cy, cz) r =
  let nu = 32 and nv = 20 in
  let pt i j =
    let th = 2. *. pi *. float i /. float nu in
    let ph = pi *. float j /. float nv in
    let x = r *. sin ph *. cos th
    and y = r *. sin ph *. sin th
    and z = r *. cos ph in
    ((cx +. x, cy +. y, cz +. z), (x /. r, y /. r, z /. r))
  in
  let verts = ref [] in
  for j = 0 to nv do
    for i = 0 to nu - 1 do verts := !verts @ [ pt i j ] done
  done;
  let idx i j = j * nu + (i mod nu) in
  let tris = ref [] in
  for j = 0 to nv - 1 do
    for i = 0 to nu - 1 do
      let a = idx i j and b = idx (i + 1) j in
      let c = idx (i + 1) (j + 1) and d = idx i (j + 1) in
      tris := (a, d, c) :: (a, c, b) :: !tris
    done
  done;
  Glb.write path !verts !tris

(* Box rotated by Bevy Euler YXZEx (yaw about Y, then pitch
   about X, extrinsic) -- upstream Quat::from_euler(YXZEx,
   pi/4, pi/4, 0) -- built in Bevy coords then mapped to the
   scene frame, flat face normals. *)
let write_rot_box path (cx, cy, cz) (sx, sy, sz) yaw pitch =
  let cyaw = cos yaw and syaw = sin yaw in
  let cpit = cos pitch and spit = sin pitch in
  (* R = Ry(yaw) * Rx(pitch), applied to a Bevy-space vector *)
  let rot (x, y, z) =
    let y1 = y *. cpit -. z *. spit in
    let z1 = y *. spit +. z *. cpit in
    (x *. cyaw +. z1 *. syaw, y1, -.x *. syaw +. z1 *. cyaw)
  in
  let to_scene (x, y, z) = (x, -.z, y) in
  let add (a, b, c) (d, e, f) = (a +. d, b +. e, c +. f) in
  let hx = sx /. 2. and hy = sy /. 2. and hz = sz /. 2. in
  let faces =
    [ ((0., -1., 0.),
       [ (-.hx, -.hy, -.hz); (hx, -.hy, -.hz); (hx, -.hy, hz);
         (-.hx, -.hy, hz) ]);
      ((0., 1., 0.),
       [ (-.hx, hy, -.hz); (-.hx, hy, hz); (hx, hy, hz);
         (hx, hy, -.hz) ]);
      ((0., 0., -1.),
       [ (-.hx, -.hy, -.hz); (-.hx, hy, -.hz); (hx, hy, -.hz);
         (hx, -.hy, -.hz) ]);
      ((0., 0., 1.),
       [ (-.hx, -.hy, hz); (hx, -.hy, hz); (hx, hy, hz);
         (-.hx, hy, hz) ]);
      ((-1., 0., 0.),
       [ (-.hx, -.hy, -.hz); (-.hx, -.hy, hz); (-.hx, hy, hz);
         (-.hx, hy, -.hz) ]);
      ((1., 0., 0.),
       [ (hx, -.hy, -.hz); (hx, hy, -.hz); (hx, hy, hz);
         (hx, -.hy, hz) ]) ]
  in
  let verts =
    List.concat_map
      (fun (n, quad) ->
         List.map
           (fun p ->
              (to_scene (add (cx, cy, cz) (rot p)),
               to_scene (rot n)))
           quad)
      faces
  in
  let tris =
    List.concat_map
      (fun f ->
         let b = 4 * f in
         [ (b, b + 1, b + 2); (b, b + 2, b + 3) ])
      [ 0; 1; 2; 3; 4; 5 ]
  in
  Glb.write path verts tris

let () =
  Glb.write_box "floor.glb" (0., 0., -0.01) (10., 10., 0.02) 0.;
  write_sphere "ball.glb" (3., 0., 1.5) 0.5;
  Glb.write_box "wall.glb" (-3., 0., 2.) (0.2, 3., 4.) 0.;
  Glb.write_box "cube_behind.glb" (-4.2, 0., 0.5) (1., 1., 1.) 0.;
  write_rot_box "cube_under.glb" (3., -2., 0.) (1., 1., 1.)
    (pi /. 4.) (pi /. 4.);
  print_endline "free_camera_controller: 5 glb parts written"
