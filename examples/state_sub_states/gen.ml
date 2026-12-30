(* Bevy examples/state/sub_states.rs (MIT/Apache upstream) -> GLB parts.
   AppState Menu -> InGame; IsPaused sub-state (Running/
   Paused) exists only inside InGame (add_sub_state);
   movement+change_color run_if in_state(Running),
   toggle_pause (Space) run_if in_state(InGame);
   OnEnter(Paused) paused screen, DespawnOnExit(Paused).
   Visualisation: blocks=bodies/systems/states/plugins,
   bars=flow/time, colour+height encode the semantics named
   per part below; scene Z-up, camera/light in state_sub_states.humanoc.
   BLOCKED / excluded (registered, not faked):
   - UI/text/sprite/keyboard: excluded; sub-state nested
   - inside InGame frame.
   Parts are GLB (AGENTS.md default, not OBJ) via
   tools/hb_geometry.ml (hb_geometry); run cwd=this dir: (cd examples/state_sub_states && ocaml gen.ml)
   Generated .glb are gitignored, regenerated every render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;

let () =
  (* ground slab (visualisation plinth, not upstream) *)
  Hb_geometry.box_scene "base.glb" (0.000, 0.000, -0.160) (10.200, 3.600, 0.320) 0.0;
  (* AppState::Menu (Play 0.15) *)
  Hb_geometry.box_scene "menu.glb" (-3.900, 0.000, 1.500) (1.700, 0.700, 2.400) 0.0;
  (* Play -> InGame, sub-state created *)
  Hb_geometry.box_scene "to_game_shaft.glb" (-2.550, 0.000, 1.500) (0.900, 0.700, 0.120) 0.0;
  (* Play -> InGame, sub-state created *)
  Hb_geometry.box_scene "to_game_head.glb" (-2.100, 0.000, 1.500) (0.340, 0.500, 0.340) 45.0;
  (* AppState::InGame *)
  Hb_geometry.box_scene "ingame_top.glb" (0.600, 0.000, 3.300) (4.800, 0.700, 0.140) 0.0;
  (* AppState::InGame *)
  Hb_geometry.box_scene "ingame_bot.glb" (0.600, 0.000, 0.100) (4.800, 0.700, 0.140) 0.0;
  (* AppState::InGame *)
  Hb_geometry.box_scene "ingame_left.glb" (-1.800, 0.000, 1.700) (0.140, 0.700, 3.200) 0.0;
  (* AppState::InGame *)
  Hb_geometry.box_scene "ingame_right.glb" (3.000, 0.000, 1.700) (0.140, 0.700, 3.200) 0.0;
  (* IsPaused::Running (movement+colour run) *)
  Hb_geometry.box_scene "sub_running.glb" (-0.500, 0.000, 1.700) (1.700, 0.700, 2.000) 0.0;
  (* IsPaused::Paused (paused screen, DespawnOnExit) *)
  Hb_geometry.box_scene "sub_paused.glb" (1.700, 0.000, 1.700) (1.700, 0.700, 2.000) 0.0;
  (* Space toggle_pause (run_if InGame) *)
  Hb_geometry.box_scene "toggle_shaft.glb" (0.600, 0.000, 2.900) (0.500, 0.700, 0.120) 0.0;
  (* Space toggle_pause (run_if InGame) *)
  Hb_geometry.box_scene "toggle_head.glb" (0.850, 0.000, 2.900) (0.340, 0.500, 0.340) 45.0;
  (* sub-state destroyed on exit to Menu *)
  Hb_geometry.box_scene "despawn_note.glb" (3.900, 0.000, 0.800) (1.600, 0.700, 1.200) 0.0;
  (* Similarity redo (docs/SIMILARITY.md): stroke labels so the
     encoding reads from the frame (no-label cap), white neon
     on the front plane; each stroke segment is its own part. *)
  Stroke_scene.text "white" (-4.579, -0.48, 1.320) (0.277, 0., 0.) (0., 0., 0.420) 0.035 "MENU";
  Stroke_scene.text "white" (-0.390, -0.48, 3.520) (0.264, 0., 0.) (0., 0., 0.400) 0.035 "INGAME";
  Stroke_scene.text "white" (-1.371, -0.48, 1.520) (0.198, 0., 0.) (0., 0., 0.300) 0.035 "RUNNING";
  Stroke_scene.text "white" (0.858, -0.48, 1.520) (0.224, 0., 0.) (0., 0., 0.340) 0.035 "PAUSED";
  Stroke_scene.text "white" (-0.014, -0.48, 2.480) (0.198, 0., 0.) (0., 0., 0.300) 0.035 "SPACE";
  Stroke_scene.text "white" (3.153, -0.48, 0.620) (0.158, 0., 0.) (0., 0., 0.240) 0.035 "DESPAWN";
  Printf.printf "state_sub_states: %d glb parts written\n" (13 + Stroke_scene.count ())
