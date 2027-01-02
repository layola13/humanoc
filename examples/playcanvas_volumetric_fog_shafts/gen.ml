(* Generator for examples/playcanvas_volumetric_fog_shafts.
   PlayCanvas camera-frame/volumetric-fog-shafts semantic
   copy (engine MIT, c76b6ff; analysis docs/
   PLAYCANVAS_FOG_ANALYSIS.md). Upstream carbon-60 sphere
   asset (CC BY 4.0, Draco GLB) is NOT copied/used: the
   perforated shell is true procedural geometry generated
   here and registered as such (not a proxy stand-in for
   a loadable asset -- bob cannot read Draco, and no
   upstream vertices/textures are reproduced).
   Geometry: spherical shell r=0.90/0.845 (upstream radius
   90 at 1/100 scene scale) with circular holes removed
   from the mesh itself: 12 pentagon-face + 20 hexagon-
   face holes of the truncated icosahedron (C60 cage
   faces) plus 60 small vertex holes, outer+inner skins
   joined by hole rims, so spot/omni light really passes
   through the openings and bob fog forms the shafts.
   Also the omni bulb sphere r=0.03 (upstream scale 6).
   Run: (cd examples/playcanvas_volumetric_fog_shafts &&
   ocaml gen.ml) *)
#use "../../tools/glb.ml";;

let pi = acos (-1.)
let phi = (1. +. sqrt 5.) /. 2.

type v = float * float * float

let norm ((x, y, z) : v) : v =
  let l = sqrt (x *. x +. y *. y +. z *. z) in
  (x /. l, y /. l, z /. l)

let dot ((a, b, c) : v) ((d, e, f) : v) = a *. d +. b *. e +. c *. f
let scale s ((x, y, z) : v) : v = (s *. x, s *. y, s *. z)
let neg ((x, y, z) : v) : v = (-.x, -.y, -.z)

(* rotate hole pattern to the t=2s tumble-ish pose *)
let rot ((x, y, z) : v) : v =
  let a = 0.24 and b = -0.41 in
  let y1 = cos a *. y -. sin a *. z in
  let z1 = sin a *. y +. cos a *. z in
  (cos b *. x +. sin b *. z1, y1, -.sin b *. x +. cos b *. z1)

(* 12 icosahedron vertices = pentagon face centres *)
let pent =
  List.concat_map
    (fun s1 ->
      List.concat_map
        (fun s2 ->
          [ norm (0., s1, s2 *. phi);
            norm (s1, s2 *. phi, 0.);
            norm (s2 *. phi, 0., s1) ])
        [ 1.; -1. ])
    [ 1.; -1. ]
  |> List.sort_uniq compare

(* 20 dodecahedron vertices = hexagon face centres *)
let hex =
  let cube =
    List.concat_map
      (fun a ->
        List.concat_map
          (fun b -> List.map (fun c -> norm (a, b, c)) [ 1.; -1. ])
          [ 1.; -1. ])
      [ 1.; -1. ]
  in
  let rect =
    List.concat_map
      (fun s1 ->
        List.concat_map
          (fun s2 ->
            [ norm (0., s1 /. phi, s2 *. phi);
              norm (s1 /. phi, s2 *. phi, 0.);
              norm (s2 *. phi, 0., s1 /. phi) ])
          [ 1.; -1. ])
      [ 1.; -1. ]
  in
  List.sort_uniq compare (cube @ rect)

(* 60 truncated-icosahedron vertices (even permutations) *)
let verts60 =
  let base =
    List.concat_map
      (fun s1 ->
        List.concat_map
          (fun s2 ->
            List.concat_map
              (fun s3 ->
                [ (0., s1, s2 *. 3. *. phi);
                  (s1, s2 *. (2. +. phi), s3 *. 2. *. phi);
                  (s1 *. phi, s2 *. 2., s3 *. (2. *. phi +. 1.)) ])
              [ 1.; -1. ])
          [ 1.; -1. ])
      [ 1.; -1. ]
  in
  let perms (x, y, z) = [ (x, y, z); (y, z, x); (z, x, y) ] in
  List.sort_uniq compare
    (List.concat_map (fun p -> List.map norm (perms p)) base)

(* holes: (centre direction, cos of angular radius) *)
let holes =
  List.map (fun d -> (rot d, cos 0.20)) pent
  @ List.map (fun d -> (rot d, cos 0.24)) hex
  @ List.map (fun d -> (rot d, cos 0.07)) verts60

let in_hole (d : v) =
  List.exists (fun (c, cosr) -> dot d c > cosr) holes

(* Icosphere shell: subdivided icosahedron (shared
   vertices, no poles), faces whose centre falls inside a
   hole are removed from both skins; boundary edges are
   joined by rims. *)
let shell () =
  let t = phi in
  let base =
    [ (-1., t, 0.); (1., t, 0.); (-1., -.t, 0.); (1., -.t, 0.);
      (0., -1., t); (0., 1., t); (0., -1., -.t); (0., 1., -.t);
      (t, 0., -1.); (t, 0., 1.); (-.t, 0., -1.); (-.t, 0., 1.) ]
    |> List.map norm
  in
  let faces0 =
    [ (0, 11, 5); (0, 5, 1); (0, 1, 7); (0, 7, 10); (0, 10, 11);
      (1, 5, 9); (5, 11, 4); (11, 10, 2); (10, 7, 6); (7, 1, 8);
      (3, 9, 4); (3, 4, 2); (3, 2, 6); (3, 6, 8); (3, 8, 9);
      (4, 9, 5); (2, 4, 11); (6, 2, 10); (8, 6, 7); (9, 8, 1) ]
  in
  let dir_tbl = Hashtbl.create 8192 in
  List.iteri (fun i d -> Hashtbl.replace dir_tbl i d) base;
  let dir_count = ref (List.length base) in
  let faces = ref faces0 in
  for _ = 1 to 6 do
    let cache = Hashtbl.create 8192 in
    let mid a b =
      let k = if a < b then (a, b) else (b, a) in
      try Hashtbl.find cache k
      with Not_found ->
        let (x1, y1, z1) = Hashtbl.find dir_tbl a in
        let (x2, y2, z2) = Hashtbl.find dir_tbl b in
        let d = norm (x1 +. x2, y1 +. y2, z1 +. z2) in
        let idx = !dir_count in
        incr dir_count;
        Hashtbl.replace dir_tbl idx d;
        Hashtbl.replace cache k idx;
        idx
    in
    faces :=
      List.concat_map
        (fun (a, b, c) ->
          let ab = mid a b and bc = mid b c and ca = mid c a in
          [ (a, ab, ca); (b, bc, ab); (c, ca, bc); (ab, bc, ca) ])
        !faces
  done;
  let dirs = Array.init !dir_count (fun i -> Hashtbl.find dir_tbl i) in
  (* thin shell (was 0.855): thick hole tunnels vignetted
     the through-hole beams into blotches; 0.022 wall
     keeps watertight rims and lets stripes separate *)
  let r_out = 0.90 and r_in = 0.878 in
  let verts = ref [] and count = ref 0 in
  let push p n =
    verts := (p, n) :: !verts;
    incr count;
    !count - 1
  in
  let outer = Array.map (fun d -> push (scale r_out d) d) dirs in
  let inner = Array.map (fun d -> push (scale r_in d) (neg d)) dirs in
  let tris = ref [] in
  let edge_count = Hashtbl.create 8192 in
  let add_tri a b c =
    tris := (a, b, c) :: !tris;
    List.iter
      (fun (u, w) ->
        let k = if u < w then (u, w) else (w, u) in
        let n = try Hashtbl.find edge_count k with Not_found -> 0 in
        Hashtbl.replace edge_count k (n + 1))
      [ (a, b); (b, c); (c, a) ]
  in
  let kept = ref [] in
  List.iter
    (fun (a, b, c) ->
      let (x1, y1, z1) = dirs.(a) in
      let (x2, y2, z2) = dirs.(b) in
      let (x3, y3, z3) = dirs.(c) in
      let centre = norm (x1 +. x2 +. x3, y1 +. y2 +. y3, z1 +. z2 +. z3) in
      if not (in_hole centre) then begin
        kept := (a, b, c) :: !kept;
        add_tri outer.(a) outer.(b) outer.(c);
        add_tri inner.(a) inner.(c) inner.(b)
      end)
    !faces;
  let rim = ref 0 in
  List.iter
    (fun (a, b, c) ->
      List.iter
        (fun (u, w) ->
          let k = if outer.(u) < outer.(w) then (outer.(u), outer.(w))
                  else (outer.(w), outer.(u)) in
          if Hashtbl.find edge_count k = 1 then begin
            tris :=
              (outer.(u), inner.(w), outer.(w))
              :: (outer.(u), inner.(u), inner.(w)) :: !tris;
            incr rim
          end)
        [ (a, b); (b, c); (c, a) ])
    !kept;
  let hist = Hashtbl.create 16 in
  let all_edges = Hashtbl.create 8192 in
  List.iter
    (fun (a, b, c) ->
      List.iter
        (fun (u, w) ->
          let k = if u < w then (u, w) else (w, u) in
          let n = try Hashtbl.find all_edges k with Not_found -> 0 in
          Hashtbl.replace all_edges k (n + 1))
        [ (a, b); (b, c); (c, a) ])
    !tris;
  Hashtbl.iter
    (fun _ n ->
      let m = try Hashtbl.find hist n with Not_found -> 0 in
      Hashtbl.replace hist n (m + 1))
    all_edges;
  Hashtbl.iter (fun n m -> Printf.printf "edge_use %d: %d\n" n m) hist;
  Printf.printf
    "shell: holes=%d (pent=%d hex=%d vert=%d) verts=%d tris=%d rim_edges=%d\n"
    (List.length holes) (List.length pent) (List.length hex)
    (List.length verts60) (List.length !verts) (List.length !tris) !rim;
  Glb.write "shell.glb" (List.rev !verts) !tris

let bulb () =
  let nu = 32 and nv = 20 and r = 0.03 in
  let dir i j : v =
    let th = 2. *. pi *. float_of_int i /. float_of_int nu in
    let ph = pi *. float_of_int j /. float_of_int nv in
    (sin ph *. cos th, sin ph *. sin th, cos ph)
  in
  let verts = ref [] in
  for j = 0 to nv do
    for i = 0 to nu - 1 do
      let d = dir i j in
      verts := (scale r d, d) :: !verts
    done
  done;
  let verts = List.rev !verts in
  let idx i j = (j * nu) + (i mod nu) in
  let tris = ref [] in
  for j = 0 to nv - 1 do
    for i = 0 to nu - 1 do
      tris :=
        (idx i j, idx i (j + 1), idx (i + 1) (j + 1))
        :: (idx i j, idx (i + 1) (j + 1), idx (i + 1) j)
        :: !tris
    done
  done;
  Glb.write "bulb.glb" verts !tris

let () =
  shell ();
  bulb ();
  print_endline "playcanvas_volumetric_fog_shafts gen ok"
