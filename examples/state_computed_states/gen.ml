(* Bevy examples/state/computed_states.rs (MIT/Apache upstream) -> GLB parts.
   AppState Menu | InGame{paused,turbo} (4 combos, 2x2 grid)
   + TutorialState; computed InGame/TurboMode/IsPaused/
   Tutorial derived via add_computed_state; movement speed
   100, turbo 300; Space pause, T turbo (kept across pause,
   lost on menu), Esc menu; tutorial instructions differ
   paused vs not. Button colours 0.15/0.25/pressed green.
   Visualisation: blocks=bodies/systems/states/plugins,
   bars=flow/time, colour+height encode the semantics named
   per part below; scene Z-up, camera/light in state_computed_states.humanoc.
   BLOCKED / excluded (registered, not faked):
   - UI buttons/text, keyboard, sprite asset: excluded;
   - derived states as upper blocks with connector bars.
   Parts are GLB (AGENTS.md default, not OBJ) via
   tools/hb_geometry.ml (hb_geometry); run cwd=this dir: (cd examples/state_computed_states && ocaml gen.ml)
   Generated .glb are gitignored, regenerated every render. *)
#use "../../tools/hb_geometry.ml";;

let () =
  (* ground slab (visualisation plinth, not upstream) *)
  Hb_geometry.box_scene "base.glb" (0.000, 0.000, -0.160) (10.200, 3.600, 0.320) 0.0;
  (* AppState::Menu (Esc returns here) *)
  Hb_geometry.box_scene "menu.glb" (-3.900, 0.000, 1.100) (1.600, 0.700, 2.200) 0.0;
  (* AppState::InGame{paused,turbo} combo *)
  Hb_geometry.box_scene "ingame_run.glb" (-1.200, 0.000, 0.750) (1.350, 0.700, 1.350) 0.0;
  (* AppState::InGame{paused,turbo} combo *)
  Hb_geometry.box_scene "ingame_turbo.glb" (0.350, 0.000, 0.750) (1.350, 0.700, 1.350) 0.0;
  (* AppState::InGame{paused,turbo} combo *)
  Hb_geometry.box_scene "ingame_paused.glb" (-1.200, 0.000, 2.300) (1.350, 0.700, 1.350) 0.0;
  (* AppState::InGame{paused,turbo} combo *)
  Hb_geometry.box_scene "ingame_paused_turbo.glb" (0.350, 0.000, 2.300) (1.350, 0.700, 1.350) 0.0;
  (* ComputedStates derived state *)
  Hb_geometry.box_scene "computed_ingame.glb" (2.000, 0.000, 2.900) (1.200, 0.700, 0.800) 0.0;
  (* ComputedStates derived state *)
  Hb_geometry.box_scene "computed_turbo.glb" (3.350, 0.000, 2.900) (1.200, 0.700, 0.800) 0.0;
  (* ComputedStates derived state *)
  Hb_geometry.box_scene "computed_ispaused.glb" (2.000, 0.000, 2.900) (1.200, 0.700, 0.800) 0.0;
  (* ComputedStates derived state *)
  Hb_geometry.box_scene "computed_tutorial.glb" (3.350, 0.000, 2.900) (1.200, 0.700, 0.800) 0.0;
  (* TutorialState toggle (menu checkbox) *)
  Hb_geometry.box_scene "tutorial_state.glb" (2.700, 0.000, 1.550) (2.500, 0.700, 0.850) 0.0;
  (* SPEED 100 movement *)
  Hb_geometry.box_scene "speed_100.glb" (2.000, 0.000, 0.550) (1.100, 0.700, 0.700) 0.0;
  (* TURBO_SPEED 300 *)
  Hb_geometry.box_scene "speed_300.glb" (3.500, 0.000, 0.550) (1.100, 0.700, 1.100) 0.0;
  (* Play -> InGame{paused:false,turbo:false} *)
  Hb_geometry.box_scene "enter_game_shaft.glb" (-2.500, 0.000, 1.100) (1.000, 0.700, 0.120) 0.0;
  (* Play -> InGame{paused:false,turbo:false} *)
  Hb_geometry.box_scene "enter_game_head.glb" (-2.000, 0.000, 1.100) (0.340, 0.500, 0.340) 45.0;
  print_endline "state_computed_states: 15 glb parts written"
