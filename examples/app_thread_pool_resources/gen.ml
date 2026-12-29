(* Bevy examples/app/thread_pool_resources.rs (MIT/Apache upstream) -> GLB parts.
   DefaultPlugins.set(TaskPoolPlugin{ task_pool_options:
   with_num_threads(4) }): internal task pool capped at
   4 threads. Four equal thread columns.
   Visualisation: blocks=bodies/systems/states/plugins,
   bars=flow/time, colour+height encode the semantics named
   per part below; scene Z-up, camera/light in app_thread_pool_resources.humanoc.
   BLOCKED / excluded (registered, not faked):
   - Thread pool / parallel executor: no bob surface (hb
   - serial-first); columns are schematic, not real threads.
   Parts are GLB (AGENTS.md default, not OBJ) via
   tools/glb.ml; run cwd=this dir: (cd examples/app_thread_pool_resources && ocaml gen.ml)
   Generated .glb are gitignored, regenerated every render. *)
#use "../../tools/glb.ml";;

let () =
  (* ground slab (visualisation plinth, not upstream) *)
  Glb.write_box "base.glb" (0.000, 0.000, -0.160) (10.200, 3.600, 0.320) 0.0;
  (* App + DefaultPlugins.set(TaskPoolPlugin) *)
  Glb.write_box "app.glb" (-3.900, 0.000, 1.500) (1.600, 0.700, 2.600) 0.0;
  (* task pool thread (with_num_threads(4)) *)
  Glb.write_box "thread_0.glb" (-1.600, 0.000, 1.500) (1.150, 0.700, 3.000) 0.0;
  (* task pool thread (with_num_threads(4)) *)
  Glb.write_box "thread_1.glb" (-0.050, 0.000, 1.500) (1.150, 0.700, 3.000) 0.0;
  (* task pool thread (with_num_threads(4)) *)
  Glb.write_box "thread_2.glb" (1.500, 0.000, 1.500) (1.150, 0.700, 3.000) 0.0;
  (* task pool thread (with_num_threads(4)) *)
  Glb.write_box "thread_3.glb" (3.050, 0.000, 1.500) (1.150, 0.700, 3.000) 0.0;
  (* pool size = 4 *)
  Glb.write_box "cap_bar.glb" (0.700, 0.000, 3.300) (6.400, 0.700, 0.300) 0.0;
  print_endline "app_thread_pool_resources: 7 glb parts written"
