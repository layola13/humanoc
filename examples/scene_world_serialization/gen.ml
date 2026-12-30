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
   - FlightHelmet glTF asset not available: dome+visor
     stand-in, not the model.
   - IoTaskPool async file write, Changed<T> change
     detection/logging, panic_on_fail, UI infotext: no
     surface / UI excluded.
   Parts are GLB (AGENTS.md default, not OBJ) via
   tools/glb.ml; run cwd=this dir:
   (cd examples/scene_world_serialization && ocaml gen.ml)
   Generated .glb are gitignored, regenerated every render. *)
#use "../../tools/glb.ml";;

let pi = 4.0 *. atan 1.0

type v3 = float * float * float

let add (a, b, c) (d, e, f) : v3 = (a +. d, b +. e, c +. f)
let sub (a, b, c) (d, e, f) : v3 = (a -. d, b -. e, c -. f)
let scale s (a, b, c) : v3 = (s *. a, s *. b, s *. c)
let dot (a, b, c) (d, e, f) = a *. d +. b *. e +. c *. f
let cross (a, b, c) (d, e, f) : v3 =
  (b *. f -. c *. e, c *. d -. a *. f, a *. e -. b *. d)
let norm v =
  let l = sqrt (dot v v) in
  if l < 1e-12 then failwith "degenerate vector" else scale (1. /. l) v

type mesh = { mutable verts : (v3 * v3) list;
              mutable tris : (int * int * int) list; mutable n : int }

let new_mesh () = { verts = []; tris = []; n = 0 }
let vert m p n =
  m.verts <- (p, n) :: m.verts; m.n <- m.n + 1; m.n - 1
let tri m a b c = m.tris <- (a, b, c) :: m.tris
let quad m a b c d = tri m a b c; tri m a c d

let write_mesh name m =
  let vs = Array.of_list (List.rev m.verts) in
  let vol = List.fold_left (fun acc (a, b, c) ->
    let (ax, ay, az) = fst vs.(a) and (bx, by, bz) = fst vs.(b)
    and (cx, cy, cz) = fst vs.(c) in
    acc +. (ax *. (by *. cz -. bz *. cy)
            -. ay *. (bx *. cz -. bz *. cx)
            +. az *. (bx *. cy -. by *. cx)) /. 6.) 0. m.tris in
  let tris = if vol < 0. then List.map (fun (a, b, c) -> (a, c, b)) m.tris
             else m.tris in
  Glb.write (name ^ ".glb") (Array.to_list vs) tris

let tube pts radii segs =
  let m = new_mesh () in
  let pts = Array.of_list pts and radii = Array.of_list radii in
  let np = Array.length pts in
  let tangent i =
    let a = pts.(max 0 (i - 1)) and b = pts.(min (np - 1) (i + 1)) in
    norm (sub b a) in
  let t0 = tangent 0 in
  let seed = if abs_float (dot t0 (0., 0., 1.)) > 0.9
             then (1., 0., 0.) else (0., 0., 1.) in
  let normal = ref (norm (sub seed (scale (dot seed t0) t0))) in
  let rings = Array.init np (fun i ->
    let t = tangent i in
    normal := norm (sub !normal (scale (dot !normal t) t));
    let b = cross t !normal in
    Array.init segs (fun j ->
      let a = 2. *. pi *. float j /. float segs in
      let dir = add (scale (cos a) !normal) (scale (sin a) b) in
      vert m (add pts.(i) (scale radii.(i) dir)) dir)) in
  for i = 0 to np - 2 do
    for j = 0 to segs - 1 do
      let j1 = (j + 1) mod segs in
      quad m rings.(i).(j) rings.(i).(j1) rings.(i + 1).(j1) rings.(i + 1).(j)
    done
  done;
  let cap i flip =
    let t = tangent i in
    let c = vert m pts.(i) (scale flip t) in
    for j = 0 to segs - 1 do
      let j1 = (j + 1) mod segs in
      if flip < 0. then tri m c rings.(i).(j1) rings.(i).(j)
      else tri m c rings.(i).(j) rings.(i).(j1)
    done in
  cap 0 (-1.); cap (np - 1) 1.;
  m

(* lathe profile (radius, height) around Z through [centre];
   profile ordered CCW (bottom cap out, side up, top cap in) *)
let lathe centre profile segs =
  let m = new_mesh () in
  let prof = Array.of_list profile in
  let np = Array.length prof in
  let rings = Array.init np (fun i ->
    let (r, h) = prof.(i) in
    let (r0, h0) = prof.(max 0 (i - 1)) in
    let (r1, h1) = prof.(min (np - 1) (i + 1)) in
    let dr = r1 -. r0 and dh = h1 -. h0 in
    let l = sqrt (dr *. dr +. dh *. dh) in
    let (nr, nh) = if l < 1e-12 then (1., 0.) else (dh /. l, -.dr /. l) in
    Array.init segs (fun j ->
      let a = 2. *. pi *. float j /. float segs in
      let radial = (cos a, sin a, 0.) in
      vert m (add centre (add (scale r radial) (0., 0., h)))
             (add (scale nr radial) (0., 0., nh)))) in
  for i = 0 to np - 2 do
    for j = 0 to segs - 1 do
      let j1 = (j + 1) mod segs in
      quad m rings.(i).(j) rings.(i).(j1) rings.(i + 1).(j1) rings.(i + 1).(j)
    done
  done;
  m

let sphere centre r =
  let rings = 14 in
  let profile = List.init (rings + 1) (fun i ->
    let t = -.pi /. 2. +. pi *. float i /. float rings in
    (r *. cos t, r *. sin t)) in
  lathe centre profile 20

let parts : string list ref = ref []
let part name mat colour bone =
  parts := Printf.sprintf "part=%s:%s.glb:%s:%s%s" name name mat colour
             (match bone with None -> "" | Some b -> ":" ^ b) :: !parts
let box_part name centre size mat colour bone =
  Glb.write_box (name ^ ".glb") centre size 0.0; part name mat colour bone
let mesh_part name m mat colour bone =
  write_mesh name m; part name mat colour bone

let header = {|# Bevy examples/scene/world_serialization.rs (MIT/Apache
# upstream), humanoc form: load_scene_example.scn.ron slab
# (left) -> DynamicWorldRoot world (centre: entity "joe" with
# ComponentB "hello" + ComponentA x=1,y=2 chips + helmet
# stand-in for FlightHelmet WorldAssetRoot, second entity
# ComponentA x=3,y=4, ResourceA score=1) -> saved
# load_scene_example-new.scn.ron slab (right). Arrows = load /
# serialize+save flow; bars on slabs = RON lines. Camera
# widened from upstream (1,1,1)->(0,0.25,0); DirectionalLight
# looking_to (0,-1,-1) -> sun, Bevy (x,y,z)->bob (x,-z,y).
# BLOCKED (registered, not faked):
# - Reflection registration prohibited (AGENTS.md no-reflection
#   rule): Reflect/AppTypeRegistry not copied.
# - RON (de)serialization, DynamicWorldRoot spawn/hot-reload,
#   asset loading: no bob/project surface.
# - FlightHelmet glTF unavailable: dome+visor stand-in.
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
rig=custom
bone=root:-:0,0,0:0,0,1
bone=save_arrow:root:2.2,0,1.5:2.2,0,2.5
clip=flow
clipdecl=flow:5
clippose=flow:save_arrow:0,-4,0:0,4,0
ground=false
background=0.08,0.09,0.11:0.6
camera=0,-12.5,5.4:0,0,1.1:42
light=sun:0,0.707,-0.707:1,1,1:2.2
light=area:0,-7,6:0,0,0.8:1,1,1:700:12,7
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
  box_part "base" (0., 0.3, -0.16) (12.6, 3.6, 0.32)
    "matte" "0.16,0.17,0.20" None;
  (* WORLD_FILE_PATH / NEW_WORLD_FILE_PATH slabs *)
  file_slab "load_file" (-4.6) "0.25,0.45,0.90" 7;
  file_slab "save_file" 4.6 "0.25,0.75,0.40" 7;
  (* load arrow: DynamicWorldRoot spawn into world *)
  mesh_part "load_arrow"
    (tube [ (-3.3, 0., 1.5); (-2.45, 0., 1.5); (-2.45, 0., 1.5);
            (-1.95, 0., 1.5) ] [ 0.09; 0.09; 0.24; 0.01 ] 12)
    "neon" "0.35,0.60,1.0" None;
  (* save arrow: serialize + IoTaskPool write *)
  mesh_part "save_arrow"
    (tube [ (1.95, 0., 1.5); (2.8, 0., 1.5); (2.8, 0., 1.5);
            (3.3, 0., 1.5) ] [ 0.09; 0.09; 0.24; 0.01 ] 12)
    "neon" "0.35,0.95,0.50" (Some "save_arrow");
  (* entity "joe": body block + ComponentB chip ("hello") +
     ComponentA chips (heights ~ x=1, y=2) + helmet stand-in *)
  box_part "entity_joe" (-0.95, 0., 0.75) (1.15, 0.8, 1.5)
    "plastic" "0.90,0.60,0.25" None;
  box_part "joe_component_b" (-0.95, -0.48, 0.45) (0.95, 0.1, 0.34)
    "neon" "0.95,0.85,0.35" None;
  box_part "joe_component_a_x" (-1.28, -0.48, 1.02) (0.3, 0.1, 0.3)
    "neon" "0.40,0.85,0.95" None;
  box_part "joe_component_a_y" (-0.72, -0.48, 1.17) (0.3, 0.1, 0.6)
    "neon" "0.40,0.85,0.95" None;
  mesh_part "helmet_dome" (sphere (-0.95, 0., 1.95) 0.52)
    "ceramic" "0.85,0.85,0.88" None;
  box_part "helmet_visor" (-0.95, -0.42, 1.95) (0.72, 0.22, 0.34)
    "glass" "0.25,0.35,0.45" None;
  (* second entity: ComponentA {x:3, y:4} only *)
  box_part "entity_second" (0.75, 0., 0.55) (1.0, 0.8, 1.1)
    "plastic" "0.55,0.45,0.90" None;
  box_part "second_component_a_x" (0.48, -0.48, 0.85) (0.3, 0.1, 0.9)
    "neon" "0.40,0.85,0.95" None;
  box_part "second_component_a_y" (1.02, -0.48, 1.0) (0.3, 0.1, 1.2)
    "neon" "0.40,0.85,0.95" None;
  (* ResourceA {score: 1}: single score pip on a resource block *)
  box_part "resource_a" (0.75, 0.1, 1.75) (1.0, 0.6, 0.55)
    "plastic" "0.30,0.80,0.55" None;
  mesh_part "resource_score_pip" (sphere (0.75, -0.28, 1.75) 0.16)
    "neon" "0.95,0.95,0.40" None;
  let oc = open_out "scene_world_serialization.humanoc" in
  output_string oc header;
  List.iter (fun l -> output_string oc (l ^ "\n")) (List.rev !parts);
  close_out oc;
  Printf.printf "scene_world_serialization: %d glb parts written\n"
    (List.length !parts)
