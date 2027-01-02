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
   tools/hb_geometry.ml (hb_geometry cuboid); run cwd=this dir: (cd examples/app_thread_pool_resources && ocaml gen.ml)
   Generated .glb are gitignored, regenerated every render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;

let () =
  (* ground slab (visualisation plinth, not upstream) *)
  Hb_geometry.box_scene "base.glb" (0.000, 0.000, -0.160) (10.200, 3.600, 0.320) 0.0;
  (* App + DefaultPlugins.set(TaskPoolPlugin) *)
  Hb_geometry.box_scene "app.glb" (-3.900, 0.000, 1.500) (1.600, 0.700, 2.600) 0.0;
  (* task pool thread (with_num_threads(4)) *)
  Hb_geometry.box_scene "thread_0.glb" (-1.600, 0.000, 1.500) (1.150, 0.700, 3.000) 0.0;
  (* task pool thread (with_num_threads(4)) *)
  Hb_geometry.box_scene "thread_1.glb" (-0.050, 0.000, 1.500) (1.150, 0.700, 3.000) 0.0;
  (* task pool thread (with_num_threads(4)) *)
  Hb_geometry.box_scene "thread_2.glb" (1.500, 0.000, 1.500) (1.150, 0.700, 3.000) 0.0;
  (* task pool thread (with_num_threads(4)) *)
  Hb_geometry.box_scene "thread_3.glb" (3.050, 0.000, 1.500) (1.150, 0.700, 3.000) 0.0;
  (* pool size = 4 *)
  Hb_geometry.box_scene "cap_bar.glb" (0.700, 0.000, 3.300) (6.400, 0.700, 0.300) 0.0;
  (* Similarity redo (docs/SIMILARITY.md): stroke labels so the
     encoding reads from the frame (no-label cap), white neon
     on the front plane; each stroke segment is its own part. *)
  Stroke_scene.text "white" (-4.399, -0.48, 1.300) (0.277, 0., 0.) (0., 0., 0.420) 0.035 "APP";
  Stroke_scene.text "white" (-1.765, -0.48, 1.280) (0.330, 0., 0.) (0., 0., 0.500) 0.035 "1";
  Stroke_scene.text "white" (-0.215, -0.48, 1.280) (0.330, 0., 0.) (0., 0., 0.500) 0.035 "2";
  Stroke_scene.text "white" (1.335, -0.48, 1.280) (0.330, 0., 0.) (0., 0., 0.500) 0.035 "3";
  Stroke_scene.text "white" (2.885, -0.48, 1.280) (0.330, 0., 0.) (0., 0., 0.500) 0.035 "4";
  Stroke_scene.text "white" (-0.730, -0.48, 3.620) (0.251, 0., 0.) (0., 0., 0.380) 0.035 "4 THREADS";
  Printf.printf "app_thread_pool_resources: %d glb parts written\n" (7 + Stroke_scene.count ())
