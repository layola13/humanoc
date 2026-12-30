(* Generator for examples/deferred_rendering: Bevy
   examples/3d/deferred_rendering.rs semantic copy
   (MIT/Apache-2.0 bevy). Upstream compares Forward /
   Forward+Prepass / Deferred (DefaultOpaqueRendererMethod
   ::deferred, keys 1/2/3, Depth+MotionVector+Deferred
   prepasses, Msaa::Off, Fxaa). Scene: camera (0.7,0.7,1)
   -> (0,0.3,0), DistanceFog srgb_u8(43,44,47) Linear
   1..8, pisa EnvironmentMapLight intensity 2000,
   DirectionalLight 15000 lux shadows, two FlightHelmet
   glTF scenes (origin and (-4,0,-3)), 50x50 plane + two
   0.1 cubes in forward-method srgb(0.1,0.2,0.1), unlit
   emissive sphere r=0.125 colour srgb(10,4,1) at
   (0.4,0.5,-0.8) with matching PointLight 800, six
   r=0.125 spheres roughness 0.089 (blue/green/red, s=0
   then s=0.2 rows), parallax-textured spinning 0.15 cube
   at (0.4,0.2,-0.8), grey unlit sky cuboid scale 1e6.
   Bevy Y-up (x,y,z) -> humanoc Z-up (x,-z,y).
   PIPELINE BLOCKED, not faked: bob has one renderer, no
   G-buffer / deferred / prepass / FXAA / MSAA switch and
   no opaque-render-method per material, so keys 1/2/3
   mode switching is blocked. Deferred vs forward is
   designed to produce the same opaque image, so the
   baked frame is the shared visual result; no claim of
   deferred execution. Also blocked/approximated:
   - FlightHelmet glTF + pisa env maps are upstream
     assets not copied: helmet = proxy dome/visor/base
     parts, env light = weak area fill.
   - parallax cube colour/normal/depth textures +
     relief mapping + spin: plain ceramic cube, t=0.
   - fog colour/linear falloff -> bob fog density
     (volumetric, no fog colour); light pause/rotate
     (Space), UI text: static project, excluded.
   - emissive HDR (10,4,1) -> neon preset orange.
   Run: (cd examples/deferred_rendering && ocaml gen.ml)
   Parts are GLB via hb_geometry (tools/hb_geometry.ml ->
   hb_cli geometry cuboid/sphere-uv/ellipsoid scale;
   AGENTS.md default). *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/bevy_asset.ml";;

let header = {|
# Bevy examples/3d/deferred_rendering.rs semantic copy
# (MIT/Apache-2.0 bevy): camera bevy (0.7,0.7,1)->(0,0.3,0)
# fov 45, DistanceFog (43,44,47) Linear 1..8, pisa env
# light 2000, DirectionalLight 15000 shadows, FlightHelmet
# at origin + (-4,0,-3), 50x50 plane + 0.1 cubes forward
# srgb(0.1,0.2,0.1), unlit emissive sphere r=0.125
# srgb(10,4,1) at (0.4,0.5,-0.8) + PointLight 800 same
# colour/pos, six r=0.125 spheres roughness 0.089
# blue/green/red s=0/0.2, parallax 0.15 cube spinning at
# (0.4,0.2,-0.8), grey unlit sky cuboid. Bevy Y-up ->
# humanoc Z-up (x,-z,y); geometry baked by gen.ml.
# PIPELINE BLOCKED: bob is a single renderer -- no
# G-buffer/deferred, Depth/MotionVector/Deferred prepass,
# Fxaa, Msaa::Off, per-material OpaqueRendererMethod, or
# keys 1/2/3 mode switching. Deferred and forward are
# meant to yield the same opaque image, so this is that
# shared visual result, not a claim of deferred execution.
# Redo 2026-12-30 line3B (87->): real FlightHelmet x2
# (pinned fetch size+md5, CC0, never committed; near
# rot_z180, far pos=-4,3,0+rot_z180) replaces white-egg
# proxy helmets; sun calibrated 15000/998=15.03, point
# 800/998=0.8, area env fill 60, exposure 0.15, plane darkened vs fog.
# Approximations: pisa env map -> area fill;
# parallax textures/relief/spin -> plain ceramic cube t=0;
# fog -> bob fog density (no fog colour); HDR emissive ->
# neon; sky cuboid -> grey backdrop sphere; light
# pause/rotate + UI text blocked/excluded (static).
# Regenerate: (cd examples/deferred_rendering && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/deferred_rendering/deferred_rendering.humanoc \
#     --out build/examples/deferred_rendering --fast --size 854x480 \
#     --frames 150 --fps 30 --render deferred_rendering.gif
schema=humanoc-project/1
character_id=16
topology=bevy-deferred-rendering/1
params_hash=deferred_rendering
rig=none
ground=false
camera=0.7,-1,0.7:0,0,0.3:45
light=sun:-0.7,0.3,-0.65:1,1,1:15.03
light=point:0.4,0.8,0.5:1,0.4,0.1:0.8:0.125
light=area:0.7,-2.2,1.6:0,0,0.3:0.9,0.95,1:60:3,2
background=0.169,0.173,0.184:2.5
exposure=0.15
asset=FlightHelmet.bin
asset=FlightHelmet_Materials_GlassPlasticMat_BaseColor.png
asset=FlightHelmet_Materials_GlassPlasticMat_Normal.png
asset=FlightHelmet_Materials_GlassPlasticMat_OcclusionRoughMetal.png
asset=FlightHelmet_Materials_LeatherPartsMat_BaseColor.png
asset=FlightHelmet_Materials_LeatherPartsMat_Normal.png
asset=FlightHelmet_Materials_LeatherPartsMat_OcclusionRoughMetal.png
asset=FlightHelmet_Materials_LensesMat_BaseColor.png
asset=FlightHelmet_Materials_LensesMat_Normal.png
asset=FlightHelmet_Materials_LensesMat_OcclusionRoughMetal.png
asset=FlightHelmet_Materials_MetalPartsMat_BaseColor.png
asset=FlightHelmet_Materials_MetalPartsMat_Normal.png
asset=FlightHelmet_Materials_MetalPartsMat_OcclusionRoughMetal.png
asset=FlightHelmet_Materials_RubberWoodMat_BaseColor.png
asset=FlightHelmet_Materials_RubberWoodMat_Normal.png
asset=FlightHelmet_Materials_RubberWoodMat_OcclusionRoughMetal.png
|}

let () =
  let dir = Filename.dirname Sys.argv.(0) in
  let parts = ref [] in
  let emit name preset colour write =
    write (dir ^ "/" ^ name ^ ".glb");
    parts := Printf.sprintf "part=%s:%s.glb:%s:%s\n" name name preset colour
             :: !parts
  in
  emit "plane" "matte" "0.07,0.14,0.07" (fun out -> Hb_geometry.box_scene out (0., 0., -0.025) (50., 50., 0.05) 0.);
  emit "cube_a" "matte" "0.07,0.14,0.07" (fun out -> Hb_geometry.box_scene out (-0.3, 0.2, 0.5) (0.1, 0.1, 0.1) 0.);
  emit "cube_b" "matte" "0.07,0.14,0.07" (fun out -> Hb_geometry.box_scene out (0.2, -0.2, 0.5) (0.1, 0.1, 0.1) 0.);
  emit "emissive_sphere" "neon" "1,0.25,0.02" (fun out -> Hb_geometry.sphere_scene out (0.4, 0.8, 0.5) 0.125 40 28);
  (* six spheres: bevy (j*.25+off-0.4, 0.125, -j*.25+off+0.4),
     off=-0.15 (i<3, s=0) / +0.15 (i>=3, s=0.2) *)
  let cols = [| "0,0,1"; "0,1,0"; "1,0,0";
                "0.2,0.2,1"; "0.2,1,0.2"; "1,0.2,0.2" |] in
  for i = 0 to 5 do
    let j = float_of_int (i mod 3) in
    let off = if i < 3 then -0.15 else 0.15 in
    let bx = (j *. 0.25) +. off -. 0.4 in
    let bz = (-.j *. 0.25) +. off +. 0.4 in
    emit (Printf.sprintf "sphere_%d" i) "plastic" cols.(i)
      (fun out -> Hb_geometry.sphere_scene out (bx, -.bz, 0.125) 0.125 40 28)
  done;
  emit "parallax_cube" "ceramic" "0.72,0.62,0.5"
    (fun out -> Hb_geometry.box_scene out (0.4, 0.8, 0.2) (0.15, 0.15, 0.15) 0.);
  (* real FlightHelmet x2: near origin rot_z180, far
     bevy (-4,0,-3) -> bob pos (-4,3,0) + rot_z180 *)
  Bevy_asset.fetch "assets/models/FlightHelmet"
    [ ("FlightHelmet.gltf", 18511, "4c28b942352dcfcf6c73fdd3d7023f7e");
      ("FlightHelmet.bin", 3227148, "df18920bf2ceeb0ebe12418cee17f805");
      ("FlightHelmet_Materials_GlassPlasticMat_BaseColor.png", 217227,
       "151577847c706bdc6013e2e2ef57ae80");
      ("FlightHelmet_Materials_GlassPlasticMat_Normal.png", 248241,
       "11ab59d7e0498410a5c7f2ca4ffcae05");
      ("FlightHelmet_Materials_GlassPlasticMat_OcclusionRoughMetal.png",
       289819, "ba8e0e0bc13c68fc7ae046b609d31278");
      ("FlightHelmet_Materials_LeatherPartsMat_BaseColor.png", 313659,
       "57608f440f2348720a058d9b0bfbb994");
      ("FlightHelmet_Materials_LeatherPartsMat_Normal.png", 365647,
       "7c8d21a0e4f7fbdd8a60fd0d2564a53d");
      ("FlightHelmet_Materials_LeatherPartsMat_OcclusionRoughMetal.png",
       335246, "9aba89fa197fbc49d0dc4f8eef6dbdf8");
      ("FlightHelmet_Materials_LensesMat_BaseColor.png", 244032,
       "1ecb9b0f5ffd8f622d2232663f082228");
      ("FlightHelmet_Materials_LensesMat_Normal.png", 1322,
       "4a3df689dfbc3581bce07631ac441e67");
      ("FlightHelmet_Materials_LensesMat_OcclusionRoughMetal.png",
       183549, "93c3f9c72b405c7cec78644757d55450");
      ("FlightHelmet_Materials_MetalPartsMat_BaseColor.png", 294185,
       "3f64bc62c864924468853a9171c8a219");
      ("FlightHelmet_Materials_MetalPartsMat_Normal.png", 297070,
       "67cfe304a454c44fcbbbecb859c1241c");
      ("FlightHelmet_Materials_MetalPartsMat_OcclusionRoughMetal.png",
       317273, "81d356505ce1cfb21c842f19fbabf965");
      ("FlightHelmet_Materials_RubberWoodMat_BaseColor.png", 255194,
       "194943aa67d8ebd204fcd9da78fbffe9");
      ("FlightHelmet_Materials_RubberWoodMat_Normal.png", 259025,
       "b4d62794316e542fecad706dbafed690");
      ("FlightHelmet_Materials_RubberWoodMat_OcclusionRoughMetal.png",
       301613, "fede4016ca9a2693d2c9aa7e357070b5") ];
  let helmet tag transform =
    List.iter (fun (short, node) ->
      parts := Printf.sprintf
        "part=%s_%s:FlightHelmet.gltf@%s:gltf:1,1,1\ntransform=%s_%s;%s\n"
        tag short node tag short transform :: !parts)
      [ ("hose", "Hose_low"); ("rubber_wood", "RubberWood_low");
        ("glass_plastic", "GlassPlastic_low");
        ("metal_parts", "MetalParts_low");
        ("leather_parts", "LeatherParts_low");
        ("lenses", "Lenses_low") ]
  in
  helmet "helmet_near" "rot=0,0,180";
  helmet "helmet_far" "pos=-4,3,0;rot=0,0,180";
  let oc = open_out (dir ^ "/deferred_rendering.humanoc") in
  output_string oc (String.sub header 1 (String.length header - 1));
  List.iter (output_string oc) (List.rev !parts);
  close_out oc;
  Printf.printf "deferred_rendering: %d parts + .humanoc written\n"
    (List.length !parts)
