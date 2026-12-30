(* Generator for examples/blur: Bevy examples/3d/blur.rs
   semantic copy (MIT/Apache-2.0 bevy). Upstream is a UI blur
   playground: a centred BlurRegion node (75% x 75%, radius
   36, 12px border srgba(0.85,0.92,1,0.45)) blurs the 3D
   scene behind it with a selectable algorithm -- Gaussian
   (default, circle_of_confusion 100, sigma_multiplier 0.25),
   BoxBlur (kernel 8, spacing 2), DualKawase (mips 3, offset
   1.5), Bokeh (radius 24) -- via BlurRegionCamera on an Hdr
   TonyMcMapface camera (0,5.5,14)->(0,1.5,0). Scene: 60x60
   dark ground srgb(0.08,0.09,0.11), DirectionalLight 12000,
   GlobalAmbientLight 80, 6 spinning coloured shapes
   (capsule SEA_GREEN, cube ORANGE_RED, sphere AQUAMARINE,
   torus ROYAL_BLUE, cube DEEP_PINK, sphere GOLD), 3 orbiting
   emissive point lights (ORANGE_RED r6, LIGHT_SKY_BLUE r9,
   SEA_GREEN r4 around (0,3,-2), intensity 400000) and 10
   emissive fairy-light spheres. Bevy Y-up (x,y,z) ->
   humanoc Z-up (x,-z,y); shapes/lights at t=0 (orbit phase
   kept, spin identity).
   Blocked / approximated (static rig=none project):
   - The blur itself: bob/project form has no UI layer, no
     BlurRegion/BlurRegionCamera and no Gaussian/box/Kawase/
     bokeh post pass -- all four algorithms blocked, not
     faked. The 75% region is shown as a frosted glass panel
     (bob glass preset, real refraction) with the upstream
     pale border frame, centred in front of the scene.
   - Feathers control panel (algorithm radios + parameter
     sliders), spin/orbit animation, Hdr/TonyMcMapface:
     interactive/animation/post, blocked/excluded.
   - Capsule3d default (r=0.5, length 1) and Torus(0.8,1.6)
     rebuilt procedurally; emissive x40/x60 -> neon preset
     + point lights; ambient 80 -> weak frontal area light.
   Run: (cd examples/blur && ocaml gen.ml)
   Geometry via hb_geometry (tools/hb_geometry.ml glue). *)
#use "../../tools/hb_geometry.ml";;

let dir = Filename.dirname Sys.argv.(0)
let path name = Filename.concat dir name

let () =
  Hb_geometry.box_scene (path "ground.glb") (0., 6., -0.05)
    (60., 60., 0.1) 0.;
  (* shapes: bevy (x,y,z) -> humanoc (x,-z,y); capsule axis
     scene Z and torus ring scene XZ are the bevy defaults
     (capsule axis +Y, torus ring XY) under to_bevy *)
  Hb_geometry.geometry "capsule" (path "capsule.glb")
    (Some "radius=0.5,half_length=0.5,longitudes=36,latitudes=20")
    (Hb_geometry.to_bevy (-2.2, -5.5, 1.4)) [];
  Hb_geometry.box_scene (path "cube_orange.glb") (-4.5, 0., 1.5)
    (2., 2., 2.) 0.;
  Hb_geometry.sphere_scene (path "sphere_aqua.glb") (0., 1.5, 1.8)
    1.35 48 32;
  Hb_geometry.geometry "torus" (path "torus.glb")
    (Some "minor_radius=0.8,major_radius=1.6,major_resolution=56,minor_resolution=28")
    (Hb_geometry.to_bevy (4.5, -0.75, 2.0)) [];
  Hb_geometry.box_scene (path "cube_pink.glb") (-7., 9., 2.2)
    (3., 3., 3.) 0.;
  Hb_geometry.sphere_scene (path "sphere_gold.glb") (7.5, 13., 2.6)
    2.0 48 32;
  (* frosted BlurRegion panel + border frame, in front of scene *)
  Hb_geometry.box_scene (path "blur_panel.glb") (0., -8.5, 3.93)
    (6.2, 0.06, 3.5) 0.;
  (* frame as 4 single-piece parts (verify requirement) *)
  Hb_geometry.box_scene (path "blur_frame_top.glb")
    (0., -8.56, 5.75) (6.44, 0.08, 0.14) 0.;
  Hb_geometry.box_scene (path "blur_frame_bottom.glb")
    (0., -8.56, 2.11) (6.44, 0.08, 0.14) 0.;
  Hb_geometry.box_scene (path "blur_frame_left.glb")
    (-3.17, -8.56, 3.93) (0.14, 0.08, 3.78) 0.;
  Hb_geometry.box_scene (path "blur_frame_right.glb")
    (3.17, -8.56, 3.93) (0.14, 0.08, 3.78) 0.;
  (* fairy lights: bevy positions -> humanoc, r=0.09 *)
  let fairy =
    [ (-1., 0.4, 7.); (2.8, 0.6, 4.); (-5.8, 0.5, 2.5);
      (1.5, 0.3, 1.); (6.2, 0.7, -2.); (-3., 0.4, -4.5);
      (0.5, 0.6, -7.); (-8.5, 0.5, -11.); (4., 0.8, -16.);
      (-2., 1.0, -20.) ]
  in
  List.iteri
    (fun i (x, y, z) ->
      Hb_geometry.sphere_scene
        (path (Printf.sprintf "fairy_%d.glb" i))
        (x, -.z, y) 0.09 20 14)
    fairy;
  (* orbiting point-light spheres at t=0: centre bevy (0,3,-2),
     offset (r cos phase, 0, r sin phase) *)
  List.iteri
    (fun i (r, phase) ->
      let bx = r *. cos phase and bz = -2. +. (r *. sin phase) in
      Hb_geometry.sphere_scene
        (path (Printf.sprintf "orbiter_%d.glb" i))
        (bx, -.bz, 3.) 0.12 20 14)
    [ (6., 0.0); (9., 2.1); (4., 4.2) ];
  Printf.printf "blur: 6 shapes + fairy/orbiters + glass panel written\n"
