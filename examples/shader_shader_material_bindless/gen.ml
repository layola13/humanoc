(* Bevy examples/shader/shader_material_bindless.rs
   (MIT/Apache upstream): BindlessMaterial (bindless
   limit 4, colour uniform binding_array(10), texture
   binding 1) on a blue Cuboid at bevy (-2,0.5,0) with
   branding/bevy_logo_dark.png and a red Cylinder at
   (2,0.5,0) with branding/bevy_logo_light.png;
   fragment = base_colour * textureSample(uv), unlit.
   Camera bevy (-2,2.5,5) -> origin. No light upstream.
   Line6 residual redo (2026-12-31): the baked pixel
   tile logo (258 parts) is gone -- the TRUE logo PNGs
   (pinned fetch size+md5, never committed) texture
   the cube/cylinder directly, pure LinearRgba BLUE /
   RED, emissive 0.7 + frontal area light approximate
   the unlit fragment. Cylinder at origin with
   transform rot z 180 + scale x -1: bob cylinder UV
   wraps mirrored vs bevy (probe-verified BEVY reads
   correctly only with the mirror). Cube front face
   reads BEVY unmirrored as baked.
   BLOCKED: bindless binding arrays / index table /
   .wesl shader surface have no bob equivalent; the
   colour*texture result is reproduced, the bindless
   mechanism is not. Registered, not faked.
   Bevy Y-up -> bob Z-up (x,y,z)->(x,-z,y): cube centre
   (-2,0,0.5), cylinder centre (2,0,0.5) via transform.
   Parts are GLB via tools/hb_geometry.ml, gitignored.
   Run: (cd examples/shader_shader_material_bindless && ocaml gen.ml) *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/bevy_asset.ml";;
#use "../../tools/png_palette.ml";;

let header = {|# Bevy examples/shader/shader_material_bindless.rs (MIT/Apache):
# bindless(limit 4) material, colour uniform array @binding10; blue
# cube (-2,0.5,0) x bevy_logo_dark, red cylinder (2,0.5,0) x
# bevy_logo_light; fragment = colour x texture, unlit.
# Line6 residual redo (2026-12-31): baked pixel tiles replaced by
# the TRUE logo PNGs (pinned fetch, never committed) on the two
# primitives, pure blue/red, emissive 0.7 + frontal area for the
# unlit fragment; cylinder transform rot180+mirror-x unmirrors
# bob cylinder UV (probe-verified); logos recoded RGBA->RGB8
# (alpha dropped, RGB kept) because bob 1.4 alpha-masks texture=
# and upstream material is opaque.
# BLOCKED: bob has NO bindless binding-array/index-table/shader
# surface; colour*texture reproduced, mechanism not faked.
# GLB parts from gen.ml (bob Z-up); gen.ml writes this file.
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/shader_shader_material_bindless/shader_shader_material_bindless.humanoc \
#     --out build/examples/shader_shader_material_bindless --fast --size 854x480 \
#     --frames 150 --fps 30 --render shader_shader_material_bindless.gif
|}

let () =
  Bevy_asset.fetch "assets/branding"
    [ ("bevy_logo_dark.png", 15161, "349e63bd89af69ef8301f7a4f167a699");
      ("bevy_logo_light.png", 15171, "718d25e563676b91022565161d4f454c") ];
  Png_palette.recode_rgba_rgb8 "bevy_logo_dark.png" "bevy_logo_dark_rgb.png";
  Png_palette.recode_rgba_rgb8 "bevy_logo_light.png" "bevy_logo_light_rgb.png";
  Hb_geometry.box_scene "cube.glb" (-2., 0., 0.5) (1., 1., 1.) 0.;
  Hb_geometry.cylinder_scene "cylinder.glb" (0., 0., 0.) 0.5 1.0 28;
  let oc = open_out "shader_shader_material_bindless.humanoc" in
  let line s = output_string oc (s ^ "\n") in
  output_string oc header;
  line "schema=humanoc-project/1";
  line "character_id=711";
  line "topology=bevy-shader_shader_material_bindless/1";
  line "params_hash=shader_shader_material_bindless";
  line "rig=none";
  line "ground=false";
  line "camera=-1.5,-3.9,1.95:0,0,0.35:45";
  line "light=area:0,-6,2:0,0,0.5:1,1,1:900:8,5";
  line "background=0.169,0.173,0.184:1.7";
  line "part=cube:cube.glb:plastic:0,0,1";
  line "texture=cube;file=bevy_logo_dark_rgb.png;tscale=1;uv=true";
  line "mat=cube;roughness=0.5;emissive=0,0,1;emission=0.7";
  line "part=cylinder:cylinder.glb:plastic:1,0,0";
  line "transform=cylinder;pos=2,0,0.5;rot=0,0,180;scale=-1,1,1";
  line "texture=cylinder;file=bevy_logo_light_rgb.png;tscale=1;uv=true";
  line "mat=cylinder;roughness=0.5;emissive=1,0,0;emission=0.7";
  close_out oc;
  print_endline "shader_shader_material_bindless: 2 glb parts + humanoc written"
