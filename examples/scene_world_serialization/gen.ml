(* Bevy examples/scene/world_serialization.rs (MIT/Apache
   upstream) -> GLB parts + scene_world_serialization.humanoc.
   Upstream semantics: Startup runs save_world_system,
   load_world_system, infotext_system; Update runs log_system
   + panic_on_fail. Types: ComponentA {x,y} (Reflect+Component),
   ComponentB {value: String, _time_since_startup: Duration
   skip_serializing, FromWorld sets value "Default Value" and
   time from Time resource}, ResourceA {score: u32}
   (Reflect+Resource). load_world_system spawns DynamicWorldRoot
   (asset_server.load("serialized_worlds/load_scene_example
   .scn.ron")), Camera3d at (1,1,1) looking at (0,0.25,0),
   DirectionalLight looking_to (0,-1,-1). save_world_system
   builds a fresh World: entity "joe" = ComponentB{value:
   "hello"} + ComponentA{x:1,y:2} + Transform::IDENTITY +
   Name("joe") + WorldAssetRoot(FlightHelmet.gltf#Scene0);
   second entity ComponentA{x:3,y:4}; ResourceA{score:1};
   DynamicWorld::from_world_with + serialize (RON) logged and
   written via IoTaskPool to load_scene_example-new.scn.ron.
   log_system logs Changed<ComponentA> and newly added
   ResourceA; infotext is UI text; panic_on_fail panics if the
   world asset fails to load.
   Humanoc form: load-file slab (left) -> world plinth with the
   two entities and resource (centre) -> saved-file slab
   (right), arrow tubes for load/save flow, RON line bars on
   the file slabs, component chips on the entities (chip
   heights encode ComponentA x/y), helmet dome+visor stand-in
   for the FlightHelmet asset root on "joe". Clip "flow"
   swings the save arrow. Camera widened from upstream
   (1,1,1) so the whole flow fits; directional light -> sun
   with Bevy dir (0,-1,-1) mapped (x,y,z)->(x,-z,y).
   BLOCKED (registered, not faked):
   - Reflection registration is prohibited by AGENTS.md
     (no-reflection rule; X-macro list macros instead):
     Reflect derives / AppTypeRegistry not copied.
   - RON serialize/deserialize, DynamicWorld/DynamicWorldRoot
     spawning + hot reload, asset loading: no bob/project
     surface; file slabs + line bars only.
   - FlightHelmet is the real CC0 asset (pinned fetch, licence
     registry in docs/GLTF_ASSETS.md), per-node gltf parts.
   - IoTaskPool async file write, Changed<T> change
     detection/logging, panic_on_fail, UI infotext: no
     surface / UI excluded.
   Parts are GLB (AGENTS.md default, not OBJ) via
   tools/hb_geometry.ml (hb_geometry); run cwd=this dir:
   (cd examples/scene_world_serialization && ocaml gen.ml)
   Generated .glb are gitignored, regenerated every render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/bevy_asset.ml";;

(* Geometry via hb_geometry (hb_cli geometry): box_part =
   cuboid, tube = tube-round (round section, per-point
   radius, capped), sphere = sphere-uv. Specs are in scene
   Z-up coords; no mesh data is generated in OCaml. *)
type v3 = float * float * float
type mesh =
  | Tube of v3 list * float list * int
  | Sphere of v3 * float

let tube pts radii segs = Tube (pts, radii, segs)
let sphere centre r = Sphere (centre, r)

let write_mesh name = function
  | Tube (pts, radii, segs) ->
      Hb_geometry.tube_round_scene (name ^ ".glb") pts radii segs
  | Sphere (centre, r) ->
      Hb_geometry.sphere_scene (name ^ ".glb") centre r 20 14

let parts : string list ref = ref []
let part name mat colour bone =
  parts := Printf.sprintf "part=%s:%s.glb:%s:%s%s" name name mat colour
             (match bone with None -> "" | Some b -> ":" ^ b) :: !parts
let box_part name centre size mat colour bone =
  Hb_geometry.box_scene (name ^ ".glb") centre size 0.0; part name mat colour bone
let mesh_part name m mat colour bone =
  write_mesh name m; part name mat colour bone

let header = {|# Bevy examples/scene/world_serialization.rs (MIT/Apache
# upstream). Similarity redo line5: upstream frame only --
# Camera3d (1,1,1)->(0,0.25,0) (bob (1,-1,1)->(0,0,0.25)),
# DirectionalLight looking_to (0,-1,-1) -> sun 5 calibrated,
# Bevy ClearColor bg, real FlightHelmet (CC0, pinned fetch via
# tools/bevy_asset.ml, per-node gltf parts) at identity as the
# WorldAssetRoot on entity "joe". Flow-diagram slabs removed.
# BLOCKED (registered, not faked):
# - Reflection registration prohibited (AGENTS.md no-reflection
#   rule): Reflect/AppTypeRegistry not copied.
# - RON (de)serialization, DynamicWorldRoot spawn/hot-reload,
#   asset loading: no bob/project surface.
# - IoTaskPool async write, Changed<T> logging, panic_on_fail,
#   UI infotext: no surface / UI excluded.
# Regenerate: (cd examples/scene_world_serialization && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/scene_world_serialization/scene_world_serialization.humanoc \
#     --out build/examples/scene_world_serialization --fast --size 854x480 \
#     --frames 150 --fps 30 --render scene_world_serialization.gif
schema=humanoc-project/1
character_id=702
topology=bevy-scene-world-serialization/1
params_hash=scene_world_serialization
rig=none
ground=false
camera=1,-1,1:0,0,0.25:45
light=sun:0,0.707,-0.707:1,1,1:5
light=area:0.8,-1.2,1.2:0,0,0.25:1,1,1:18:1.2,0.8
background=0.169,0.173,0.184:1.7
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
part=hose_low:FlightHelmet.gltf@Hose_low:gltf:1,1,1
part=rubber_wood_low:FlightHelmet.gltf@RubberWood_low:gltf:1,1,1
part=glass_plastic_low:FlightHelmet.gltf@GlassPlastic_low:gltf:1,1,1
part=metal_parts_low:FlightHelmet.gltf@MetalParts_low:gltf:1,1,1
part=leather_parts_low:FlightHelmet.gltf@LeatherParts_low:gltf:1,1,1
part=lenses_low:FlightHelmet.gltf@Lenses_low:gltf:1,1,1
|}

let file_slab name cx colour ron_lines =
  box_part name (cx, 0.45, 1.45) (2.1, 0.3, 2.9) "plastic" colour None;
  for i = 0 to ron_lines - 1 do
    let w = 1.5 -. 0.35 *. float (i mod 3) in
    box_part (Printf.sprintf "%s_ron_%d" name i)
      (cx -. 0.75 +. w /. 2., 0.26, 2.55 -. 0.34 *. float i)
      (w, 0.07, 0.13) "neon" "0.85,0.90,0.95" None
  done

let () =
  Bevy_asset.fetch "assets/models/FlightHelmet"
[
("FlightHelmet.gltf", 18511, "4c28b942352dcfcf6c73fdd3d7023f7e");
("FlightHelmet.bin", 3227148, "df18920bf2ceeb0ebe12418cee17f805");
("FlightHelmet_Materials_GlassPlasticMat_BaseColor.png", 217227, "151577847c706bdc6013e2e2ef57ae80");
("FlightHelmet_Materials_GlassPlasticMat_Normal.png", 248241, "11ab59d7e0498410a5c7f2ca4ffcae05");
("FlightHelmet_Materials_GlassPlasticMat_OcclusionRoughMetal.png", 289819, "ba8e0e0bc13c68fc7ae046b609d31278");
("FlightHelmet_Materials_LeatherPartsMat_BaseColor.png", 313659, "57608f440f2348720a058d9b0bfbb994");
("FlightHelmet_Materials_LeatherPartsMat_Normal.png", 365647, "7c8d21a0e4f7fbdd8a60fd0d2564a53d");
("FlightHelmet_Materials_LeatherPartsMat_OcclusionRoughMetal.png", 335246, "9aba89fa197fbc49d0dc4f8eef6dbdf8");
("FlightHelmet_Materials_LensesMat_BaseColor.png", 244032, "1ecb9b0f5ffd8f622d2232663f082228");
("FlightHelmet_Materials_LensesMat_Normal.png", 1322, "4a3df689dfbc3581bce07631ac441e67");
("FlightHelmet_Materials_LensesMat_OcclusionRoughMetal.png", 183549, "93c3f9c72b405c7cec78644757d55450");
("FlightHelmet_Materials_MetalPartsMat_BaseColor.png", 294185, "3f64bc62c864924468853a9171c8a219");
("FlightHelmet_Materials_MetalPartsMat_Normal.png", 297070, "67cfe304a454c44fcbbbecb859c1241c");
("FlightHelmet_Materials_MetalPartsMat_OcclusionRoughMetal.png", 317273, "81d356505ce1cfb21c842f19fbabf965");
("FlightHelmet_Materials_RubberWoodMat_BaseColor.png", 255194, "194943aa67d8ebd204fcd9da78fbffe9");
("FlightHelmet_Materials_RubberWoodMat_Normal.png", 259025, "b4d62794316e542fecad706dbafed690");
("FlightHelmet_Materials_RubberWoodMat_OcclusionRoughMetal.png", 301613, "fede4016ca9a2693d2c9aa7e357070b5") ];
  let oc = open_out "scene_world_serialization.humanoc" in
  output_string oc header;
  List.iter (fun l -> output_string oc (l ^ "\n")) (List.rev !parts);
  close_out oc;
  Printf.printf "scene_world_serialization: FlightHelmet asset ready\n"
