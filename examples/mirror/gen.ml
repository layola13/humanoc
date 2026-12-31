(* Bevy examples/3d/mirror.rs -> GLB parts (MIT/Apache upstream).
   Semantics copied, scaled 1/50 (upstream units are metres at
   orbit distance 500): mirror plane 300x150 at bevy (-25,75,0)
   rot_x(-90deg) facing -z; green Circle r=200 at (-25,0,0);
   animated Fox.glb at (-50,0,-100) with NO upstream scale
   (the model's centimetre units are treated as metres, so
   the fox stands ~60 units tall against the 150-tall mirror;
   scaled 1/50 here that is transform scale 0.02, ~1.2 tall);
   directional light 5000 lux from (-85,16,-200) looking at
   (-50,0,100); main camera orbit start
   normalize(-2,1,-2)*500 looking at (-25,20,0), fov 45.
   Bevy y-up -> bob z-up: (x,y,z)->(x,-z,y); geometry below is
   already scene z-up (mirror wall x in [-3.5,2.5], y=0,
   z in [0,3]; ground disc r=4 at (-0.5,0,0); fox at
   (-1,2,0), its mirror image at (-1,-2,0)).
   This script also writes mirror.humanoc (bloom_3d precedent)
   and fetches the real Fox.glb pinned+verified
   (tools/bevy_asset.ml, same pin as animated_mesh; model
   PixelMannen CC0-1.0, rigging/animation tomkranis
   CC-BY-4.0, glTF conversion AsoboStudio and scurest
   CC-BY-4.0; credit in docs/GLTF_ASSETS.md), never committed.
   2026-12-30 hard-flaw redo (user: true reflection / true Fox
   asset, no box-fox proxy): the former low-poly box fox and
   its refl_* box parts are removed. Both the fox and its
   mirror image are the real Fox.glb node via preset=gltf;
   the image is the same asset under a true reflection
   transform across the mirror plane y=0 (pos y negated,
   scale y negated -- chirality flips exactly as in a real
   mirror, which upstream's reflected camera + invert_culling
   also produces), seen through a thin glass plane
   (alpha=0.75) so the reflection reads sharp, not tinted
   away. The green ground disc already extends behind the
   plane, so the reflected ground is real geometry too.
   Approximations / blocked (also in the .humanoc header):
   - MIRROR MECHANISM DIFFERS: upstream renders the scene with
     a second reflected camera to a texture and samples it
     screen-space in an ExtendedMaterial shader. bob project
     form has no render-target/second-camera/screen-space
     shader surface (blocked, not faked), and bob metal
     presets give no sharp planar reflection of diffuse
     geometry (probe-verified: chrome reflects env/lights
     only, aluminum/steel blur the fox to a faint smudge).
     So the mirror world upstream renders is real mirrored
     geometry behind glass -- same image, different
     mechanism; no oblique near-clip / culling subtleties.
   - Fox skin/clip: bob load() imports no skin/clip, so the
     fox stands in bind pose; upstream plays the fox
     animation (blocked, never claimed imported).
   - mouse orbit camera + MoveCamera/MoveFox UI: static
     project; camera snapshot is orbited to the right-front
     so the fox and its mirror image separate on screen (at
     the exact start the reflection hides behind the fox);
     UI excluded per AGENTS.md. Directional 5000 lux -> sun
     5000/998 = 5.01 plus a soft area fill as the default
     ambient stand-in; clear colour = Bevy default
     srgb(43,44,47) background.
   Parts are GLB (AGENTS.md default, not OBJ) via
   tools/hb_geometry.ml (hb_cli geometry); run with cwd =
   this directory: (cd examples/mirror && ocaml gen.ml)
   Generated .glb parts are gitignored, regenerated every
   render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/bevy_asset.ml";;
let header = {|
# Bevy examples/3d/mirror.rs semantic copy (MIT/Apache-2.0
# bevy), scaled 1/50: mirror plane 300x150 at bevy (-25,75,0)
# rot_x(-90) facing the camera, green Circle r=200 ground,
# animated Fox.glb at (-50,0,-100) unscaled upstream (cm
# units as metres), directional light 5000 lux from
# (-85,16,-200)->(-50,0,100), camera orbit start
# normalize(-2,1,-2)*500 -> target (-25,20,0) fov 45.
# Bevy Y-up -> bob Z-up: (x,y,z)->(x,-z,y); orbit-start camera
# maps to (-6.67,6.67,3.33)->(-0.5,0,0.4).
# 2026-12-30 hard-flaw redo: TRUE Fox.glb (pinned+verified
# fetch in gen.ml, CC0/CC-BY-4.0, docs/GLTF_ASSETS.md) via
# preset=gltf at scene (-1,2,0) scale 0.02 (= upstream
# unscaled / 50), replacing the box-fox proxy; mirror image
# = same real asset under a true reflection transform
# across y=0 (pos/scale y negated, chirality flipped as in
# a real mirror) behind a thin glass plane alpha=0.75, so
# the reflection is sharp. Sun 5.01 = 5000/998 (was 2.5)
# + area 150 ambient fill; ground CSS GREEN 0,0.45,0.
# Approximations / blocked (project form = preset+colour):
# - MIRROR MECHANISM: upstream second reflected camera +
#   render-target texture + screen-space ExtendedMaterial
#   shader is BLOCKED (no such surface in bob project form),
#   and bob metal presets give no sharp planar reflection of
#   diffuse geometry (probe: chrome env/lights only,
#   aluminum/steel faint blur). Mirror image = mirrored real
#   Fox.glb geometry behind a bob glass plane: the mirror
#   world upstream renders, as real geometry. Same image,
#   different mechanism; no near-clip/culling issues.
# - Fox skin/clip not imported by bob load(): bind pose
#   stands, upstream fox animation blocked.
# - mouse orbit + MoveCamera/MoveFox UI: static project,
#   camera orbited to the right-front so fox and mirror
#   image separate (at exact start the reflection hides
#   behind the fox); UI excluded per AGENTS.md.
# - Detail pass line4 2026-12-31 (batch D): thin matte
#   frame border around the mirror plane so its extent
#   reads against the dark clear colour; reflection fox
#   inside the frame. Present: true Fox + mirrored true
#   asset, green disc, sun 5000/998. Missing/blocked:
#   reflected-camera RTT mechanism, fox clip, orbit/UI.
# Regenerate: (cd examples/mirror && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/mirror/mirror.humanoc \
#     --out build/examples/mirror --fast --size 854x480 \
#     --frames 150 --fps 30 --render mirror.gif
schema=humanoc-project/1
character_id=16
topology=bevy-mirror/1
params_hash=mirror
rig=none
ground=false
camera=-4.2,5.4,2.2:-0.9,0.2,0.8:45
light=sun:-0.55,0.75,-0.35:1,0.98,0.94:5.01
light=area:-7,2,7:-0.7,0,0.5:0.94,0.96,1:150:8,4
background=0.169,0.173,0.184:1.7
exposure=0.25
part=mirror_plane:mirror_plane.glb:glass:0.96,0.97,0.98
mat=mirror_plane;alpha=0.75
part=frame_top:frame_top.glb:matte:0.5,0.52,0.55
part=frame_bottom:frame_bottom.glb:matte:0.5,0.52,0.55
part=frame_left:frame_left.glb:matte:0.5,0.52,0.55
part=frame_right:frame_right.glb:matte:0.5,0.52,0.55
part=ground:ground.glb:matte:0,0.45,0
mat=ground;metallic=0;roughness=1
part=fox:Fox.glb@fox:gltf:1,1,1
transform=fox;pos=-1,2,0;scale=0.02,0.02,0.02
part=refl_fox:Fox.glb@fox:gltf:1,1,1
transform=refl_fox;pos=-1,-2,0;scale=0.02,-0.02,0.02
|}

let () =
  Hb_geometry.box_scene "mirror_plane.glb" (-0.5, 0., 1.5)
    (6., 0.06, 3.) 0.;
  (* mirror frame: thin steel border so the mirror extent
     reads against the dark clear colour (detail pass) *)
  Hb_geometry.box_scene "frame_top.glb" (-0.5, 0., 3.04) (6.16, 0.1, 0.08) 0.;
  Hb_geometry.box_scene "frame_bottom.glb" (-0.5, 0., 0.04) (6.16, 0.1, 0.08) 0.;
  Hb_geometry.box_scene "frame_left.glb" (-3.54, 0., 1.5) (0.08, 0.1, 3.08) 0.;
  Hb_geometry.box_scene "frame_right.glb" (2.54, 0., 1.5) (0.08, 0.1, 3.08) 0.;
  Hb_geometry.disc_scene "ground.glb" (-0.5, 0., -0.02) 4. 0.04 48;
  Bevy_asset.fetch "assets/models/animated"
    [ ("Fox.glb", 162852, "bb9a8a062c578f4e7531a979ab7d922d") ];
  let oc = open_out "mirror.humanoc" in
  output_string oc (String.sub header 1 (String.length header - 1));
  close_out oc;
  print_endline "mirror: mirror_plane.glb + ground.glb + Fox.glb ready"
