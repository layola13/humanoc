(* Bevy examples/input/gamepad_rumble.rs (MIT/Apache upstream) -> GLB parts.
   Upstream: North=strong_motor(0.1) 5s, East=MAX 5s,
   South=weak_motor(0.25) 0.5s, West=custom(0.5,0.25) 5s,
   Start=Stop. Replay: four face tiles shake in x with
   amplitude = rumble intensity (East largest, South
   smallest); white Start tile is the Stop request.
   SCRIPTED REPLAY, not real interaction: see input_gamepad_rumble.humanoc
   header. Parts are GLB (AGENTS.md default, not OBJ)
   via hb_geometry (tools/hb_geometry.ml -> hb_cli geometry); run with cwd = this directory;
   generated .glb parts are gitignored, regenerated
   every render. *)
#use "../../tools/hb_geometry.ml";;

let () =
  Hb_geometry.box_scene "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Hb_geometry.box_scene "north_strong_0_1.glb" (0., 0., 2.9) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "east_max.glb" (1.5, 0., 1.9) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "south_weak_0_25.glb" (0., 0., 0.9) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "west_custom.glb" (-1.5, 0., 1.9) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "start_stop.glb" (-2.9, 0., 0.9) (0.85, 0.22, 0.85) 0.;
  print_endline "input_gamepad_rumble: 6 glb parts written"
