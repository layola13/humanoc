(* Bevy examples/3d/vertex_colors.rs -> GLB parts (hb_geometry)
   + vertex_colors.humanoc (MIT/Apache upstream). Semantics
   copied: Plane3d 5x5 srgb(0.3,0.5,0.3), Cuboid::default()
   (1x1x1) at (0,0.5,0) with ATTRIBUTE_COLOR per vertex
   [(1-r)/2,(1-g)/2,(1-b)/2,1] from local position (r,g,b),
   base material white so vertex colors show unscaled;
   PointLight (4,5,4) shadows on (default 1e6 lm / 998 =
   1002 W, docs/LIGHT_CALIBRATION.md) and Camera3d
   (-2,2.5,5) looking at origin live in the .humanoc below.
   No background= line: pipe_writer's calibrated bevy-default
   gradient world carries ClearColor srgb(43,44,47) +
   GlobalAmbientLight 80 (LIGHT_CALIBRATION default-world
   fix); ground=false (upstream has no ground plane beyond
   the 5x5 plane; bob's default ground washed the frame).
   BLOCKED / approximation: the .humanoc project form and
   bob mat() carry one colour per part, no per-vertex colour
   surface (load() + mat(color=) overrides), so continuous
   vertex-colour interpolation cannot be driven. The cube is
   decomposed into a 10x10x10 grid of sub-cubes, surface
   layer only (488 cells; interior cells are invisible and
   omitted, silhouette/shadow unchanged), each
   matte-coloured by the exact upstream formula sampled at
   its centre: a 10-step-per-axis staircase of the true
   gradient (channel(step) = 0.725 - 0.05*step for local
   centres -0.45+0.1*step), gradient direction and endpoints
   near-exact, interpolation smoothness not faked.
   Bevy y-up -> bob z-up: (x,y,z) -> (x,-z,y). Plane gets
   0.02 thickness so bob sees a closed solid, top at y=0.
   Run: (cd examples/vertex_colors && ocaml gen.ml)
   (GLBs beside itself, gitignored; .humanoc rewritten
   deterministically, Extract in main.rt must match it) *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/texture_png.ml";;

let header = {|
# Bevy examples/3d/vertex_colors.rs (MIT/Apache upstream),
# humanoc form: Plane3d 5x5 srgb(0.3,0.5,0.3), Cuboid 1x1x1
# at (0,0.5,0) with ATTRIBUTE_COLOR
# [(1-r)/2,(1-g)/2,(1-b)/2,1] per vertex from local
# position, white base material (vertex colours are
# multiplied by base colour), PointLight (4,5,4) shadows
# on (default 1e6 lm / 998 = 1002 W, LIGHT_CALIBRATION),
# Camera3d (-2,2.5,5) looking at origin, fov 45 (Bevy
# default). No background= line: pipe_writer calibrated
# bevy-default gradient world (ClearColor srgb(43,44,47) +
# ambient 80); ground=false (no bob default ground).
# Bevy y-up -> bob z-up: (x,y,z)->(x,-z,y) for camera/light
# below; geometry baked into GLB parts by gen.ml.
# BLOCKED / approximation: project form + bob mat() carry
# one colour per part, no per-vertex colour surface, so
# continuous interpolation is not driven. Cube = 10x10x10
# sub-cubes, surface layer only (488 cells, interior
# omitted as invisible), coloured by the exact upstream
# formula at each centre (10-step staircase of the
# gradient; see gen.ml). Shadow maps are bob path
# tracing's own soft shadows (--fast drawn mode
# approximates); zenith/bottom of the gradient world are
# brighter than Bevy's flat clear colour (registered
# residual, LIGHT_CALIBRATION).
# Run (480p, 5 s video):
#   ocaml examples/vertex_colors/gen.ml
#   ocaml tools/humanoc.ml render --project examples/vertex_colors/vertex_colors.humanoc \
#     --out build/examples/vertex_colors --fast --size 854x480 \
#     --frames 150 --fps 30 --render vertex_colors.gif
schema=humanoc-project/1
character_id=9
topology=bevy-vertex-colors/1
params_hash=vertex_colors
rig=none
ground=false
background=0.169,0.173,0.184:1.7
camera=-2,-5,2.5:0,0,0:45
light=point:4,-4,5:1,1,1:1002:0
light=area:-2,-6,4:0,0,0.5:1,1,1:110:6,4
part=plane:plane.glb:matte:0.3,0.5,0.3
part=cube_core:cube_core.glb:matte:1,1,1
|}

let () =
  let oc = open_out "vertex_colors.humanoc" in
  output_string oc (String.sub header 1 (String.length header - 1));
  Hb_geometry.box_bevy "plane.glb" (0., -0.01, 0.) (5., 0.02, 5.)
    (0., 0., 0.);
  Hb_geometry.box_bevy "cube_core.glb" (0., 0.5, 0.) (1., 1., 1.)
    (0., 0., 0.);
  (* line3 redo 2026-12-31: continuous gradient instead of
     the 10-step cell staircase -- six thin face plates,
     each with a generated gradient texture sampling the
     exact upstream vertex-colour formula
     ((1-x)/2,(1-y)/2,(1-z)/2) over that face (the face's
     constant axis fixes one channel). Pixel (u,v) maps
     u: face-local -0.5..0.5, v: +0.5..-0.5 in the two
     varying axes as listed per face; bob uv=true flip is
     compensated by writing rows bottom-first. *)
  let faces =
    [ (* name, centre, size, varying axes (a,b), fixed channel *)
      ("face_px", (0.51, 0.5, 0.), (0.02, 1., 1.), (2, 1));
      ("face_nx", (-0.51, 0.5, 0.), (0.02, 1., 1.), (2, 1));
      ("face_py", (0., 1.01, 0.), (1., 0.02, 1.), (0, 2));
      ("face_ny", (0., -0.01, 0.), (1., 0.02, 1.), (0, 2));
      ("face_pz", (0., 0.5, 0.51), (1., 1., 0.02), (0, 1));
      ("face_nz", (0., 0.5, -0.51), (1., 1., 0.02), (0, 1)) ] in
  List.iter
    (fun (name, centre, size, (ax_a, ax_b)) ->
       Hb_geometry.box_bevy (name ^ ".glb") centre size (0., 0., 0.);
       Printf.fprintf oc "part=%s:%s.glb:matte:1,1,1\n" name name;
       let fixed =
         match name with
         | "face_px" -> (0, 0.25) | "face_nx" -> (0, 0.75)
         | "face_py" -> (1, 0.25) | "face_ny" -> (1, 0.75)
         | "face_pz" -> (2, 0.25) | _ -> (2, 0.75) in
       Texture_png.write_png (name ^ ".png") 128 128
         (fun px py ->
            let a = 0.5 -. float px /. 127.
            and b = -0.5 +. float py /. 127. in
            let ch = Array.make 3 0. in
            ch.(ax_a) <- (1. -. a) /. 2.;
            ch.(ax_b) <- (1. -. b) /. 2.;
            ch.(fst fixed) <- snd fixed;
            (int_of_float (ch.(0) *. 255.),
             int_of_float (ch.(1) *. 255.),
             int_of_float (ch.(2) *. 255.))))
    faces;
  List.iter
    (fun (name, _, _, _) ->
       Printf.fprintf oc
         "texture=%s;file=%s.png;tscale=1;uv=true\n" name name)
    faces;
  close_out oc;
  print_endline "vertex_colors: plane + core + 6 gradient faces"
