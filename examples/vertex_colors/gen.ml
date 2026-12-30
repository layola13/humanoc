(* Bevy examples/3d/vertex_colors.rs -> GLB parts (hb_geometry) (MIT/Apache
   upstream). Semantics copied: Plane3d 5x5 srgb(0.3,0.5,0.3),
   Cuboid::default() (1x1x1) at (0,0.5,0) with ATTRIBUTE_COLOR
   per vertex [(1-r)/2,(1-g)/2,(1-b)/2,1] from local position
   (r,g,b), base material white so vertex colors show unscaled;
   PointLight (4,5,4) shadows on and Camera3d (-2,2.5,5) looking
   at origin live in vertex_colors.humanoc.
   BLOCKED / approximation: the .humanoc project form and bob
   mat() carry one colour per part, no per-vertex colour surface
   (load() + mat(color=) overrides), so continuous vertex-colour
   interpolation cannot be driven. The cube is decomposed into
   4x4x4 sub-cubes, each matte-coloured by the exact upstream
   formula sampled at its centre: a 4-step-per-axis staircase of
   the true gradient (channel values 0.6875/0.5625/0.4375/0.3125
   for local centres -0.375/-0.125/0.125/0.375), silhouette and
   gradient direction exact, interpolation smoothness not faked.
   Bevy y-up -> bob z-up: (x,y,z) -> (x,-z,y). Plane gets 0.02
   thickness so bob sees a closed solid, top at y=0.
   Run: ocaml examples/vertex_colors/gen.ml (GLBs beside itself, gitignored) *)
#use "../../tools/hb_geometry.ml";;

(* Bevy-frame cuboid presets for hb_geometry. *)
let () =
  Hb_geometry.box_bevy "plane.glb" (0., -0.01, 0.) (5., 0.02, 5.)
    (0., 0., 0.);
  (* 4x4x4 sub-cubes; cell_i_j_k, i/j/k = x/y/z step 0..3.
     Centre local coord -0.375+0.25*step, world y offset +0.5.
     Colour per cell lives in main.rt / vertex_colors.humanoc:
     channel(step) = (1 - (-0.375+0.25*step)) / 2. *)
  for i = 0 to 3 do
    for j = 0 to 3 do
      for k = 0 to 3 do
        let c s = -0.375 +. 0.25 *. float s in
        Hb_geometry.box_bevy
          (Printf.sprintf "cell_%d_%d_%d.glb" i j k)
          (c i, 0.5 +. c j, c k) (0.25, 0.25, 0.25) (0., 0., 0.)
      done
    done
  done;
  print_endline "vertex_colors: 65 glb parts written"
