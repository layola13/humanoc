(* Bevy examples/state/states.rs (MIT/Apache upstream) -> GLB parts.
   AppState Menu (default) -> InGame via Play button
   Activate observer; OnEnter(Menu) setup_menu, OnExit
   (Menu) cleanup_menu despawns button, OnEnter(InGame)
   setup_game spawns sprite; movement+change_color only
   run_if in_state(InGame), hover_style only in Menu.
   Button 0.15 grey, hovered 0.25, text 0.9.
   Visualisation: blocks=bodies/systems/states/plugins,
   bars=flow/time, colour+height encode the semantics named
   per part below; scene Z-up, camera/light in state_states.humanoc.
   BLOCKED / excluded (registered, not faked):
   - UI button/text, picking hover, sprite asset, keyboard:
   - excluded; states/gates schematic, colours upstream.
   Parts are GLB (AGENTS.md default, not OBJ) via
   tools/hb_geometry.ml (hb_geometry); run cwd=this dir: (cd examples/state_states && ocaml gen.ml)
   Generated .glb are gitignored, regenerated every render. *)
#use "../../tools/hb_geometry.ml";;

let () =
  (* ground slab (visualisation plinth, not upstream) *)
  Hb_geometry.box_scene "base.glb" (0.000, 0.000, -0.160) (10.200, 3.600, 0.320) 0.0;
  (* AppState::Menu, Play button NORMAL 0.15 *)
  Hb_geometry.box_scene "menu.glb" (-3.200, 0.000, 1.500) (2.600, 0.700, 2.600) 0.0;
  (* Play text 0.9 *)
  Hb_geometry.box_scene "play_label.glb" (-3.200, 0.000, 1.500) (1.400, 0.700, 0.500) 0.0;
  (* hover_style run_if in_state(Menu), hover 0.25 *)
  Hb_geometry.box_scene "hover_gate.glb" (-3.200, 0.000, 3.250) (2.200, 0.700, 0.450) 0.0;
  (* Activate -> NextState InGame (OnExit cleanup) *)
  Hb_geometry.box_scene "activate_shaft.glb" (-1.200, 0.000, 1.500) (1.200, 0.700, 0.120) 0.0;
  (* Activate -> NextState InGame (OnExit cleanup) *)
  Hb_geometry.box_scene "activate_head.glb" (-0.600, 0.000, 1.500) (0.340, 0.500, 0.340) 45.0;
  (* AppState::InGame, sprite spawned OnEnter *)
  Hb_geometry.box_scene "ingame.glb" (1.400, 0.000, 1.500) (2.600, 0.700, 2.600) 0.0;
  (* (movement, change_color) run_if in_state(InGame) SPEED 100 *)
  Hb_geometry.box_scene "movement_gate.glb" (1.400, 0.000, 3.250) (2.600, 0.700, 0.450) 0.0;
  (* Camera2d (Startup setup) *)
  Hb_geometry.box_scene "camera2d.glb" (3.900, 0.000, 1.000) (1.200, 0.700, 1.600) 0.0;
  print_endline "state_states: 9 glb parts written"
