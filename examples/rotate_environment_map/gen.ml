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
   tools/glb.ml; run with cwd = this directory
   (tools/humanoc.ml does that on every build/render);
   generated .glb parts are gitignored. *)
#use "../../tools/glb.ml";;
let pi = acos (-1.)

type vec = float * float * float

let add (a, b, c) (d, e, f) : vec = (a +. d, b +. e, c +. f)
let sub (a, b, c) (d, e, f) : vec = (a -. d, b -. e, c -. f)
let scale s (a, b, c) : vec = (s *. a, s *. b, s *. c)
let dot (a, b, c) (d, e, f) = (a *. d) +. (b *. e) +. (c *. f)

let cross (a, b, c) (d, e, f) : vec =
  ((b *. f) -. (c *. e), (c *. d) -. (a *. f), (a *. e) -. (b *. d))

let norm v =
  let l = sqrt (dot v v) in
  if l = 0. then failwith "mixed_lighting gen: zero vector" else scale (1. /. l) v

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

(* Capped cylinder from [p] to [q], radius [r]. *)
let add_cylinder m p q r segs =
  let axis = norm (sub q p) in
  let helper = if abs_float (dot axis (0., 0., 1.)) < 0.9 then (0., 0., 1.) else (1., 0., 0.) in
  let u = norm (cross helper axis) in
  let v = cross axis u in
  let ring centre =
    List.init segs (fun i ->
        let th = 2. *. pi *. float_of_int i /. float_of_int segs in
        let n = add (scale (cos th) u) (scale (sin th) v) in
        (add centre (scale r n), n))
  in
  let verts =
    ring p @ ring q
    @ [ (p, scale (-1.) axis); (q, axis) ]
  in
  let faces = ref [] in
  for i = 0 to segs - 1 do
    let j = (i + 1) mod segs in
    faces :=
      (i, j, segs + j) :: (i, segs + j, segs + i)
      :: (2 * segs, j, i) :: ((2 * segs) + 1, segs + i, segs + j)
      :: !faces
  done;
  add_solid m verts !faces


let () =
  let sphere = new_mesh () in
  add_sphere sphere (0., 0., 0.) 1.25 56 40;
  write_mesh "gold_sphere.glb" sphere;
  let backdrop = new_mesh () in
  add_sphere backdrop (0., 0., 0.) 30. 40 28;
  write_mesh "backdrop.glb" backdrop;
  (* Environment panels: tall bright windows behind the
     sphere, side arches, ceiling strip, and panels
     behind the camera so the gold front reflects
     structure too. Each panel is its own part. *)
  List.iter
    (fun (name, centre, size) ->
      let m = new_mesh () in
      add_aabox m centre size;
      write_mesh name m)
    [ ("env_window_l.glb", (-6., 9., 1.), (2.6, 0.2, 8.));
      ("env_window_c.glb", (0., 10., 2.), (3.2, 0.2, 9.));
      ("env_window_r.glb", (6., 9., 1.), (2.6, 0.2, 8.));
      ("env_arch_l.glb", (-9., 0., 0.), (0.2, 5., 6.));
      ("env_arch_r.glb", (9., 0., 0.), (0.2, 5., 6.));
      ("env_ceiling.glb", (0., 2., 8.), (9., 7., 0.2));
      ("env_front_l.glb", (-5., -11., 2.), (2.4, 0.2, 7.));
      ("env_front_r.glb", (5., -11., 2.), (2.4, 0.2, 7.));
      ("env_front_top.glb", (0., -11., 6.), (7., 0.2, 2.2)) ];
  print_endline "rotate_environment_map: 11 glb parts written"
