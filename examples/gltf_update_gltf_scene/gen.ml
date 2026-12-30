(* Bevy examples/gltf/update_gltf_scene.rs semantic copy
   (MIT/Apache upstream): update a scene from a glTF
   file (models/cubes/Cubes.glb) two ways -- spawn the
   scene as a child of another entity and rotate the
   parent (scene follows), and access the scene's own
   entities (by name) to move/rotate them individually.

   humanoc form: procedural Cubes equivalent -- two
   cubes (red, blue) plus a smaller green cube -- on a
   custom skeleton that mirrors both update paths:
   parent bone "scene_parent" swings the whole scene
   (child-of-parent path), while child bones
   cube_red/cube_blue counter-swing individually
   (access-scene-entities path), all really driven by
   bob pose()/bind(). Ground plane + directional light,
   camera three-quarter view. Bevy Y-up -> bob Z-up
   (x,y,z)->(x,-z,y). Parts GLB via hb_geometry (tools/hb_geometry.ml -> hb_cli geometry),
   generated .glb gitignored, cwd = this directory.

   BLOCKED / approximation (registered, not faked):
   - Cubes.glb asset + SceneRoot child spawn / scene
     entity access by Name: no scene-instance surface
     offline; hierarchy is authored as bones directly.
   - Continuous parent rotation: clip swings there-and-
     back (bob clip surface), direction reverses at
     half period instead of seamless rotation. *)
#use "../../tools/hb_geometry.ml";;

let dir = Filename.dirname Sys.argv.(0)
let path f = Filename.concat dir f

let header = {|
# Bevy examples/gltf/update_gltf_scene.rs (MIT/Apache
# upstream): update Cubes.glb scene two ways -- scene as
# child of a rotating parent entity, and accessing the
# scene's entities by name to move them individually.
# humanoc form: procedural red/blue/green cubes on a
# custom skeleton mirroring both paths: scene_parent
# bone swings whole scene, cube bones counter-swing
# individually (bob pose()/bind()). Bevy Y-up -> bob
# Z-up (x,y,z)->(x,-z,y).
# BLOCKED: Cubes asset/scene-instance/name access
# (hierarchy authored as bones), continuous rotation
# (clip swing reverses at half period).
# Regenerate: (cd examples/gltf_update_gltf_scene && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/gltf_update_gltf_scene/gltf_update_gltf_scene.humanoc \
#     --out build/examples/gltf_update_gltf_scene --fast --size 854x480 \
#     --frames 150 --fps 30 --render gltf_update_gltf_scene.gif
|}

let () =
  Hb_geometry.box_scene (path "cube_red.glb") (-1.15, 0., 0.55)
    (1.1, 1.1, 1.1) 0.;
  Hb_geometry.box_scene (path "cube_blue.glb") (1.15, 0., 0.55)
    (1.1, 1.1, 1.1) 0.;
  Hb_geometry.box_scene (path "cube_green.glb") (0., 0., 1.55)
    (0.72, 0.72, 0.72) 24.;
  Hb_geometry.box_scene (path "floor.glb") (0., 0., -0.06)
    (5.4, 3.4, 0.12) 0.;
  let oc = open_out (path "gltf_update_gltf_scene.humanoc") in
  output_string oc (String.sub header 1 (String.length header - 1));
  let line s = output_string oc (s ^ "\n") in
  List.iter line
    [ "schema=humanoc-project/1";
      "character_id=617";
      "topology=bevy-gltf-update-gltf-scene/1";
      "params_hash=gltf_update_gltf_scene";
      "height=1";
      "rig=custom";
      "ground=false";
      "background=0.12,0.12,0.14:0.5";
      "bone=root:-:0,0,0:0,0,1";
      "bone=scene_parent:root:0,0,0:0,0,1";
      "bone=cube_red:scene_parent:-1.15,0,0.1:-1.15,0,1.1";
      "bone=cube_blue:scene_parent:1.15,0,0.1:1.15,0,1.1";
      "bone=cube_green:scene_parent:0,0,1.1:0,0,2.0";
      "clip=update";
      "clipdecl=update:5";
      "clippose=update:scene_parent:0,0,-38:0,0,38";
      "clippose=update:cube_red:0,0,55:0,0,-55";
      "clippose=update:cube_blue:0,0,-55:0,0,55";
      "clippose=update:cube_green:0,0,80:0,0,-80";
      "camera=3.4,-6.4,3.2:0,0,0.7:45";
      "light=sun:0.45,0.75,-0.6:1,1,1:2.2";
      "light=area:0,-4.5,3.5:0,0,0.6:1,1,1:280:5.5,3.5";
      "part=floor:floor.glb:matte:0.32,0.34,0.38:root";
      "part=cube_red:cube_red.glb:plastic:0.88,0.28,0.24:cube_red";
      "part=cube_blue:cube_blue.glb:plastic:0.25,0.45,0.92:cube_blue";
      "part=cube_green:cube_green.glb:plastic:0.30,0.85,0.40:cube_green" ];
  close_out oc;
  print_endline "gltf_update_gltf_scene: parts + humanoc written"
