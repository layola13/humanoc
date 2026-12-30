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
   Meshes are GLB via hb_geometry (tools/hb_geometry.ml ->
   hb_cli geometry sphere-ico/cuboid; AGENTS.md default),
   regenerated every run, never committed.
   Run: (cd examples/fur && ocaml gen.ml)
   Render (480p, 5 s video):
     ocaml tools/humanoc.ml render --project examples/fur/fur.humanoc \
       --out build/examples/fur --fast --size 854x480 \
       --frames 150 --fps 30 --render fur.gif *)
#use "../../tools/hb_geometry.ml";;


let () =
  let dir = Filename.dirname Sys.argv.(0) in
  Hb_geometry.sphere_ico_scene (dir ^ "/ball_plush.glb")
    (-0.38, 0., 0.2) 0.2 3;
  Hb_geometry.sphere_ico_scene (dir ^ "/ball_long.glb")
    (0.02, 0.26, 0.17) 0.17 3;
  Hb_geometry.sphere_ico_scene (dir ^ "/ball_bare.glb")
    (0.42, -0.03, 0.14) 0.14 3;
  Hb_geometry.box_scene (dir ^ "/carpet.glb")
    (0., 0., -0.03) (1.7, 1.1, 0.06) 0.;
  Printf.printf "fur: 3 balls + carpet slab written\n"
