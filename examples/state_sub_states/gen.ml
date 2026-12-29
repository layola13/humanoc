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
   tools/glb.ml; run cwd=this dir: (cd examples/state_sub_states && ocaml gen.ml)
   Generated .glb are gitignored, regenerated every render. *)
#use "../../tools/glb.ml";;

let () =
  (* ground slab (visualisation plinth, not upstream) *)
  Glb.write_box "base.glb" (0.000, 0.000, -0.160) (10.200, 3.600, 0.320) 0.0;
  (* AppState::Menu (Play 0.15) *)
  Glb.write_box "menu.glb" (-3.900, 0.000, 1.500) (1.700, 0.700, 2.400) 0.0;
  (* Play -> InGame, sub-state created *)
  Glb.write_box "to_game_shaft.glb" (-2.550, 0.000, 1.500) (0.900, 0.700, 0.120) 0.0;
  (* Play -> InGame, sub-state created *)
  Glb.write_box "to_game_head.glb" (-2.100, 0.000, 1.500) (0.340, 0.500, 0.340) 45.0;
  (* AppState::InGame *)
  Glb.write_box "ingame_top.glb" (0.600, 0.000, 3.300) (4.800, 0.700, 0.140) 0.0;
  (* AppState::InGame *)
  Glb.write_box "ingame_bot.glb" (0.600, 0.000, 0.100) (4.800, 0.700, 0.140) 0.0;
  (* AppState::InGame *)
  Glb.write_box "ingame_left.glb" (-1.800, 0.000, 1.700) (0.140, 0.700, 3.200) 0.0;
  (* AppState::InGame *)
  Glb.write_box "ingame_right.glb" (3.000, 0.000, 1.700) (0.140, 0.700, 3.200) 0.0;
  (* IsPaused::Running (movement+colour run) *)
  Glb.write_box "sub_running.glb" (-0.500, 0.000, 1.700) (1.700, 0.700, 2.000) 0.0;
  (* IsPaused::Paused (paused screen, DespawnOnExit) *)
  Glb.write_box "sub_paused.glb" (1.700, 0.000, 1.700) (1.700, 0.700, 2.000) 0.0;
  (* Space toggle_pause (run_if InGame) *)
  Glb.write_box "toggle_shaft.glb" (0.600, 0.000, 2.900) (0.500, 0.700, 0.120) 0.0;
  (* Space toggle_pause (run_if InGame) *)
  Glb.write_box "toggle_head.glb" (0.850, 0.000, 2.900) (0.340, 0.500, 0.340) 45.0;
  (* sub-state destroyed on exit to Menu *)
  Glb.write_box "despawn_note.glb" (3.900, 0.000, 0.800) (1.600, 0.700, 1.200) 0.0;
  print_endline "state_sub_states: 13 glb parts written"
