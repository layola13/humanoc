#use "../../tools/hb_geometry.ml";;
#use "../../tools/bevy_asset.ml";;
#use "../../tools/png_palette.ml";;

let dir = Filename.dirname Sys.argv.(0)

(* Bevy examples/3d/ssr.rs -> GLB parts (MIT/Apache upstream).
   Default state copied: deferred rendering, camera
   (-1.25,2.25,4.5)->origin fov 45, Hdr, Msaa::Off, TAA,
   ScreenSpaceReflections (min perceptual roughness
   0.0..0.01, max 0.99..1.0, edge_fadeout 0.0..0.0) +
   ScreenSpaceAmbientOcclusion::default, pisa env map +
   skybox brightness 5000; displayed model = Cube (unit
   cuboid, white + branding/icon.png, at (0,0.5,0),
   rotating rot_y = t, t=0 snapshot), displayed base =
   Water (plane scale 100, black, perceptual_roughness
   0.09, animated water-normal ExtendedMaterial shader).
   SSR lowering: bob spec (1.3.3) has NO ssr/screen-space
   reflection knob and the project form has no ssr key, so
   the screen-space pass + its roughness/edge-fadeout
   ranges are BLOCKED, registered in ssr.humanoc, not
   faked. What is real: bob path tracing reflects the
   cube in the water plane geometrically (true reflection,
   not screen-space: it also shows off-screen content),
   so render WITHOUT --fast (--spp 2 + denoise,
   depth_of_field precedent); bob raises bounces to 12
   with water by default. --fast drawn mode has no
   reflection at all; unused.
   Hidden alternatives (FlightHelmet / capsules roughness
   row; metallic / red-plane bases), Feathers UI, camera
   orbit keys: blocked/excluded, default state shown.
   Run: (cd examples/ssr && ocaml gen.ml) then render cmd
   in ssr.humanoc header. *)

let header = {|# Bevy examples/3d/ssr.rs semantic copy (MIT/Apache-2.0
# bevy), default state: deferred rendering, camera
# (-1.25,2.25,4.5)->origin fov 45, Hdr, Msaa::Off, TAA,
# ScreenSpaceReflections (min roughness 0.0..0.01, max
# 0.99..1.0, edge_fadeout 0.0..0.0) + SSAO::default,
# pisa environment/skybox 5000; model = unit cube white
# + branding/icon.png at (0,0.5,0) rotating rot_y=t;
# base = water plane scale 100, black, roughness 0.09,
# animated water-normal shader. Bevy Y-up -> bob Z-up
# (x,y,z)->(x,-z,y): camera (-1.25,-4.5,2.25)->origin,
# cube centre bob (0,0,0.5) at t=0, water top z=0.
# Approximations / blocked:
# - SSR PASS BLOCKED: bob spec 1.3.3 has no ssr/screen-
#   space-reflection parameter and the project form has
#   no ssr key; roughness ranges, edge fadeout, deferred
#   pipeline and TAA cannot be wired from examples/
#   alone. Not faked.
# - Reflection shown is REAL but path-traced: rendered
#   without --fast (--spp 2, denoise on), bob water
#   preset reflects the cube geometrically (bounces 12
#   default with water). True reflection, not screen-
#   space: off-screen content reflects too, no edge
#   fadeout. --fast would show no reflection; unused.
# - water ripple shader (octave normal map animation):
#   bob water preset stands in, ripples/anim blocked.
#   2026-12-31 asset audit B: TRUE branding/icon.png
#   (pinned+md5 fetch, never committed) texture= on cube;
#   upstream AlphaMode::Opaque, so alpha dropped in
#   derived icon_rgb.png (RGB byte-identical,
#   tools/png_palette.ml recode_rgba_rgb8) -- bob
#   texture= alpha-mask would cut faces to circles.
#   pisa env/skybox: bob world sky + area fill approx.
# - hidden model/base alternatives (helmet, capsules,
#   metallic, red plane), Feathers UI, orbit/zoom keys,
#   cube rotation: blocked/excluded, t=0 default shown.
# Redo 2026-12-30 line3: pisa sky approximated by flat
# sky-blue background (0.45,0.55,0.65:1.1), camera lower
# closer (-1,-3.4,1.3), sun 3, water darkened
# (0.02,0.05,0.08) so traced reflection reads. Icon
# texture probed and reverted then (alpha-mask);
# audit B recodes alpha away, upstream-opaque exact.
# Regenerate: (cd examples/ssr && ocaml gen.ml)
# Run (480p, 5 s video, path-traced for real reflection):
#   ocaml tools/humanoc.ml render --project examples/ssr/ssr.humanoc \
#     --out build/examples/ssr --spp 2 --size 854x480 \
#     --frames 150 --fps 30 --render ssr.gif
schema=humanoc-project/1
character_id=42
topology=bevy-ssr/1
params_hash=ssr
rig=none
camera=-0.85,-2.75,1.1:0,0,0.45:45
light=sun:0.4,0.5,-1:1,0.98,0.94:3
light=area:-3,-4,6:0,0,0:0.95,0.98,1:350:8,4
background=0.38,0.5,0.62:1
bounces=4
ground=false
|}

let () =
  Bevy_asset.fetch "assets/branding"
    [ ("icon.png", 15860, "45810e521ac1eee4c0c09b1d40cb7ecd") ];
  Png_palette.recode_rgba_rgb8
    (Filename.concat dir "icon.png")
    (Filename.concat dir "icon_rgb.png");
  Hb_geometry.box_bevy (Filename.concat dir "cube.glb")
    (0., 0.5, 0.) (1., 1., 1.) (0., 0., 0.);
  Hb_geometry.box_bevy (Filename.concat dir "water.glb")
    (0., -0.01, 0.) (200., 0.02, 200.) (0., 0., 0.);
  let oc = open_out (Filename.concat dir "ssr.humanoc") in
  output_string oc header;
  output_string oc
    "part=cube:cube.glb:plastic:1,1,1\n\
     texture=cube;file=icon_rgb.png;tscale=1;uv=true\n\
     part=water:water.glb:water:0.02,0.05,0.08\n";
  close_out oc;
  print_endline "ssr.humanoc: 2 parts"
