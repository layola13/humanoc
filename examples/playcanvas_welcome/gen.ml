(* Generator for examples/playcanvas_welcome:
   PlayCanvas engine examples/src/examples/demos/welcome
   (MIT, playcanvas/engine c76b6ff) semantic copy. Upstream:
   rounded-box cube (radius 0.22, pivot at bottom) orange
   vertex-colour gradient #ffab45 -> #f06530, clearcoat 0.6,
   glowing double-chevron logo marks sides/back/top, eyes
   with sparkles + rosy cheeks front, dark glossy reflective
   floor #263034, two tall softboxes behind (teal
   (-1.9,1.3,-1.8), warm (2,1.3,-1.5) PlayCanvas y-up), exp2
   fog 0.035 background colour, camera (1.1,1.5,5) fov 34
   -> (0,0.5,0), neutral tonemap, bloom, vignette, planar
   reflection floor, hop/squash/blink program animation,
   drag orbit. 2D UI excluded (user 2026-12-31: 3D only).
   PlayCanvas y-up -> bob z-up: (x,y,z)->(x,-z,y).
   Humanoc: superellipsoid rounded cube (custom mesh),
   extruded chevron prisms (upstream 512px point table),
   ellipsoid eyes/cheeks, oriented softbox glow panels,
   floor slab. BLOCKED/compensation (PLAYCANVAS_EVAL.md):
   hop/squash/blink scale-translation no project channel
   (clip yaw turn real); planar reflection -> traced
   dielectric floor (upstream gloss 0.93 metalness 0,
   roughness 0.07, declared in main.rt); env-atlas ->
   area fill, with the global environment declaration
   (studio envAtlas, skyboxIntensity 0.25) in main.rt ->
   environment=studio:0.25, single source for the
   fast/GPU env pass, never shader-hardcoded; vertex
   gradient -> gradient texture boxed; tonemap/vignette
   -> exposure.
   Run: (cd examples/playcanvas_welcome && ocaml gen.ml) *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/glb.ml";;
#use "../../tools/texture_png.ml";;

let pi = acos (-1.)
let spow x e = if x >= 0. then x ** e else -. ((-.x) ** e)

(* Rounded cube: superellipsoid centre (0,0,0.48), half
   extent 0.5, sunk 0.02 into floor for resting contact. *)
let body () =
  let nu = 64 and nv = 40 and e = 0.38 in
  let pt i j =
    let th = 2. *. pi *. float_of_int i /. float_of_int nu in
    let ph = -.pi /. 2. +. pi *. float_of_int j /. float_of_int nv in
    (0.5 *. spow (cos ph) e *. spow (cos th) e,
     0.5 *. spow (cos ph) e *. spow (sin th) e,
     0.48 +. 0.5 *. spow (sin ph) e)
  in
  let sub (a, b, c) (d, f, g) = (a -. d, b -. f, c -. g) in
  let cross (a, b, c) (d, f, g) =
    (b *. g -. c *. f, c *. d -. a *. g, a *. f -. b *. d) in
  let norm (a, b, c) =
    let l = sqrt (a *. a +. b *. b +. c *. c) in
    if l = 0. then (0., 0., 1.) else (a /. l, b /. l, c /. l) in
  let verts = ref [] in
  for j = 0 to nv do
    for i = 0 to nu - 1 do
      let p = pt i j in
      let n = norm (cross (sub (pt i (min nv (j + 1))) p)
                      (sub (pt ((i + 1) mod nu) j) p)) in
      let (px, py, pz) = p and (nx, ny, nz) = n in
      let n =
        if px *. nx +. py *. ny +. (pz -. 0.48) *. nz < 0.
        then (-.nx, -.ny, -.nz) else n in
      verts := (p, n) :: !verts
    done
  done;
  let verts = List.rev !verts in
  let idx i j = (j * nu) + (i mod nu) in
  let tris = ref [] in
  for j = 0 to nv - 1 do
    for i = 0 to nu - 1 do
      tris := (idx i j, idx (i + 1) j, idx (i + 1) (j + 1))
              :: (idx i j, idx (i + 1) (j + 1), idx i (j + 1))
              :: !tris
    done
  done;
  Glb.write "body.glb" verts !tris

(* Logo mark: upstream chevron table, two chevrons extruded
   0.04. u x v = outward normal. *)
let chevron =
  [ (-76., 127.); (76., 51.); (-76., -25.); (-76., 12.);
    (2., 51.); (-76., 90.) ]

let logo path sign (ox, oy, oz) (ux, uy, uz) (vx, vy, vz) =
  let (nx, ny, nz) =
    (uy *. vz -. uz *. vy, uz *. vx -. ux *. vz,
     ux *. vy -. uy *. vx) in
  let verts = ref [] and tris = ref [] in
  let push p n =
    verts := (p, n) :: !verts; List.length !verts - 1 in
  List.iter
    (fun sign ->
       let pts =
         List.map (fun (x, y) ->
             (sign *. x /. 512., sign *. y /. 512.)) chevron in
       let at (x, y) d =
         (ox +. ux *. x +. vx *. y +. nx *. d,
          oy +. uy *. x +. vy *. y +. ny *. d,
          oz +. uz *. x +. vz *. y +. nz *. d) in
       let front =
         List.map (fun p -> push (at p 0.04) (nx, ny, nz)) pts in
       let f i = List.nth front i in
       List.iter (fun (a, b, c) -> tris := (f a, f b, f c) :: !tris)
         [ (0, 4, 1); (0, 5, 4); (1, 3, 2); (1, 4, 3) ];
       (* back face, reversed, so the prism is watertight *)
       let back =
         List.map
           (fun p -> push (at p 0.) (-.nx, -.ny, -.nz)) pts in
       let bk i = List.nth back i in
       List.iter (fun (a, b, c) -> tris := (bk a, bk c, bk b) :: !tris)
         [ (0, 4, 1); (0, 5, 4); (1, 3, 2); (1, 4, 3) ];
       let n = List.length pts in
       for i = 0 to n - 1 do
         let (x0, y0) = List.nth pts i in
         let (x1, y1) = List.nth pts ((i + 1) mod n) in
         let len = sqrt ((x1 -. x0) ** 2. +. (y1 -. y0) ** 2.) in
         let wu = (y0 -. y1) /. len and wv = (x1 -. x0) /. len in
         let wn = (ux *. wu +. vx *. wv, uy *. wu +. vy *. wv,
                   uz *. wu +. vz *. wv) in
         let a = push (at (x0, y0) 0.) wn in
         let b = push (at (x1, y1) 0.) wn in
         let c = push (at (x1, y1) 0.04) wn in
         let d = push (at (x0, y0) 0.04) wn in
         tris := (a, c, b) :: (a, d, c) :: !tris
       done)
    [ sign ];
  Glb.write path (List.rev !verts) !tris

let () =
  body ();
  List.iter
    (fun (tag, origin, u, v) ->
       logo ("logo_" ^ tag ^ "a.glb") 1. origin u v;
       logo ("logo_" ^ tag ^ "b.glb") (-1.) origin u v)
    [ ("r", (0.495, 0., 0.48), (0., 1., 0.), (0., 0., 1.));
      ("l", (-0.495, 0., 0.48), (0., -1., 0.), (0., 0., 1.));
      ("b", (0., 0.495, 0.48), (-1., 0., 0.), (0., 0., 1.));
      ("t", (0., 0., 0.975), (1., 0., 0.), (0., 1., 0.)) ];
  List.iter
    (fun (side, tag) ->
       Hb_geometry.ellipsoid_scene ("eye_" ^ tag ^ ".glb")
         (side *. 0.17, -0.495, 0.58) (0.06, 0.03, 0.085) 32 24;
       Hb_geometry.ellipsoid_scene ("sparkle_" ^ tag ^ ".glb")
         (side *. 0.17 +. 0.02, -0.522, 0.615)
         (0.0175, 0.008, 0.0175) 24 18;
       Hb_geometry.ellipsoid_scene ("cheek_" ^ tag ^ ".glb")
         (side *. 0.3, -0.49, 0.4) (0.065, 0.012, 0.035) 32 24)
    [ (-1., "l"); (1., "r") ];
  Hb_geometry.box_scene "floor.glb" (0., 0., -0.025)
    (80., 80., 0.05) 0.;
  Hb_geometry.obox_scene "softbox_l.glb" (-2.7, 2., 1.3)
    ((0.59524, 0.80357, 0.), (0., 0., 1.), (0.80357, -0.59524, 0.))
    (0.25, 1., 0.02);
  Hb_geometry.obox_scene "softbox_r.glb" (2.8, 1.7, 1.3)
    ((0.51899, -0.85479, 0.), (0., 0., 1.), (-0.85479, -0.51899, 0.))
    (0.25, 1., 0.02);
  (* gradient picture: row 0 = top (#f06530) *)
  Texture_png.write_png "gradient.png" 16 256 (fun _ row ->
      let t = 1. -. float_of_int row /. 255. in
      let lerp a b = int_of_float (a +. (b -. a) *. t +. 0.5) in
      (lerp 255. 240., lerp 171. 101., lerp 69. 48.));
  print_endline "playcanvas_welcome: parts + gradient.png ready"
