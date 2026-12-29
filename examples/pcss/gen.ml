(* Bevy examples/3d/pcss.rs -> GLB parts (MIT/Apache
   upstream, attribution retained). Default state:
   PalmTree scene (models/PalmTree/PalmTree.gltf, local
   refs read for node / material truth), directional
   light, soft shadows on, Gaussian shadow filtering.
   Asset truth used: trunk baseColor (0.618,0.264,0.114),
   leaves (0.211,0.800,0.149), landscape sand
   (1,0.967,0.568), water plane with StylizedWater
   texture, 7 fronds (Grid leaves) with crowns at bevy
   y~3.37, trunk node at bevy (0.759,1.817,-0.702).
   Humanoc form: procedural palm (curved trunk segments,
   7 drooping frond ribbons, coconuts), sand island and
   water plane. Bevy y-up -> bob z-up (x,y,z)->(x,-z,y):
   crown at scene (0,0.55,3.35), trunk base (0.9,0.8,0).
   PCSS itself (shadow-map percentage-closer filtering,
   soft_shadow_size / light radius 10, depth biases,
   Gaussian vs Temporal) is blocked / approximated by
   bob path-traced soft penumbrae, registered in
   pcss.humanoc; the alternate contact-hardening scene
   and point/spot light states are registered there too.
   Default part format is GLB, not OBJ (AGENTS.md), via
   tools/glb.ml; run with cwd = this directory
   (tools/humanoc.ml does that on every build/render);
   generated .glb parts are gitignored. One connected
   piece per part (bob verify). *)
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
  (* Water plane (asset Landscape_plane, texture blocked)
     and sand island (asset Landscape heightfield,
     flattened stand-in). *)
  let water = new_mesh () in
  add_aabox water (0., 8., -0.32) (140., 140., 0.1);
  write_mesh "water.glb" water;
  let sand = new_mesh () in
  add_aabox sand (0., 4., -0.25) (34., 34., 0.5);
  write_mesh "sand.glb" sand;
  (* Curved trunk: one tapered tube surface along the
     centreline (rings + caps, watertight genus 0;
     overlapping cylinder segments are non-manifold and
     fail bob verify). *)
  let trunk = new_mesh () in
  let pts =
    [ ((0.9, 0.8, -0.1), 0.17); ((0.85, 0.78, 0.7), 0.16);
      ((0.72, 0.72, 1.5), 0.15); ((0.52, 0.66, 2.3), 0.14);
      ((0.28, 0.60, 3.0), 0.125); ((0.05, 0.55, 3.4), 0.11) ]
  in
  let segs = 14 in
  let ring (centre, r) tangent =
    let u = norm (cross (0., 1., 0.) tangent) in
    let v = cross tangent u in
    List.init segs (fun i ->
        let th = 2. *. pi *. float_of_int i /. float_of_int segs in
        let n = add (scale (cos th) u) (scale (sin th) v) in
        (add centre (scale r n), n))
  in
  let tangents =
    let arr = Array.of_list (List.map fst pts) in
    List.mapi
      (fun i _ ->
        let a = arr.(max 0 (i - 1)) and b = arr.(min (Array.length arr - 1) (i + 1)) in
        norm (sub b a))
      pts
  in
  let verts =
    List.concat (List.map2 ring pts tangents)
    @ [ (fst (List.hd pts), scale (-1.) (List.hd tangents));
        (fst (List.hd (List.rev pts)), List.hd (List.rev tangents)) ]
  in
  let nrings = List.length pts in
  let faces = ref [] in
  for k = 0 to nrings - 2 do
    for i = 0 to segs - 1 do
      let j = (i + 1) mod segs in
      let a = (k * segs) + i and b = (k * segs) + j in
      let c = ((k + 1) * segs) + j and d = ((k + 1) * segs) + i in
      faces := (a, b, c) :: (a, c, d) :: !faces
    done
  done;
  for i = 0 to segs - 1 do
    let j = (i + 1) mod segs in
    let last = (nrings - 1) * segs in
    faces :=
      (nrings * segs, j, i)
      :: ((nrings * segs) + 1, last + i, last + j)
      :: !faces
  done;
  add_solid trunk verts !faces;
  write_mesh "trunk.glb" trunk;
  (* Coconuts at the crown, each its own part. *)
  List.iteri
    (fun i c ->
      let m = new_mesh () in
      add_sphere m c 0.15 20 14;
      write_mesh (Printf.sprintf "coconut%d.glb" i) m)
    [ (0.12, 0.42, 3.28); (-0.14, 0.62, 3.30); (0.02, 0.72, 3.22) ];
  (* 7 fronds: one drooping ribbon solid each (stations
     along an arc, rectangular cross-section, length ~2.4
     = asset Grid leaf extent, width tapering 0.36 ->
     0.10, thickness 0.024; watertight, one piece). *)
  for k = 0 to 6 do
    let az = (2. *. pi *. float_of_int k /. 7.) +. 0.35 in
    let dir = (cos az, sin az, 0.) in
    let side = (-.sin az, cos az, 0.) in
    let n = 8 in
    let station i =
      let t = float_of_int i /. float_of_int n in
      let along = 2.4 *. t in
      let height = 3.42 +. (1.15 *. t) -. (1.75 *. t *. t) in
      let centre =
        add (0.05, 0.55, 0.) (add (scale along dir) (0., 0., height))
      in
      let dz = 1.15 -. (3.5 *. t) in
      let tangent = norm (add (scale 2.4 dir) (0., 0., dz)) in
      let normal = norm (cross side tangent) in
      let hw = (0.52 -. (0.38 *. t)) /. 2. in
      let ht = 0.012 in
      List.map
        (fun (ss, sn) ->
          ( add centre (add (scale (ss *. hw) side) (scale (sn *. ht) normal)),
            norm (add (scale ss side) (scale sn normal)) ))
        [ (1., 1.); (-1., 1.); (-1., -1.); (1., -1.) ]
    in
    let verts = List.concat (List.init (n + 1) station) in
    let faces = ref [] in
    for i = 0 to n - 1 do
      for e = 0 to 3 do
        let e2 = (e + 1) mod 4 in
        let a = (4 * i) + e and b = (4 * i) + e2 in
        let a' = (4 * (i + 1)) + e and b' = (4 * (i + 1)) + e2 in
        faces := (a, a', b') :: (a, b', b) :: !faces
      done
    done;
    faces := (0, 1, 2) :: (0, 2, 3) :: !faces;
    let l = 4 * n in
    faces := (l, l + 2, l + 1) :: (l, l + 3, l + 2) :: !faces;
    let frond = new_mesh () in
    add_solid frond verts !faces;
    write_mesh (Printf.sprintf "frond%d.glb" k) frond
  done;
  print_endline "pcss: 13 glb parts written"
