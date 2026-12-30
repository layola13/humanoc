(* Bevy examples/3d/lightmaps.rs -> GLB parts (MIT/Apache upstream).
   Semantics copied: CornellBox.glb scene (cornell_box red/green/
   grey walls, large_box, small_box, emissive Light quad) lit ONLY
   by baked lightmaps (CornellBox-{Box,Large,Small}.zstd.ktx2,
   lightmap_exposure 250, optional bicubic sampling / deferred
   shading via CLI args), GlobalAmbientLight::NONE, Camera3d at
   bevy (-278,273,800) looking down -Z (no look_at), default fov.
   Asset geometry read from the upstream GLB node/accessor bounds
   (box 553.6x548.8x559.2 centred (-276.8,274.4,-279.6), large box
   centre (-368,165,-351), small (-185,82.5,-169), light quad
   130x105 at (-278,547.9,-279.5) emissive strength 100, wall
   colours grey 0.4 / red 0.5,0,0 / green 0,0.5,0, boxes grey 0.5)
   and rebuilt parametrically, normalised by 548.8 to a unit box;
   the classic Cornell tall/short rotations (15 / -18 degrees,
   0.3-wide boxes) stand in for the asset's baked vertex rotation.
   Equivalence: a lightmap is pre-baked indirect illumination;
   bob path tracing computes the same GI (colour bleeding, soft
   shadows) live from the ceiling area light, so no ktx2 texture,
   UV2 channel or exposure constant is needed -- the baked result
   and the live result are the same physical quantity. This
   script also writes lightmaps.humanoc (bloom_3d precedent).
   Bevy Y-up -> bob Z-up: (x,y,z) -> (x,-z,y); parts below are
   already in bob scene coordinates (box interior x[-0.5,0.5],
   y[-0.5,0.5] back wall at y=0.5, z[0,1]).
   Parts are GLB (AGENTS.md default, not OBJ) via hb_geometry (tools/hb_geometry.ml -> hb_cli geometry);
   run with cwd = this directory: (cd examples/lightmaps && ocaml gen.ml)
   Generated .glb parts are gitignored, regenerated every render. *)
#use "../../tools/hb_geometry.ml";;

let header = {|
# Bevy examples/3d/lightmaps.rs semantic copy (MIT/Apache-2.0
# bevy): CornellBox.glb (grey/red/green walls, large_box,
# small_box, emissive ceiling Light quad) lit only by baked
# lightmaps CornellBox-{Box,Large,Small}.zstd.ktx2 with
# lightmap_exposure=250; GlobalAmbientLight::NONE; camera
# bevy (-278,273,800) looking -Z, default fov 45. Geometry
# normalised by 548.8 to a unit box, colours from the asset
# materials (grey 0.4, red 0.5/0/0, green 0/0.5/0, boxes 0.5).
# Bevy Y-up -> bob Z-up: (x,y,z)->(x,-z,y), so the camera sits
# 800/548.8=1.46 in front of the open face at (0,-1.96,0.5)
# looking +Y; a matte dark backdrop sphere r=12 stands in for
# the default clear colour outside the box (bloom_3d precedent;
# true clear-colour control is blocked). Geometry baked
# into GLB parts by gen.ml (which also writes this file).
# Equivalence / blocked, not faked:
# - Baked lightmap textures (ktx2, UV2, exposure 250, bicubic
#   sampling flag): no texture/lightmap surface in the project
#   form. bob path tracing computes the same indirect light
#   live (GI colour bleeding + soft shadows from the ceiling
#   area light at the Light quad's place/size 0.24x0.19), which
#   is what the lightmap pre-bakes; result is equivalent, the
#   storage mechanism is not reproduced.
# - --deferred shading + Depth/MotionVector/Deferred prepasses
#   and Msaa::Off: renderer-internal, blocked.
# - GlobalAmbientLight::NONE honoured: the area light is the
#   only light declared (no ambient/fill approximation).
# - Emitter quad: neon preset part at the ceiling (bob mat()
#   has no HDR emissive strength 100); the area light just
#   below it does the actual illumination.
# Regenerate: (cd examples/lightmaps && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/lightmaps/lightmaps.humanoc \
#     --out build/examples/lightmaps --fast --size 854x480 \
#     --frames 150 --fps 30 --render lightmaps.gif
schema=humanoc-project/1
character_id=19
topology=bevy-lightmaps/1
params_hash=lightmaps
rig=none
camera=0,-1.96,0.5:0,-0.96,0.5:45
light=area:0,0,0.985:0,0,0:1,0.98,0.95:9:0.24,0.19
part=floor:floor.glb:matte:0.4,0.4,0.4
part=ceiling:ceiling.glb:matte:0.4,0.4,0.4
part=back:back.glb:matte:0.4,0.4,0.4
part=left:left.glb:matte:0.5,0.02,0.02
part=right:right.glb:matte:0.02,0.5,0.02
part=large_box:large_box.glb:matte:0.5,0.5,0.5
part=small_box:small_box.glb:matte:0.5,0.5,0.5
part=emitter:emitter.glb:neon:1,0.99,0.96
part=backdrop:backdrop.glb:matte:0.05,0.05,0.055
|}

let () =
  let oc = open_out "lightmaps.humanoc" in
  output_string oc (String.sub header 1 (String.length header - 1));
  close_out oc;
  (* unit Cornell box, bob coords; walls as thin solid boxes *)
  Hb_geometry.box_scene "floor.glb" (0., 0., -0.01) (1., 1., 0.02) 0.;
  Hb_geometry.box_scene "ceiling.glb" (0., 0., 1.01) (1., 1., 0.02) 0.;
  Hb_geometry.box_scene "back.glb" (0., 0.51, 0.5) (1., 0.02, 1.) 0.;
  Hb_geometry.box_scene "left.glb" (-0.51, 0., 0.5) (0.02, 1., 1.) 0.;
  Hb_geometry.box_scene "right.glb" (0.51, 0., 0.5) (0.02, 1., 1.) 0.;
  (* large_box: bevy centre (-368,165,-351) -> normalised bob
     ((-368+276.8)/548.8, -(-351+279.6)/548.8, 165/548.8)
     = (-0.166, 0.130, 0.300); 165x330x165 -> 0.3x0.3x0.6.
     Rotation about bevy Y = about bob Z: 15 degrees. *)
  Hb_geometry.box_scene "large_box.glb" (-0.166, 0.130, 0.300)
    (0.3, 0.3, 0.6) 15.;
  (* small_box: bevy (-185,82.5,-169) -> (0.167,-0.202,0.150);
     165 cube -> 0.3, rotation -18 degrees. *)
  Hb_geometry.box_scene "small_box.glb" (0.167, -0.202, 0.150)
    (0.3, 0.3, 0.3) (-18.);
  (* emissive Light quad 130x105 -> 0.237x0.191 at ceiling *)
  Hb_geometry.box_scene "emitter.glb" (0., 0., 0.997) (0.237, 0.191, 0.006) 0.;
  Hb_geometry.sphere_ico_scene "backdrop.glb" (0., 0., 0.5) 12. 1;
  print_endline "lightmaps: 9 parts"
