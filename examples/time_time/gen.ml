(* Bevy examples/time/time.rs (MIT/Apache upstream) -> GLB parts.
   MinimalPlugins + custom stdin runner: empty line updates,
   f/n/s set Virtual relative_speed 2/1/0.5, p pause, u
   unpause, q quit; Virtual max_delta 5s, Fixed timestep
   1s; PreUpdate prints Real, FixedUpdate prints Fixed,
   Update prints generic (Virtual) delta/elapsed.
   Visualisation: blocks=bodies/systems/states/plugins,
   bars=flow/time, colour+height encode the semantics named
   per part below; scene Z-up, camera/light in time_time.humanoc.
   BLOCKED / excluded (registered, not faked):
   - stdin/console printing: no bob surface; three clocks as
   - columns, speed/pause controls as blocks.
   Parts are GLB (AGENTS.md default, not OBJ) via
   tools/glb.ml; run cwd=this dir: (cd examples/time_time && ocaml gen.ml)
   Generated .glb are gitignored, regenerated every render. *)
#use "../../tools/glb.ml";;

let () =
  (* ground slab (visualisation plinth, not upstream) *)
  Glb.write_box "base.glb" (0.000, 0.000, -0.160) (10.200, 3.600, 0.320) 0.0;
  (* clock: Real (PreUpdate) / Fixed 1s / Virtual max_delta 5s *)
  Glb.write_box "clock_real.glb" (-3.400, 0.000, 1.300) (1.600, 0.700, 2.600) 0.0;
  (* clock: Real (PreUpdate) / Fixed 1s / Virtual max_delta 5s *)
  Glb.write_box "clock_fixed_1s.glb" (-1.400, 0.000, 0.900) (1.600, 0.700, 1.800) 0.0;
  (* clock: Real (PreUpdate) / Fixed 1s / Virtual max_delta 5s *)
  Glb.write_box "clock_virtual.glb" (0.600, 0.000, 1.600) (1.600, 0.700, 3.200) 0.0;
  (* relative_speed 0.5 / 1 / 2 (s/n/f keys) *)
  Glb.write_box "speed_slow_05.glb" (2.200, 0.000, 0.300) (0.800, 0.700, 0.600) 0.0;
  (* relative_speed 0.5 / 1 / 2 (s/n/f keys) *)
  Glb.write_box "speed_normal_1.glb" (3.250, 0.000, 0.600) (0.800, 0.700, 1.200) 0.0;
  (* relative_speed 0.5 / 1 / 2 (s/n/f keys) *)
  Glb.write_box "speed_fast_2.glb" (4.300, 0.000, 1.100) (0.800, 0.700, 2.200) 0.0;
  (* p pause / u unpause Virtual clock *)
  Glb.write_box "pause_gate.glb" (3.200, 0.000, 3.150) (2.600, 0.700, 0.500) 0.0;
  (* custom runner: Enter=update, q=quit *)
  Glb.write_box "stdin_runner.glb" (-1.400, 0.000, 3.350) (5.600, 0.700, 0.300) 0.0;
  print_endline "time_time: 9 glb parts written"
