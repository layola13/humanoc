(* Bevy examples/3d/reflection_probes.rs -> GLB parts (MIT/
   Apache upstream). Semantics copied, default state
   (ReflectionMode::ReflectionProbe, rotating = false, sphere
   roughness 0.2): white metallic sphere Sphere r=1 ico(7),
   metallic 1.0, perceptual_roughness 0.2 at origin; camera
   bevy (-3.883,0.325,2.781) -> origin, Hdr, Exposure ev100
   11.0, Tonemapping::AcesFitted; Cubes.glb scene (three
   coloured cubes + KHR_lights_punctual point light) reflected
   in the sphere via a pre-generated EnvironmentMapLight probe
   (pisa diffuse + cubes_reflection_probe specular, intensity
   5000, ParallaxCorrection::None, probe volume scale 2
   enclosing the sphere) plus a camera EnvironmentMapLight
   (pisa diffuse/specular, intensity 5000) and pisa Skybox
   brightness 5000. Space cycles probe / generated / env-map
   modes, Enter toggles rotation, Up/Down change roughness.
   2026-12-31 asset audit B: real Cubes.glb fetched pinned
   + size/MD5 verified, nodes Cube.001/002/003 spawned
   preset=gltf (own transforms/materials); node data:
     Cube.001 red   (0.800,0.057,0.107) scale 1.1495
       at bevy (-0.772,2.442,2.490), no rotation
     Cube.002 blue  (0.044,0.081,0.800) scale 1.1163
       at bevy (-2.544,1.054,-1.502),
       quat (0.031,-0.222,0.135,0.965)
     Cube.003 green (0.131,0.800,0.155) scale 1.0955
       at bevy (2.771,-0.408,0.907),
       quat (-0.042,-0.371,0.209,0.904)
     Point light bevy (-0.516,3.767,-0.832), intensity 79.58
   (unit cube mesh spans [-1,1]^3, so edge = 2*scale).
   Equivalence: a reflection probe is a pre-baked cubemap of
   the surroundings sampled by the metal sphere; bob path
   tracing reflects the actual cubes/environment in the chrome
   sphere live -- same reflected image, no cubemap, and
   parallax is exact rather than disabled. This script also
   writes reflection_probes.humanoc (bloom_3d precedent).
   Bevy Y-up -> bob Z-up: (x,y,z) -> (x,-z,y) (proper rotation,
   winding preserved); cube corners are rotated in bevy space
   by their node quaternion, then mapped.
   Parts are GLB (AGENTS.md default, not OBJ) via tools/hb_geometry.ml (hb_geometry);
   run with cwd = this directory:
     (cd examples/reflection_probes && ocaml gen.ml)
   Generated .glb parts are gitignored, regenerated every render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/bevy_asset.ml";;
#use "../../tools/png_palette.ml";;

type vec = float * float * float

let add (a, b, c) (d, e, f) : vec = (a +. d, b +. e, c +. f)
let scale s (a, b, c) : vec = (s *. a, s *. b, s *. c)

(* Cube part from bevy node data: centre, half-edge (node
   scale, unit cube [-1,1]^3), rotation quaternion (x,y,z,w).
   hb_geometry cuboid under the quaternion-rotated basis, in
   bevy frame (bob load maps it to scene). *)
let cube name centre half (qx, qy, qz, qw) =
  let rot (x, y, z) : vec =
    let cross (a, b, c) (d, e, f) =
      (b *. f -. c *. e, c *. d -. a *. f, a *. e -. b *. d) in
    let q = (qx, qy, qz) in
    add (x, y, z)
      (scale 2. (cross q (add (cross q (x, y, z))
                            (scale qw (x, y, z))))) in
  Hb_geometry.obox_bevy name centre
    (rot (1., 0., 0.), rot (0., 1., 0.), rot (0., 0., 1.))
    (half, half, half)

let header = {|
# Bevy examples/3d/reflection_probes.rs semantic copy
# (MIT/Apache bevy), default mode ReflectionProbe, rotation
# paused, roughness 0.2: white metallic sphere r=1 at origin
# (metallic 1, perceptual_roughness 0.2); camera bevy
# (-3.883,0.325,2.781)->origin fov 45, Hdr, Exposure ev100
# 11, AcesFitted tonemapping; Cubes.glb scene (red/blue/green
# cubes + point light bevy (-0.516,3.767,-0.832) intensity
# 79.58) reflected via EnvironmentMapLight probe (pisa
# diffuse + cubes specular cubemaps, intensity 5000,
# ParallaxCorrection::None) + camera env map + pisa skybox
# brightness 5000. 2026-12-31 asset audit B: real
# Cubes.glb (pinned+md5 fetch, never committed; bevy
# MIT/Apache, no separate CREDITS line) nodes Cube.001/
# 002/003 preset=gltf, replacing parametric rebuilds.
# gen.ml also writes this file. Bevy Y-up -> bob Z-up: (x,y,z)->(x,-z,y).
# Equivalence / blocked, not faked:
# - Reflection probe / env-map cubemaps (ktx2, intensity
#   5000, generated-env-map mode): no cubemap/light-probe
#   surface in the project form. bob path tracing reflects
#   the actual cubes and environment in the chrome sphere
#   live -- the same reflected image the probe pre-bakes,
#   with exact parallax instead of ParallaxCorrection::None.
# - Line4 residual 2026-12-31: TRUE pisa specular cubemap
#   (pisa_specular_rgb9e5_zstd.ktx2, pinned size+md5,
#   never committed) decoded in gen.ml (zstd level0,
#   rgb9e5 -> PNG faces, skybox true-face precedent);
#   six 28x28 panels at +-14 form the skybox box the
#   chrome sphere reflects live. Area fills stand in for
#   env-map diffuse. Metallic/roughness 1.0/0.2 -> bob
#   chrome preset (no numeric PBR knobs in project form).
# - Hdr/Exposure/AcesFitted, Space mode cycling, Enter
#   rotation, Up/Down roughness, UI text: static project,
#   default state, blocked.
# Line2 detail audit (2026-12-31): pisa faces level0
# 512px (was mip1 256, background blur) + rows flipped
# (bob uv=true bottom-up; skybox was upside down) +
# ACES face tonemap + side faces hflipped (box inner
# UV mirrored; corner seam continuous); sphere ico 3->5 (upstream
# ico(7)); camera pulled back 1.15x from upstream
# (-3.883,0.325,2.781) to (-4.47,-3.2,0.37) bob so
# red/blue/green cubes crop less (preview framing);
# point 320->200, area fills 180/120->130/90, exposure
# -0.65 (cube flat neon wash reduced). Details present:
# chrome sphere r1 metallic/roughness 0.2 stand-in, true
# Cubes.glb nodes + point light, true pisa skybox faces,
# default ReflectionProbe mode, rotating=false. Missing/
# blocked: probe/env cubemap sampling (live reflection
# stand-in), roughness numeric knob, Hdr/AcesFitted
# camera pipeline, Space/Enter/Up/Down, bottom-left
# help text UI (excluded).
# - Detail pass line4 2026-12-31 (batch D): sphere
#   metallic=1 roughness=0.2 numeric (upstream values),
#   camera pulled to 1.29x upstream so cubes crop less.
#   Present: chrome sphere live-reflecting true Cubes.glb
#   + true pisa faces. Missing/blocked: probe cubemap
#   sampling, Hdr/Aces, mode/roughness keys, UI.
# Regenerate: (cd examples/reflection_probes && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/reflection_probes/reflection_probes.humanoc \
#     --out build/examples/reflection_probes --spp 4 --size 854x480 \
#     --frames 150 --fps 30 --render reflection_probes.gif
schema=humanoc-project/1
character_id=22
topology=bevy-reflection-probes/1
params_hash=reflection_probes
rig=none
ground=false
camera=-5.01,-3.58,0.41:0,0,0:45
light=point:-0.516,0.832,3.767:1,1,1:200:0.05
light=area:-2,-4,5:0,0,0:0.9,0.94,1:130:6,4
light=area:4,4,6:0,0,0:1,0.95,0.85:90:6,4
background=0.55,0.65,0.78:1
exposure=-0.65
part=probe_sphere:probe_sphere.glb:chrome:1,1,1
mat=probe_sphere;metallic=1;roughness=0.2
part=cube_red:Cubes.glb@Cube.001:gltf:1,1,1
part=cube_blue:Cubes.glb@Cube.002:gltf:1,1,1
part=cube_green:Cubes.glb@Cube.003:gltf:1,1,1
part=pisa_posx:pisa_posx.glb:neon:0.9,0.9,0.9
texture=pisa_posx;file=pisa_posx.png;tscale=1;uv=true
part=pisa_negz:pisa_negz.glb:neon:0.9,0.9,0.9
texture=pisa_negz;file=pisa_negz.png;tscale=1;uv=true
part=pisa_negx:pisa_negx.glb:neon:0.9,0.9,0.9
texture=pisa_negx;file=pisa_negx.png;tscale=1;uv=true
part=pisa_posy:pisa_posy.glb:neon:0.9,0.9,0.9
texture=pisa_posy;file=pisa_posy.png;tscale=1;uv=true
part=pisa_negy:pisa_negy.glb:neon:0.9,0.9,0.9
texture=pisa_negy;file=pisa_negy.png;tscale=1;uv=true
part=pisa_posz:pisa_posz.glb:neon:0.9,0.9,0.9
texture=pisa_posz;file=pisa_posz.png;tscale=1;uv=true
|}

let () =
  let oc = open_out "reflection_probes.humanoc" in
  output_string oc (String.sub header 1 (String.length header - 1));
  close_out oc;
  (* probe sphere: hb_geometry sphere-ico subdiv 5 (upstream ico(7) approximated) *)
  Hb_geometry.sphere_ico_scene "probe_sphere.glb" (0., 0., 0.) 1. 5;
  (* Real Cubes.glb, pinned + verified, never committed. *)
  Bevy_asset.fetch "assets/models/cubes"
    [ ("Cubes.glb", 6104, "a00674fb9db561f48cb1a27b6722f860") ];
  (* TRUE pisa cubemap faces: fetch pinned, zstd-decode
     level0 (512x512x6 rgb9e5), tone-map to PNG panels. *)
  Bevy_asset.fetch "assets/environment_maps"
    [ ("pisa_specular_rgb9e5_zstd.ktx2", 6792052,
       "8cc9eaee2fb6b8a2b82dd34a30277957") ];
  let ktx = Png_palette.read_file "pisa_specular_rgb9e5_zstd.ktx2" in
  let u32 i =
    Char.code ktx.[i] lor (Char.code ktx.[i + 1] lsl 8)
    lor (Char.code ktx.[i + 2] lsl 16)
    lor (Char.code ktx.[i + 3] lsl 24)
  in
  if u32 20 <> 512 || u32 36 <> 6 || u32 44 <> 2 then
    failwith "reflection_probes: pisa ktx2 header mismatch";
  (* Level0 (512px faces; level index at byte 80, 24 bytes
     per level). Line2 detail audit 2026-12-31: was mip1
     256px (background blur) and rows unflipped -- bob
     uv=true samples bottom-up, so the skybox was upside
     down (sky at bottom, dark ground at top, seam tones
     mismatched). Rows flipped + ACES tonemap (upstream
     Tonemapping::AcesFitted) at exposure 0.7, specular_tint
     precedent. *)
  let level_off = u32 80 and level_len = u32 88 in
  let oc = open_out_bin "pisa_level0.zst" in
  output_string oc (String.sub ktx level_off level_len);
  close_out oc;
  if Sys.command "zstd -dfq pisa_level0.zst -o pisa_level0.raw" <> 0
  then failwith "reflection_probes: zstd decode failed";
  let raw = Png_palette.read_file "pisa_level0.raw" in
  if String.length raw <> 512 * 512 * 6 * 4 then
    failwith "reflection_probes: pisa level0 size mismatch";
  let faces =
    [ "posx"; "negx"; "posy"; "negy"; "posz"; "negz" ]
  in
  List.iteri
    (fun face name ->
       let out = Bytes.create (512 * 512 * 3) in
       for y = 0 to 511 do
         for x = 0 to 511 do
           (* Side panels: box inner-face UV is mirrored
              horizontally (probe-verified: unflipped, the
              negz/posx corner seam cuts the building and
              street tones mismatch; flipped, the pisa
              street/buildings run continuous across it). *)
           let sx =
             if name = "posy" || name = "negy" then x
             else 511 - x
           in
           let i = (((face * 512) + y) * 512 + sx) * 4 in
           let v =
             Char.code raw.[i]
             lor (Char.code raw.[i + 1] lsl 8)
             lor (Char.code raw.[i + 2] lsl 16)
             lor (Char.code raw.[i + 3] lsl 24)
           in
           let scale =
             ldexp 1.0 (((v lsr 27) land 31) - 24)
           in
           let ch bits =
             let t = float bits *. scale *. 0.7 in
             let a =
               t *. (2.51 *. t +. 0.03)
               /. (t *. (2.43 *. t +. 0.59) +. 0.14)
             in
             int_of_float
               ((max 0. (min 1. a)) ** 0.4545 *. 255.)
           in
           (* rows flipped: bob uv=true samples bottom-up *)
           let o = (((511 - y) * 512) + x) * 3 in
           Bytes.set out o (Char.chr (ch (v land 511)));
           Bytes.set out (o + 1)
             (Char.chr (ch ((v lsr 9) land 511)));
           Bytes.set out (o + 2)
             (Char.chr (ch ((v lsr 18) land 511)))
         done
       done;
       Png_palette.write_png_rgb8
         ("pisa_" ^ name ^ ".png") 512 512
         (Bytes.to_string out))
    faces;
  Sys.remove "pisa_level0.zst";
  Sys.remove "pisa_level0.raw";
  (* Skybox box panels at +-14 (scene: bevy +z -> -y). *)
  Hb_geometry.box_scene "pisa_posx.glb" (14., 0., 0.)
    (0.1, 28., 28.) 0.;
  Hb_geometry.box_scene "pisa_negz.glb" (0., 14., 0.)
    (28., 0.1, 28.) 0.;
  Hb_geometry.box_scene "pisa_negx.glb" (-14., 0., 0.)
    (0.1, 28., 28.) 0.;
  Hb_geometry.box_scene "pisa_posy.glb" (0., 0., 14.)
    (28., 28., 0.1) 0.;
  Hb_geometry.box_scene "pisa_negy.glb" (0., 0., -14.)
    (28., 28., 0.1) 0.;
  Hb_geometry.box_scene "pisa_posz.glb" (0., -14., 0.)
    (28., 0.1, 28.) 0.;
  print_endline
    "reflection_probes: sphere + Cubes.glb + true pisa faces ready"
