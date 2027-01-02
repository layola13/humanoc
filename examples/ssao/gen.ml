#use "../../tools/hb_geometry.ml";;

let dir = Filename.dirname Sys.argv.(0)

(* Bevy examples/3d/ssao.rs -> GLB parts (MIT/Apache upstream).
   Semantics copied: three unit Cuboids srgb(0.5,0.5,0.5)
   roughness 1 reflectance 0 at (0,0,1), (0,-1,0), (1,0,0);
   Sphere r=0.4 srgb(0.4,0.4,0.4) at origin (bobbing
   y=sin(t/1.7)*0.7, t=0 snapshot); camera (-2,2,-2)->origin
   fov 45 (Camera3d default), Hdr + Msaa::Off +
   ScreenSpaceAmbientOcclusion::default (quality Medium,
   radius 0.5*1.457=0.7285, constant_object_thickness 0.25)
   + TemporalAntiAliasing; DirectionalLight default
   illuminance, euler ZYX(0,-0.15pi,-0.15pi), shadows on;
   GlobalAmbientLight brightness 1000.
   SSAO lowering: bob spec (1.3.3) has NO ssao/ambient-
   occlusion knob and the project form has no ssao key, so
   the screen-space pass itself (quality levels, radius,
   thickness, keys 1-5/arrows) is BLOCKED, registered in
   ssao.humanoc, not faked. What is real: bob path tracing
   computes true ambient occlusion from geometry, so this
   example renders WITHOUT --fast (--spp 2 + denoise,
   depth_of_field precedent) with bounces=8; the contact
   darkening in the corners where sphere meets cubes is
   path-traced occlusion, stronger/correcter than SSAO,
   not the screen-space approximation. --fast (drawn)
   would show no occlusion at all, so it is not used.
   Run: (cd examples/ssao && ocaml gen.ml) then render cmd
   in ssao.humanoc header. *)

let header = {|# Bevy examples/3d/ssao.rs semantic copy (MIT/Apache-2.0
# bevy): camera (-2,2,-2)->origin fov 45, Hdr, Msaa::Off,
# ScreenSpaceAmbientOcclusion::default (Medium quality,
# radius 0.7285, constant_object_thickness 0.25) +
# TemporalAntiAliasing; three unit cubes srgb(0.5,0.5,0.5)
# roughness 1 reflectance 0 at (0,0,1)/(0,-1,0)/(1,0,0),
# sphere r=0.4 srgb(0.4,0.4,0.4) bobbing y=sin(t/1.7)*0.7;
# directional light euler ZYX(0,-0.15pi,-0.15pi) shadows,
# ambient brightness 1000. Bevy Y-up -> bob Z-up
# (x,y,z)->(x,-z,y): camera (-2,2,2)->origin, cubes at
# bob (0,-1,0)/(0,0,-1)/(1,0,0), sphere t=0 at origin.
# Approximations / blocked:
# - SSAO PASS BLOCKED: bob spec 1.3.3 has no ssao/ambient-
#   occlusion parameter and the project form has no ssao
#   key; quality levels (keys 1-5), radius/thickness
#   (arrows) and TAA (Space) cannot be wired from
#   examples/ alone. Not faked.
# - Occlusion shown is REAL but path-traced: rendered
#   without --fast (--spp 2, denoise on) with bounces=8
#   below, so corner/contact darkening is bob's true
#   geometric AO, not Bevy's screen-space approximation.
#   --fast drawn mode would have no occlusion; unused.
# - sphere bobbing + UI text: static t=0 snapshot; UI
#   excluded per AGENTS.md. Hdr: blocked (bob fixed
#   transform). Ambient 1000 -> frontal area fill +
#   bounces; directional lux calibrated to bob sun.
# Redo 2026-12-30 line3: flat ClearColor background
# (0.169,0.173,0.184:1.3) replaces world gradient, sun 4
# (directional ~4000/998 calibrated档), area fill 150.
# Regenerate: (cd examples/ssao && ocaml gen.ml)
# Run (480p, 5 s video, path-traced for real AO):
#   ocaml tools/humanoc.ml render --project examples/ssao/ssao.humanoc \
#     --out build/examples/ssao --spp 2 --size 854x480 \
#     --frames 150 --fps 30 --render ssao.gif
schema=humanoc-project/1
character_id=41
topology=bevy-ssao/1
params_hash=ssao
rig=none
camera=-2,2,2:0,0,0:45
light=sun:0.45,0.45,-1:1,1,1:4.6
light=area:-3,3,4:0,0,0:1,1,1:150:5,3
background=0.169,0.173,0.184:1.3
bounces=8
ground=false
|}

let () =
  let cube name centre =
    Hb_geometry.box_bevy (Filename.concat dir (name ^ ".glb"))
      centre (1., 1., 1.) (0., 0., 0.) in
  cube "cube_z" (0., 0., 1.);
  cube "cube_down" (0., -1., 0.);
  cube "cube_x" (1., 0., 0.);
  Hb_geometry.sphere_ico_scene (Filename.concat dir "ball.glb")
    (0., 0., 0.) 0.4 1;
  let oc = open_out (Filename.concat dir "ssao.humanoc") in
  output_string oc header;
  output_string oc
    "part=cube_z:cube_z.glb:matte:0.5,0.5,0.5\n\
     part=cube_down:cube_down.glb:matte:0.5,0.5,0.5\n\
     part=cube_x:cube_x.glb:matte:0.5,0.5,0.5\n\
     part=ball:ball.glb:matte:0.4,0.4,0.4\n";
  close_out oc;
  print_endline "ssao.humanoc: 4 parts"
