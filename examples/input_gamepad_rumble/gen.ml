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
#use "../../tools/stroke_scene.ml";;

let () =
  Hb_geometry.box_scene "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Hb_geometry.box_scene "north_strong_0_1.glb" (0., 0., 2.9) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "east_max.glb" (1.5, 0., 1.9) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "south_weak_0_25.glb" (0., 0., 0.9) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "west_custom.glb" (-1.5, 0., 1.9) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "start_stop.glb" (-2.9, 0., 0.9) (0.85, 0.22, 0.85) 0.;
  (* Similarity redo (docs/SIMILARITY.md input B, line5): stroke
     semantic labels naming every part/mechanism + caption,
     breaking the unlabeled-block cap; dark on bright parts,
     white neon else. Each stroke segment is its own part. *)
  Stroke_scene.text "white" (-0.644, -0.450, 3.420) (0.172, 0., 0.) (0., 0., 0.260) 0.035 "STRONG";
  Stroke_scene.text "dark" (-0.450, -0.450, 2.790) (0.145, 0., 0.) (0., 0., 0.220) 0.035 "N 0.1";
  Stroke_scene.text "white" (1.191, -0.450, 1.770) (0.172, 0., 0.) (0., 0., 0.260) 0.035 "MAX";
  Stroke_scene.text "white" (2.362, -0.450, 1.770) (0.158, 0., 0.) (0., 0., 0.240) 0.035 "EAST";
  Stroke_scene.text "dark" (-0.356, -0.450, 0.790) (0.145, 0., 0.) (0., 0., 0.220) 0.035 "0.25";
  Stroke_scene.text "white" (-1.006, -0.450, 0.360) (0.158, 0., 0.) (0., 0., 0.240) 0.035 "WEAK SOUTH";
  Stroke_scene.text "white" (-1.995, -0.450, 1.790) (0.132, 0., 0.) (0., 0., 0.200) 0.035 "CUSTOM";
  Stroke_scene.text "white" (-3.350, -0.450, 1.500) (0.145, 0., 0.) (0., 0., 0.220) 0.035 "START";
  Stroke_scene.text "dark" (-3.320, -0.450, 0.770) (0.172, 0., 0.) (0., 0., 0.260) 0.035 "STOP";
  Stroke_scene.text "white" (-1.890, -1.550, 0.020) (0.211, 0., 0.) (0., 0., 0.320) 0.035 "GAMEPAD RUMBLE";
  Printf.printf "input_gamepad_rumble: %d glb parts written\n" (6 + Stroke_scene.count ())
