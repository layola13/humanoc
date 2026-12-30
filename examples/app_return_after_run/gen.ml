(* Bevy examples/app/return_after_run.rs (MIT/Apache upstream) -> GLB parts.
   println before App::run(), windowed app (title 'Close
   the window to return...', Update system logs), then
   println after run() returns on window close.
   Visualisation: blocks=bodies/systems/states/plugins,
   bars=flow/time, colour+height encode the semantics named
   per part below; scene Z-up, camera/light in app_return_after_run.humanoc.
   BLOCKED / excluded (registered, not faked):
   - winit window/event loop, iOS/Web never-return caveat:
   - platform excluded; main() timeline as three blocks with
   - return arrow.
   Parts are GLB (AGENTS.md default, not OBJ) via
   tools/hb_geometry.ml (hb_geometry cuboid); run cwd=this dir: (cd examples/app_return_after_run && ocaml gen.ml)
   Generated .glb are gitignored, regenerated every render. *)
#use "../../tools/hb_geometry.ml";;

let () =
  (* ground slab (visualisation plinth, not upstream) *)
  Hb_geometry.box_scene "base.glb" (0.000, 0.000, -0.160) (10.200, 3.600, 0.320) 0.0;
  (* println! Running Bevy App (before run) *)
  Hb_geometry.box_scene "before.glb" (-3.600, 0.000, 1.200) (1.800, 0.700, 1.600) 0.0;
  (* App::run() windowed (close to return) *)
  Hb_geometry.box_scene "window_app_top.glb" (0.000, 0.000, 3.400) (3.400, 0.700, 0.140) 0.0;
  (* App::run() windowed (close to return) *)
  Hb_geometry.box_scene "window_app_bot.glb" (0.000, 0.000, 0.400) (3.400, 0.700, 0.140) 0.0;
  (* App::run() windowed (close to return) *)
  Hb_geometry.box_scene "window_app_left.glb" (-1.700, 0.000, 1.900) (0.140, 0.700, 3.000) 0.0;
  (* App::run() windowed (close to return) *)
  Hb_geometry.box_scene "window_app_right.glb" (1.700, 0.000, 1.900) (0.140, 0.700, 3.000) 0.0;
  (* system (Update): info! Logging from Bevy App *)
  Hb_geometry.box_scene "update_log.glb" (0.000, 0.000, 1.900) (2.200, 0.700, 0.450) 0.0;
  (* window close -> run() returns *)
  Hb_geometry.box_scene "return_arrow_shaft.glb" (2.250, 0.000, 1.200) (0.900, 0.700, 0.120) 0.0;
  (* window close -> run() returns *)
  Hb_geometry.box_scene "return_arrow_head.glb" (2.700, 0.000, 1.200) (0.340, 0.500, 0.340) 45.0;
  (* println! back in main function *)
  Hb_geometry.box_scene "after.glb" (3.700, 0.000, 1.200) (1.800, 0.700, 1.600) 0.0;
  print_endline "app_return_after_run: 10 glb parts written"
