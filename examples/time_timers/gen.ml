(* Bevy examples/time/timers.rs (MIT/Apache upstream) -> GLB parts.
   Countdown resource: main_timer 20s Once, percent_trigger
   4s Repeating printing percent complete (20/40/60/80%)
   then pausing itself when main finishes; entity
   PrintOnCompletionTimer 5s Once component prints when
   just_finished. Bars proportional to durations.
   Visualisation: blocks=bodies/systems/states/plugins,
   bars=flow/time, colour+height encode the semantics named
   per part below; scene Z-up, camera/light in time_timers.humanoc.
   BLOCKED / excluded (registered, not faked):
   - Log text output: no bob surface; durations to scale
   - (20s bar = 8 units), percent ticks marked.
   Parts are GLB (AGENTS.md default, not OBJ) via
   hb_geometry (tools/hb_geometry.ml glue); run cwd=this dir: (cd examples/time_timers && ocaml gen.ml)
   Generated .glb are gitignored, regenerated every render. *)
#use "../../tools/hb_geometry.ml";;

let () =
  (* ground slab (visualisation plinth, not upstream) *)
  Hb_geometry.box_scene "base.glb" (0.000, 0.000, -0.160) (10.200, 3.600, 0.320) 0.0;
  (* main_timer 20s Once (Countdown resource) *)
  Hb_geometry.box_scene "main_timer.glb" (0.000, 0.000, 2.900) (8.000, 0.700, 0.550) 0.0;
  (* percent_trigger 4s Repeating: prints 20/40/60/80%, then pauses *)
  Hb_geometry.box_scene "percent_tick_0.glb" (-2.400, 0.000, 2.900) (0.120, 0.700, 0.950) 0.0;
  (* percent_trigger 4s Repeating: prints 20/40/60/80%, then pauses *)
  Hb_geometry.box_scene "percent_tick_1.glb" (-0.800, 0.000, 2.900) (0.120, 0.700, 0.950) 0.0;
  (* percent_trigger 4s Repeating: prints 20/40/60/80%, then pauses *)
  Hb_geometry.box_scene "percent_tick_2.glb" (0.800, 0.000, 2.900) (0.120, 0.700, 0.950) 0.0;
  (* percent_trigger 4s Repeating: prints 20/40/60/80%, then pauses *)
  Hb_geometry.box_scene "percent_tick_3.glb" (2.400, 0.000, 2.900) (0.120, 0.700, 0.950) 0.0;
  (* percent_trigger 4s Repeating: prints 20/40/60/80%, then pauses *)
  Hb_geometry.box_scene "percent_tick_4.glb" (4.000, 0.000, 2.900) (0.120, 0.700, 0.950) 0.0;
  (* percent_trigger 4s Repeating (one period shown x2 scale) *)
  Hb_geometry.box_scene "percent_trigger.glb" (-2.400, 0.000, 1.800) (3.200, 0.700, 0.500) 0.0;
  (* entity PrintOnCompletionTimer 5s Once component *)
  Hb_geometry.box_scene "entity_timer.glb" (-3.000, 0.000, 0.800) (2.000, 0.700, 0.550) 0.0;
  (* main finished -> percent_trigger.pause() *)
  Hb_geometry.box_scene "paused_end.glb" (4.150, 0.000, 1.800) (0.900, 0.700, 1.100) 0.0;
  print_endline "time_timers: 10 glb parts written"
