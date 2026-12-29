(* Generator for examples/fur: bob fur() coat surface through
   the .humanoc fur= part key (pipe_writer chains fur() after
   mat(), spec @materials). Three balls on a carpet slab:
   - ball_plush: plush recipe (length/density/thick/lift/clump
     + color/tip strand colours),
   - ball_long: longer curled coat lying back (lie/curl/jitter),
   - ball_bare: bare fur=ball_bare, bob fur() defaults, strands
     take the skin colour under them,
   - carpet: plain fabric slab (a fur coat over the whole
     slab measured ~23 s/frame at 854x480 in bob CPU fur;
     densities here are tuned so 150 frames finish).
   Meshes are GLB via tools/glb.ml (AGENTS.md default),
   regenerated every run, never committed.
   Run: (cd examples/fur && ocaml gen.ml)
   Render (480p, 5 s video):
     ocaml tools/humanoc.ml render --project examples/fur/fur.humanoc \
       --out build/examples/fur --fast --size 854x480 \
       --frames 150 --fps 30 --render fur.gif *)
#use "../../tools/glb.ml";;

type vec = float * float * float
let add (a, b, c) (d, e, f) : vec = (a +. d, b +. e, c +. f)
let scale s (a, b, c) : vec = (s *. a, s *. b, s *. c)
let norm (a, b, c) =
  let l = sqrt ((a *. a) +. (b *. b) +. (c *. c)) in
  (a /. l, b /. l, c /. l)

(* Icosphere: watertight, smooth normals = direction. *)
let write_ball path centre r subdiv =
  let t = (1. +. sqrt 5.) /. 2. in
  let raw =
    [ (-1., t, 0.); (1., t, 0.); (-1., -.t, 0.); (1., -.t, 0.);
      (0., -1., t); (0., 1., t); (0., -1., -.t); (0., 1., -.t);
      (t, 0., -1.); (t, 0., 1.); (-.t, 0., -1.); (-.t, 0., 1.) ]
  in
  let faces0 =
    [ (0, 11, 5); (0, 5, 1); (0, 1, 7); (0, 7, 10); (0, 10, 11);
      (1, 5, 9); (5, 11, 4); (11, 10, 2); (10, 7, 6); (7, 1, 8);
      (3, 9, 4); (3, 4, 2); (3, 2, 6); (3, 6, 8); (3, 8, 9);
      (4, 9, 5); (2, 4, 11); (6, 2, 10); (8, 6, 7); (9, 8, 1) ]
  in
  let verts = ref (List.map norm raw) in
  let cache = Hashtbl.create 1024 in
  let midpoint i j =
    let key = if i < j then (i, j) else (j, i) in
    match Hashtbl.find_opt cache key with
    | Some k -> k
    | None ->
        let a = List.nth !verts i and b = List.nth !verts j in
        verts := !verts @ [ norm (scale 0.5 (add a b)) ];
        let k = List.length !verts - 1 in
        Hashtbl.add cache key k;
        k
  in
  let rec subdivide faces n =
    if n = 0 then faces
    else
      subdivide
        (List.concat_map
           (fun (a, b, c) ->
             let ab = midpoint a b and bc = midpoint b c
             and ca = midpoint c a in
             [ (a, ab, ca); (b, bc, ab); (c, ca, bc); (ab, bc, ca) ])
           faces)
        (n - 1)
  in
  let faces = subdivide faces0 subdiv in
  let vertices =
    List.map
      (fun d -> (add centre (scale r d), d))
      !verts
  in
  Glb.write path vertices faces

let () =
  let dir = Filename.dirname Sys.argv.(0) in
  write_ball (dir ^ "/ball_plush.glb") (-0.38, 0., 0.2) 0.2 3;
  write_ball (dir ^ "/ball_long.glb") (0.02, 0.26, 0.17) 0.17 3;
  write_ball (dir ^ "/ball_bare.glb") (0.42, -0.03, 0.14) 0.14 3;
  Glb.write_box (dir ^ "/carpet.glb") (0., 0., -0.03) (1.7, 1.1, 0.06) 0.;
  Printf.printf "fur: 3 balls + carpet slab written\n"
