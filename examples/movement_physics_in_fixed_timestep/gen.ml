(* Bevy examples/movement/physics_in_fixed_timestep.rs
   (MIT/Apache upstream) -> GLB parts +
   movement_physics_in_fixed_timestep.humanoc.
   Upstream semantics: fixed-timestep physics with render
   interpolation. Player entity (Name "Player", Transform
   scale 0.3, no mesh) carries AccumulatedInput (Vec2 WASD),
   Velocity (Vec3), PhysicalTranslation and
   PreviousPhysicalTranslation; Camera3d is separate and its
   translation is synced to the player's interpolated
   Transform every frame, mouse rotates it (sensitivity
   0.003/0.002, pitch clamped to PI/2-0.01). Schedules:
   PreUpdate clears DidFixedTimestepRunThisFrame,
   FixedPreUpdate sets it, FixedUpdate advance_physics
   (previous = current; current += velocity * fixed delta),
   RunFixedMainLoop BeforeFixedMainLoop: rotate_camera then
   accumulate_input (SPEED 4.0 m/s, input remapped W=-Z,
   rotated by camera, clamp_length_max(1)*SPEED);
   AfterFixedMainLoop: clear_input (only if fixed ran),
   interpolate_rendered_transform (lerp(previous, current,
   overstep_fraction)), translate_camera. Environment: 6x4x10
   = 240 spheres r=0.3, tailwind SKY_200, spacing 3.0 centred
   on origin; DirectionalLight looking_to (-1,-3,0.5); UI
   text "Move the player with WASD / Rotate the camera with
   the mouse".
   Humanoc form: the 240-sphere field at exact upstream
   positions (Bevy (x,y,z) -> bob (x,-z,y)), sun from the
   directional light direction, orange player marker cube
   (upstream player has no mesh; marker registered) swinging
   x=-6..6 on a pendulum bone (translation surface is bone
   rotation only), trail pips every 0.75 units marking fixed
   physics positions the rendered transform interpolates
   between, previous/current ghost markers at the swing ends.
   Camera pulled back from the player position so the field
   is visible (upstream camera sits at the player).
   BLOCKED (registered, not faked):
   - WASD/mouse input, camera rotation/follow: no input or
     camera-animation surface.
   - FixedUpdate/RunFixedMainLoop scheduling, overstep
     interpolation alpha, AccumulatedInput clearing rule: no
     schedule surface offline; encoded as trail pips +
     ghosts + smooth swing only.
   - Player mesh: none upstream; orange cube is a marker.
   - UI text excluded.
   Parts are GLB (AGENTS.md default, not OBJ) via
   hb_geometry primitives via tools/hb_geometry.ml (hb_cli geometry); run cwd=this dir:
   (cd examples/movement_physics_in_fixed_timestep && ocaml gen.ml)
   Generated .glb are gitignored, regenerated every render. *)
#use "../../tools/hb_geometry.ml";;

let pi = 4.0 *. atan 1.0
type v3 = float * float * float
let add (a, b, c) (d, e, f) : v3 = (a +. d, b +. e, c +. f)
let sub (a, b, c) (d, e, f) : v3 = (a -. d, b -. e, c -. f)
let scale k (a, b, c) : v3 = (k *. a, k *. b, k *. c)
let dot (a, b, c) (d, e, f) = a *. d +. b *. e +. c *. f
let cross (a, b, c) (d, e, f) : v3 =
  (b *. f -. c *. e, c *. d -. a *. f, a *. e -. b *. d)
let len v = sqrt (dot v v)
let norm v = scale (1. /. len v) v
let bob (x, y, z) : v3 = (x, -.z, y)

(* A part geometry is a writer: file name -> GLB via
   hb_geometry primitives (hb_cli geometry). *)
type writer = string -> unit

let fmt f = Printf.sprintf "%.9g" f
let tube_writer pts radii segs closed : writer =
  let pts = if closed then pts @ [ List.hd pts ] else pts in
  let radii =
    if closed then radii @ [ List.hd radii ] else radii in
  let points =
    String.concat "|"
      (List.map
         (fun p ->
            let (x, y, z) = Hb_geometry.to_bevy p in
            fmt x ^ ":" ^ fmt y ^ ":" ^ fmt z)
         pts) in
  let radii_s = String.concat "|" (List.map fmt radii) in
  fun out ->
    Hb_geometry.geometry "tube-round" out
      (Some
         (Printf.sprintf "points=%s,radii=%s,resolution=%d"
            points radii_s segs))
      (0., 0., 0.) []
let tube pts radius segs closed =
  tube_writer pts (List.map (fun _ -> radius) pts) segs closed
let lathe (cx, cy, cz) profile segs : writer =
  fun out ->
    Hb_geometry.lathe_scene out (cx, cy)
      (List.map (fun (r, h) -> (r, cz +. h)) profile) segs
let sphere centre r : writer =
  fun out -> Hb_geometry.sphere_scene out centre r 20 14

let parts : string list ref = ref []
let part name mat colour =
  parts := Printf.sprintf "part=%s:%s.glb:%s:%s" name name mat colour
           :: !parts
let box_part name centre size mat colour =
  Hb_geometry.box_scene (name ^ ".glb") centre size 0.0;
  part name mat colour
let mesh_part name (w : writer) mat colour =
  w (name ^ ".glb"); part name mat colour


let sphere centre r rings segs : writer =
  fun out -> Hb_geometry.sphere_scene out centre r segs rings
let part name mat colour bone =
  parts := Printf.sprintf "part=%s:%s.glb:%s:%s%s" name name mat colour
             (match bone with None -> "" | Some b -> ":" ^ b) :: !parts
let box_part name centre size mat colour bone =
  Hb_geometry.box_scene (name ^ ".glb") centre size 0.0;
  part name mat colour bone
let mesh_part name (w : writer) mat colour bone =
  w (name ^ ".glb"); part name mat colour bone

let header = {|# Bevy examples/movement/physics_in_fixed_timestep.rs
# (MIT/Apache upstream), humanoc form: 6x4x10 = 240 spheres
# r=0.3 tailwind SKY_200 spacing 3.0 at exact upstream
# positions, Bevy (x,y,z)->bob (x,-z,y); DirectionalLight
# looking_to (-1,-3,0.5) -> sun. Orange marker cube = player
# (no mesh upstream, Transform scale 0.3) swinging x=-6..6
# (SPEED 4.0 WASD stand-in); trail pips = fixed-step
# PhysicalTranslation positions, ghosts at swing ends =
# Previous/CurrentPhysicalTranslation; rendered Transform
# interpolates between them (lerp by overstep_fraction).
# Camera pulled back (upstream camera sits at the player).
# BLOCKED (registered, not faked):
# - WASD/mouse input, camera rotate/follow: no surface.
# - FixedUpdate/RunFixedMainLoop schedules, interpolation
#   alpha, AccumulatedInput clear rule: no schedule surface.
# - UI text excluded; player cube is a marker only.
# Regenerate: (cd examples/movement_physics_in_fixed_timestep && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/movement_physics_in_fixed_timestep/movement_physics_in_fixed_timestep.humanoc \
#     --out build/examples/movement_physics_in_fixed_timestep --fast --size 854x480 \
#     --frames 150 --fps 30 --render movement_physics_in_fixed_timestep.gif
schema=humanoc-project/1
character_id=703
topology=bevy-movement-physics-fixed-timestep/1
params_hash=movement_physics_in_fixed_timestep
rig=custom
bone=root:-:0,0,0:0,0,1
bone=pivot:root:0,0,-30:0,0,0
bone=player:pivot:0,0,0:0,0,1
clip=physics
clipdecl=physics:5
clippose=physics:pivot:0,-11.537,0:0,11.537,0
ground=false
background=0.08,0.09,0.11:0.6
camera=0,-20,7.5:0,0,0:45
light=sun:-0.316,-0.158,-0.949:1,1,1:2.6
light=area:0,-12,9:0,0,0:1,1,1:900:16,9
|}

let () =
  (* spawn_environment: 6 x 4 x 10 spheres, distance 3.0 *)
  let idx = ref 0 in
  for x = 0 to 5 do
    for y = 0 to 3 do
      for z = 0 to 9 do
        let bx = float x *. 3. -. 7.5 in
        let by = float y *. 3. -. 4.5 in
        let bz = float z *. 3. -. 13.5 in
        (* Bevy (x,y,z) -> bob (x,-z,y) *)
        mesh_part (Printf.sprintf "sphere_%d" !idx)
          (sphere (bx, -.bz, by) 0.3 10 14)
          "plastic" "0.73,0.90,0.99" None;
        incr idx
      done
    done
  done;
  (* fixed-step trail pips along the player's path y=0,z=0 *)
  for i = 0 to 16 do
    let x = -6. +. 0.75 *. float i in
    mesh_part (Printf.sprintf "trail_%d" i)
      (sphere (x, 0., 0.) 0.07 8 10) "neon" "1.0,0.55,0.15" None
  done;
  (* Previous / Current physical translation ghosts *)
  box_part "ghost_previous" (-6., 0., 0.) (0.34, 0.34, 0.34)
    "glass" "1.0,0.75,0.40" None;
  box_part "ghost_current" (6., 0., 0.) (0.34, 0.34, 0.34)
    "glass" "1.0,0.45,0.15" None;
  (* player marker (interpolated rendered Transform) *)
  box_part "player" (0., 0., 0.) (0.42, 0.42, 0.42)
    "neon" "1.0,0.50,0.10" (Some "player");
  let oc = open_out "movement_physics_in_fixed_timestep.humanoc" in
  output_string oc header;
  List.iter (fun l -> output_string oc (l ^ "\n")) (List.rev !parts);
  close_out oc;
  Printf.printf "movement_physics_in_fixed_timestep: %d glb parts written\n"
    (List.length !parts)
