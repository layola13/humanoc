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
   - pisa env maps ktx2 blocked: env light = weak area
     fill. FlightHelmet glTF is the true pinned asset
     (below, CC0).
   - Asset audit B (2026-12-31): parallax cube colour/
     normal/depth textures are TRUE upstream files
     (pinned fetch size+md5, never committed; CREDITS.md
     no independent line, MIT/Apache登记) sampled as
     texture file/normal/bump; relief parallax mapping
     (depth_scale 0.09, Relief 4 steps) + spin blocked,
     t=0 static.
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
#use "../../tools/png_palette.ml";;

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
# proxy helmets; point 800/998=0.8. Line3 2026-12-31:
# sun 15.03->8 + area 60->35 + exposure 0.15->0 tonemap
# compensation (plane was saturated bright green, spheres
# neon); spheres true metallic=0/roughness=0.089 mat axes.
# Approximations: pisa env map -> area fill;
# parallax cube: TRUE cube_color/normal/depth textures
# (audit B pinned fetch, Adam7 lossless RGB8 recode,
# file/normal/bump sampling);
# relief parallax mapping + spin blocked, t=0;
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
light=sun:-0.7,0.3,-0.65:1,1,1:8
light=point:0.4,0.8,0.5:1,0.4,0.1:0.8:0.125
light=area:0.7,-2.2,1.6:0,0,0.3:0.9,0.95,1:35:3,2
background=0.169,0.173,0.184:2.5
exposure=0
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


(* bob's picture reader rejects interlaced PNG; all three
   parallax textures are Adam7 (color RGBA8, normal RGB8,
   depth gray8). Lossless recode to RGB8 (same pixels,
   alpha dropped, gray replicated; derived files never
   committed), reusing tools/png_palette.ml inflate +
   PNG writer (parallax_mapping precedent). *)
let deinterlace_rgb8 src dst =
  let s = Png_palette.read_file src in
  let w = ref 0 and h = ref 0 and ch = ref 0 in
  let idat = Buffer.create 65536 in
  let pos = ref 8 in
  while !pos + 8 <= String.length s do
    let len = Png_palette.be32 s !pos in
    let typ = String.sub s (!pos + 4) 4 in
    let data = String.sub s (!pos + 8) len in
    (match typ with
     | "IHDR" ->
         w := Png_palette.be32 data 0;
         h := Png_palette.be32 data 4;
         ch := (match Char.code data.[9] with
                | 6 -> 4 | 2 -> 3 | 0 -> 1
                | _ -> failwith (src ^ ": want gray/RGB/RGBA PNG"));
         if Char.code data.[8] <> 8 || Char.code data.[12] <> 1 then
           failwith (src ^ ": want interlaced 8-bit PNG")
     | "IDAT" -> Buffer.add_string idat data
     | _ -> ());
    pos := !pos + 12 + len
  done;
  let raw = Png_palette.inflate_zlib (Buffer.contents idat) in
  let out = Bytes.make (!w * !h * 3) '\000' in
  let off = ref 0 in
  List.iter
    (fun (x0, y0, dx, dy) ->
       let pw = if !w > x0 then (!w - x0 + dx - 1) / dx else 0 in
       let ph = if !h > y0 then (!h - y0 + dy - 1) / dy else 0 in
       let prev = ref (Bytes.make (pw * !ch) '\000') in
       for py = 0 to ph - 1 do
         let filter = Char.code raw.[!off] in
         let row = Bytes.of_string
             (String.sub raw (!off + 1) (pw * !ch)) in
         off := !off + 1 + pw * !ch;
         for x = 0 to pw * !ch - 1 do
           let a = if x < !ch then 0
             else Char.code (Bytes.get row (x - !ch)) in
           let b = Char.code (Bytes.get !prev x) in
           let c = if x < !ch then 0
             else Char.code (Bytes.get !prev (x - !ch)) in
           let v = Char.code (Bytes.get row x) in
           let r = match filter with
             | 0 -> v | 1 -> v + a | 2 -> v + b
             | 3 -> v + (a + b) / 2
             | 4 ->
                 let p = a + b - c in
                 let pa = abs (p - a) and pb = abs (p - b)
                 and pc = abs (p - c) in
                 v + (if pa <= pb && pa <= pc then a
                      else if pb <= pc then b else c)
             | _ -> failwith (src ^ ": bad filter") in
           Bytes.set row x (Char.chr (r land 0xFF))
         done;
         prev := row;
         let y = y0 + py * dy in
         for px = 0 to pw - 1 do
           let x = x0 + px * dx in
           let o = (y * !w + x) * 3 and i = px * !ch in
           Bytes.set out o (Bytes.get row i);
           Bytes.set out (o + 1)
             (Bytes.get row (i + min 1 (!ch - 1)));
           Bytes.set out (o + 2)
             (Bytes.get row (i + min 2 (!ch - 1)))
         done
       done)
    [ (0,0,8,8); (4,0,8,8); (0,4,4,8); (2,0,4,4);
      (0,2,2,4); (1,0,2,2); (0,1,1,2) ];
  Png_palette.write_png_rgb8 dst !w !h (Bytes.to_string out);
  Printf.printf "deferred_rendering: %s -> %s (%dx%d deinterlaced)\n%!"
    src dst !w !h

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
      (fun out -> Hb_geometry.sphere_scene out (bx, -.bz, 0.125) 0.125 40 28);
    parts := Printf.sprintf "mat=sphere_%d;metallic=0;roughness=0.089\n" i
             :: !parts
  done;
  emit "parallax_cube" "ceramic" "1,1,1"
    (fun out -> Hb_geometry.box_scene out (0.4, 0.8, 0.2) (0.15, 0.15, 0.15) 0.);
  parts := "texture=parallax_cube;file=cube_color_rgb.png;bump=cube_depth_rgb.png;normal=cube_normal_rgb.png;tscale=1;uv=true\n" :: !parts;
  Bevy_asset.fetch "assets/textures/parallax_example"
    [ ("cube_color.png", 685833, "3081f3fc84c6865f8de29bdfb149d9c2");
      ("cube_normal.png", 33731, "f595298032c55a4157432657b90f1a37");
      ("cube_depth.png", 10735, "3029a424aa69e2bbe6797ddeb9ad32a2") ];
  deinterlace_rgb8 "cube_color.png" "cube_color_rgb.png";
  deinterlace_rgb8 "cube_normal.png" "cube_normal_rgb.png";
  deinterlace_rgb8 "cube_depth.png" "cube_depth_rgb.png";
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
