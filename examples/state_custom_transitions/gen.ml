(* Bevy examples/state/custom_transitions.rs (MIT/Apache upstream) -> GLB parts.
   IdentityTransitionsPlugin adds OnReenter/OnReexit
   schedules firing also on identity transitions (default
   OnEnter/OnExit ignore them); AppState Menu->InGame,
   restart button sets NextState to same InGame, tearing
   down and re-setting-up the game (sprite despawn/spawn).
   Visualisation: blocks=bodies/systems/states/plugins,
   bars=flow/time, colour+height encode the semantics named
   per part below; scene Z-up, camera/light in state_custom_transitions.humanoc.
   BLOCKED / excluded (registered, not faked):
   - UI button/sprite/keyboard movement: excluded; identity
   - loop drawn as return bar over InGame.
   Parts are GLB (AGENTS.md default, not OBJ) via
   tools/glb.ml; run cwd=this dir: (cd examples/state_custom_transitions && ocaml gen.ml)
   Generated .glb are gitignored, regenerated every render. *)
#use "../../tools/glb.ml";;

let () =
  (* ground slab (visualisation plinth, not upstream) *)
  Glb.write_box "base.glb" (0.000, 0.000, -0.160) (10.200, 3.600, 0.320) 0.0;
  (* AppState::Menu (Play button 0.15 grey) *)
  Glb.write_box "menu.glb" (-3.600, 0.000, 1.400) (1.800, 0.700, 2.400) 0.0;
  (* OnExit(Menu) cleanup -> OnEnter(InGame) setup *)
  Glb.write_box "to_game_shaft.glb" (-2.050, 0.000, 1.400) (1.100, 0.700, 0.120) 0.0;
  (* OnExit(Menu) cleanup -> OnEnter(InGame) setup *)
  Glb.write_box "to_game_head.glb" (-1.500, 0.000, 1.400) (0.340, 0.500, 0.340) 45.0;
  (* AppState::InGame (sprite + movement 100) *)
  Glb.write_box "ingame.glb" (0.200, 0.000, 1.400) (2.600, 0.700, 2.400) 0.0;
  (* identity transition InGame->InGame *)
  Glb.write_box "identity_loop_top.glb" (0.200, 0.000, 3.150) (2.800, 0.700, 0.160) 0.0;
  (* OnReexit(InGame) teardown_game *)
  Glb.write_box "identity_loop_left.glb" (-1.150, 0.000, 2.550) (0.160, 0.700, 1.100) 0.0;
  (* OnReenter(InGame) setup_game *)
  Glb.write_box "identity_loop_right.glb" (1.550, 0.000, 2.550) (0.160, 0.700, 1.100) 0.0;
  (* restart button: NextState = same InGame *)
  Glb.write_box "restart_button.glb" (3.500, 0.000, 1.900) (1.700, 0.700, 1.200) 0.0;
  (* trigger_game_restart *)
  Glb.write_box "restart_arrow_shaft.glb" (2.150, 0.000, 1.900) (0.900, 0.700, 0.120) 0.0;
  (* trigger_game_restart *)
  Glb.write_box "restart_arrow_head.glb" (1.700, 0.000, 1.900) (0.340, 0.500, 0.340) 45.0;
  (* IdentityTransitionsPlugin<S> *)
  Glb.write_box "plugin_block.glb" (3.500, 0.000, 0.600) (1.900, 0.700, 0.800) 0.0;
  print_endline "state_custom_transitions: 12 glb parts written"
