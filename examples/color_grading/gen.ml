(* Generator for examples/color_grading: Bevy examples/3d/
   color_grading.rs semantic copy (MIT/Apache-2.0 bevy).
   Upstream: Hdr camera (0.7,0.7,1)->(0,0.3,0) with a
   ColorGrading component edited live from a Feathers UI --
   global exposure / temperature / tint / hue plus per-section
   (highlights / midtones / shadows) saturation / contrast /
   gamma / gain / lift, all defaulting to identity. Scene:
   TonemappingTest glTF + FlightHelmet glTF at (0.5,0,-0.5)
   rotated -0.15pi, DirectionalLight 15000 cascade shadows,
   DistanceFog srgb_u8(43,44,47) linear 1..8, pisa
   EnvironmentMapLight intensity 2000.
   Blocked / approximated (static rig=none project, preset+
   colour only, no HDR post pipeline / UI / glTF textures):
   - ColorGrading post pass + number-input UI: no project
     form. The grading maths is instead baked into a colour
     chart (gen.ml applies exposure, temperature/tint gains,
     hue rotation, saturation, contrast, gamma and
     luminance-weighted lift/gain to known inputs): 4 columns
     = Default (upstream identity) / Warm exposure / Cool
     shadow-lift / Vivid, over a 5-step grey ramp + 5
     saturated patches. bob then applies its own fixed
     display transform, so this compares relative grading
     effect, not a bit-exact HDR pipeline; per-section
     weights are simplified to shadow/mid/high luminance
     ramps (documented in grade below).
   - TonemappingTest + FlightHelmet glTF/textures: blocked;
     helmet-like shell/visor/stand proxy + material spheres.
   - DistanceFog: board in fog colour, falloff blocked;
     pisa env map: frontal area light; cascade shadows:
     bob soft shadows; camera reframed to fit chart+scene.
   Run: (cd examples/color_grading && ocaml gen.ml)
   Geometry via hb_geometry (tools/hb_geometry.ml glue); graded patch colours live in the committed .humanoc / main.rt. *)
#use "../../tools/hb_geometry.ml";;

let dir = Filename.dirname Sys.argv.(0)
let path name = Filename.concat dir name

let () =
  Hb_geometry.box_scene (path "board.glb") (0., 0.6, 3.)
    (14., 0.2, 6.2) 0.;
  Hb_geometry.box_scene (path "ground.glb") (0., -3., -0.05)
    (16., 8., 0.1) 0.;
  (* FlightHelmet proxy, right of centre above the chart *)
  Hb_geometry.ellipsoid_scene (path "helmet_shell.glb")
    (3.6, 0., 4.15) (1.05, 1.15, 1.25) 48 32;
  Hb_geometry.box_scene (path "helmet_visor.glb")
    (3.6, -1.02, 4.3) (1.35, 0.35, 0.62) 0.;
  Hb_geometry.box_scene (path "helmet_stand.glb") (3.6, 0., 2.95)
    (0.28, 0.28, 0.5) 0.;
  (* TonemappingTest proxy: material spheres, left *)
  List.iter
    (fun (name, x) ->
      Hb_geometry.sphere_scene (path (name ^ ".glb")) (x, 0., 4.1)
        0.62 44 30)
    [ ("ball_chrome", -5.4); ("ball_gold", -3.9);
      ("ball_red", -2.4); ("ball_blue", -0.9) ];
  (* grading chart: 4 variant columns x (grey ramp + colours) *)
  List.iteri
    (fun col vname ->
      let cx = -4.95 +. (float_of_int col *. 3.3) in
      Hb_geometry.box_scene
        (path (Printf.sprintf "bar_%s.glb" vname))
        (cx, -0.15, 2.42) (2.9, 0.12, 0.20) 0.;
      for row = 0 to 1 do
        for i = 0 to 4 do
          let x = cx -. 1.16 +. (float_of_int i *. 0.58) in
          let z = if row = 0 then 1.78 else 1.12 in
          Hb_geometry.box_scene
            (path (Printf.sprintf "patch_%s_r%d_%d.glb" vname row i))
            (x, -0.15, z) (0.5, 0.12, 0.56) 0.
        done
      done)
    [ "default"; "warm"; "cool_lift"; "vivid" ];
  Printf.printf "color_grading: board + helmet + balls + chart written\n"
