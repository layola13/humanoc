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
camera=-2,-5,2.5:0,0,0:45
light=point:4,-4,5:1,1,1:1002:0
part=plane:plane.glb:matte:0.3,0.5,0.3
|}

let () =
  let oc = open_out "vertex_colors.humanoc" in
  output_string oc (String.sub header 1 (String.length header - 1));
  Hb_geometry.box_bevy "plane.glb" (0., -0.01, 0.) (5., 0.02, 5.)
    (0., 0., 0.);
  (* 10x10x10 sub-cubes, surface layer only; cell_i_j_k,
     i/j/k = x/y/z step 0..9. Centre local coord
     -0.45+0.1*step, world y offset +0.5. Colour channel
     = (1 - centre) / 2 = 0.725 - 0.05*step, written as
     integer milliunits so main.rt Extract matches exactly:
     channel_milli(step) = 725 - 50*step. *)
  let count = ref 0 in
  for i = 0 to 9 do
    for j = 0 to 9 do
      for k = 0 to 9 do
        let surface =
          i = 0 || i = 9 || j = 0 || j = 9 || k = 0 || k = 9 in
        if surface then begin
          let c s = -0.45 +. 0.1 *. float s in
          let name = Printf.sprintf "cell_%d_%d_%d" i j k in
          Hb_geometry.box_bevy (name ^ ".glb")
            (c i, 0.5 +. c j, c k) (0.1, 0.1, 0.1) (0., 0., 0.);
          let ch s = float (725 - 50 * s) /. 1000. in
          Printf.fprintf oc "part=%s:%s.glb:matte:%.3f,%.3f,%.3f\n"
            name name (ch i) (ch j) (ch k);
          incr count
        end
      done
    done
  done;
  close_out oc;
  Printf.printf "vertex_colors: plane + %d surface cells written\n"
    !count
