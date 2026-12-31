(* Bevy examples/3d/pccm.rs -> true outer_cube.glb + inner
   chrome slab (MIT/Apache upstream). Inner cuboid half_size
   bevy (5,1,2) at bevy (0,-4,-2.5), metallic 1 roughness 0;
   camera bevy (0,0,4)->(0,-2.5,0); reflection probe scale
   10.01, env intensity 100.
   Asset audit B (3d i-p) flip: outer_cube.glb Cube node
   (TestMaterial uv_checker_bw embedded) is the TRUE remote
   asset from bevyengine/bevy_asset_files pccm_example/
   (pinned fetch size+md5 via tools/bevy_asset_files.ml,
   never committed; that repo has no licence file found
   2026-12-30, registered not redistributed), preset=gltf,
   retiring procedural checker-panel room.
   Blocked: PCCM parallax-corrected cubemap probe itself,
   env_diffuse/env_specular ktx2 (area+point stand-ins,
   point at asset Point node bevy (3.49,1.83,-3.56)),
   UI excluded.
   Inner slab GLB via hb_geometry; run cwd = this dir. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/bevy_asset_files.ml";;

let header = {|
# Bevy examples/3d/pccm.rs semantic copy (MIT/Apache):
# inner chrome cuboid half (5,1,2) at bevy (0,-4,-2.5),
# camera bevy (0,0,4)->(0,-2.5,0), probe scale 10.01.
# TRUE asset (audit B flip): outer_cube.glb Cube node
# preset=gltf, pinned bevy_asset_files fetch size+md5,
# never committed, licence unregistered in that repo;
# checker-panel room proxy retired.
# Blocked: PCCM cubemap probe, env ktx2 (area/point
# stand-ins), UI excluded. Line3 2026-12-31: upstream
# camera restored; registered traced --no-fast --spp 2
# (tools/preview/traced_examples.txt + render workflow):
# --fast denoise smears the chrome slab reflection into
# grey bands, traced reflects the checker labels sharp.
# Regenerate: (cd examples/pccm && ocaml gen.ml)
# Run: ocaml tools/humanoc.ml render --project
#   examples/pccm/pccm.humanoc --out build/examples/pccm
#   --spp 2 --size 854x480 --frames 150 --fps 30
#   --render pccm.gif
schema=humanoc-project/1
character_id=62
topology=bevy-pccm/1
params_hash=pccm
rig=none
camera=0,-4,0:0,0,-2.5:45
ground=false
light=area:0,0.5,4.4:0,0.5,-4:1,0.97,0.92:250:5,5
light=point:3.49,3.56,1.83:1,1,1:109:0.2
light=point:0,-2.5,3:0.9,0.94,1:100:0.2
exposure=-0.2
part=inner_cube:inner_cube.glb:chrome:1,1,1
mat=inner_cube;metallic=1;roughness=0
part=outer_cube:outer_cube.glb@Cube:gltf:1,1,1
|}

let () =
  Bevy_asset_files.fetch "pccm_example"
    [ ("outer_cube.glb", 87528, "7f982af9ba449ce4c2cd7cec01b703f1") ];
  Hb_geometry.box_scene "inner_cube.glb" (0., 2.5, -4.) (10., 4., 2.) 0.;
  let oc = open_out "pccm.humanoc" in
  output_string oc (String.sub header 1 (String.length header - 1));
  close_out oc;
  print_endline "pccm: outer_cube true asset + inner slab ready"
