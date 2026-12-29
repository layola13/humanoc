(* Bevy examples/3d/light_probe_blending.rs -> GLB parts
   (MIT/Apache upstream, attribution retained). Upstream
   scene: two_rooms.glb (web asset, not in the local refs)
   with two rooms (side 10, centres 11 apart along bevy
   -Z), each with a LightProbe (side 15, falloff 0.5,
   EnvironmentMapLight intensity 500, parallax correction
   half-extent 10/15*0.5+0.01) and gizmo cubes (tan =
   probe bounds, crimson = falloff bounds, cornflower
   blue = parallax bounds, depth_bias -1); a perfectly
   reflective sphere (Sphere::default r=0.5, metallic 1,
   reflectance 1, roughness 0) ping-pongs between the
   room centres; hidden reflective prism Cuboid half
   (2,1,10) at bevy (0,-4,-5.5) toggleable via UI.
   Humanoc form: procedural two-room stand-in (warm room
   1, cool room 2, partition with doorway) rebuilt from
   the constants above -- the asset's exact geometry /
   colours and the probe cubemaps are blocked, registered
   in light_probe_blending.humanoc; room colours here are
   a stand-in so the chrome sphere's live reflection
   shows the warm/cool blend the probes pre-bake.
   Frozen state: sphere at the blend midpoint between the
   rooms (animation blocked), gizmos on (default).
   Bevy y-up -> bob z-up (x,y,z)->(x,-z,y): room 1 centre
   (0,0,0), room 2 centre (0,11,0), sphere (0,5.5,0),
   interior 10-cubes x[-5,5], z[-5,5]. Gizmo frames:
   falloff cube side 15*(1-0.5)=7.5 and parallax cube
   side 15*2*(10/15*0.5+0.01)=10.3 as thin neon edge
   bars; the 15-side probe-bounds frame would pierce both
   rooms and is registered, not drawn.
   Default part format is GLB, not OBJ (AGENTS.md), via
   tools/glb.ml; run with cwd = this directory
   (tools/humanoc.ml does that on every build/render);
   generated .glb parts are gitignored. One connected
   piece per part (bob verify): frame bars are separate
   parts, walls are separate parts. *)
#use "../../tools/glb.ml";;

let pi = acos (-1.)

type vec = float * float * float

let add (a, b, c) (d, e, f) : vec = (a +. d, b +. e, c +. f)
let scale s (a, b, c) : vec = (s *. a, s *. b, s *. c)

(* Accumulating mesh builder: overlapping solids, one part. *)
type mesh = {
  mutable verts : (vec * vec) list;
  mutable faces : (int * int * int) list;
}

let new_mesh () = { verts = []; faces = [] }

let add_solid m verts faces =
  let base = List.length m.verts in
  m.verts <- m.verts @ verts;
  m.faces <-
    m.faces @ List.map (fun (a, b, c) -> (a + base, b + base, c + base)) faces

let write_mesh path m = Glb.write path m.verts m.faces

(* Oriented box: centre, right-handed axes, half extents. *)
let add_box m centre (e1, e2, e3) (a, b, c) =
  let corner sx sy sz =
    add centre
      (add (scale (sx *. a) e1) (add (scale (sy *. b) e2) (scale (sz *. c) e3)))
  in
  let faces_def =
    [ (e3, [ (-1., -1., 1.); (1., -1., 1.); (1., 1., 1.); (-1., 1., 1.) ]);
      (scale (-1.) e3,
       [ (-1., 1., -1.); (1., 1., -1.); (1., -1., -1.); (-1., -1., -1.) ]);
      (e1, [ (1., -1., -1.); (1., 1., -1.); (1., 1., 1.); (1., -1., 1.) ]);
      (scale (-1.) e1,
       [ (-1., 1., -1.); (-1., -1., -1.); (-1., -1., 1.); (-1., 1., 1.) ]);
      (e2, [ (1., 1., -1.); (-1., 1., -1.); (-1., 1., 1.); (1., 1., 1.) ]);
      (scale (-1.) e2,
       [ (-1., -1., -1.); (1., -1., -1.); (1., -1., 1.); (-1., -1., 1.) ]) ]
  in
  let verts =
    List.concat_map
      (fun (n, quad) ->
        List.map (fun (sx, sy, sz) -> (corner sx sy sz, n)) quad)
      faces_def
  in
  let faces =
    List.concat_map
      (fun f ->
        let b = 4 * f in
        [ (b, b + 1, b + 2); (b, b + 2, b + 3) ])
      [ 0; 1; 2; 3; 4; 5 ]
  in
  add_solid m verts faces

let add_aabox m centre (sx, sy, sz) =
  add_box m centre ((1., 0., 0.), (0., 1., 0.), (0., 0., 1.))
    (sx /. 2., sy /. 2., sz /. 2.)

let add_sphere m (cx, cy, cz) r segs rings =
  let verts = ref [] in
  for j = 0 to rings do
    let phi = pi *. float_of_int j /. float_of_int rings in
    for i = 0 to segs - 1 do
      let th = 2. *. pi *. float_of_int i /. float_of_int segs in
      let nx = sin phi *. cos th and ny = sin phi *. sin th
      and nz = cos phi in
      verts :=
        ((cx +. r *. nx, cy +. r *. ny, cz +. r *. nz), (nx, ny, nz))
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
  add_solid m (List.rev !verts) !faces

(* Wireframe cube frame: 12 edge bars, side [s], bar [t],
   each bar its own part [<prefix>_eNN.glb] (one connected
   piece per part, bob verify; a merged frame is
   non-manifold at the corners). *)
let write_frame prefix (cx, cy, cz) s t =
  let h = s /. 2. in
  let bars =
    List.map
      (fun (dy, dz) -> ((cx, cy +. dy, cz +. dz), (s +. t, t, t)))
      [ (-.h, -.h); (h, -.h); (h, h); (-.h, h) ]
    @ List.map
        (fun (dx, dz) -> ((cx +. dx, cy, cz +. dz), (t, s +. t, t)))
        [ (-.h, -.h); (h, -.h); (h, h); (-.h, h) ]
    @ List.map
        (fun (dx, dy) -> ((cx +. dx, cy +. dy, cz), (t, t, s +. t)))
        [ (-.h, -.h); (h, -.h); (h, h); (-.h, h) ]
  in
  List.iteri
    (fun i (centre, size) ->
      let m = new_mesh () in
      add_aabox m centre size;
      write_mesh (Printf.sprintf "%s_e%02d.glb" prefix i) m)
    bars

let wall name centre size =
  let m = new_mesh () in
  add_aabox m centre size;
  write_mesh name m

let () =
  (* Room 1 (warm), centre y=0; room 2 (cool), centre y=11.
     Interior 10-cube, wall thickness 0.2. *)
  List.iter
    (fun (name, centre, size) -> wall name centre size)
    [ ("r1_floor.glb", (0., 0., -5.1), (10.4, 10.4, 0.2));
      ("r1_ceiling.glb", (0., 0., 5.1), (10.4, 10.4, 0.2));
      ("r1_wall_l.glb", (-5.1, 0., 0.), (0.2, 10.4, 10.4));
      ("r1_wall_r.glb", (5.1, 0., 0.), (0.2, 10.4, 10.4));
      ("r1_back.glb", (0., -5.1, 0.), (10.4, 0.2, 10.4));
      ("r2_floor.glb", (0., 11., -5.1), (10.4, 10.4, 0.2));
      ("r2_ceiling.glb", (0., 11., 5.1), (10.4, 10.4, 0.2));
      ("r2_wall_l.glb", (-5.1, 11., 0.), (0.2, 10.4, 10.4));
      ("r2_wall_r.glb", (5.1, 11., 0.), (0.2, 10.4, 10.4));
      ("r2_back.glb", (0., 16.1, 0.), (10.4, 0.2, 10.4));
      (* Partition y in [5,6] with doorway x[-1.5,1.5],
         z[-2,2] the sphere travels through. *)
      ("partition_l.glb", (-3.25, 5.5, 0.), (3.5, 1., 10.4));
      ("partition_r.glb", (3.25, 5.5, 0.), (3.5, 1., 10.4));
      ("partition_bottom.glb", (0., 5.5, -3.5), (3., 1., 3.4));
      ("partition_top.glb", (0., 5.5, 3.5), (3., 1., 3.4)) ];
  let sphere = new_mesh () in
  add_sphere sphere (0., 5.5, 0.) 0.5 48 32;
  write_mesh "probe_sphere.glb" sphere;
  (* Gizmo frames: falloff 7.5 (crimson), parallax 10.3
     (cornflower blue), per room. *)
  write_frame "gizmo_falloff_r1" (0., 0., 0.) 7.5 0.03;
  write_frame "gizmo_falloff_r2" (0., 11., 0.) 7.5 0.03;
  write_frame "gizmo_parallax_r1" (0., 0., 0.) 10.3 0.03;
  write_frame "gizmo_parallax_r2" (0., 11., 0.) 10.3 0.03;
  print_endline "light_probe_blending: 63 glb parts written"
