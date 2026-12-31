(* Bevy examples/app/logs.rs (MIT/Apache upstream) -> GLB parts.
   LogPlugin default; log_system emits trace/debug/info/
   warn/error (trace+debug filtered by default); *_once
   variants fire once per call site (10 info_once in loop);
   once! expensive block; P key panics; Text 'Press P'.
   Visualisation: blocks=bodies/systems/states/plugins,
   bars=flow/time, colour+height encode the semantics named
   per part below; scene Z-up, camera/light in app_logs.humanoc.
   BLOCKED / excluded (registered, not faked):
   - Log output/RUST_LOG filter, keyboard, UI text: excluded;
   - filtered levels dim/short, once variants smaller, panic
   - as red block.
   Parts are GLB (AGENTS.md default, not OBJ) via
   tools/hb_geometry.ml (hb_geometry cuboid); run cwd=this dir: (cd examples/app_logs && ocaml gen.ml)
   Generated .glb are gitignored, regenerated every render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;

let () =
  (* ground slab (visualisation plinth, not upstream) *)
  Hb_geometry.box_scene "base.glb" (0.000, 0.000, -0.160) (10.200, 3.600, 0.320) 0.0;
  (* log_system trace (trace/debug filtered by default) *)
  Hb_geometry.box_scene "level_trace.glb" (-4.000, 0.000, 0.350) (0.720, 0.700, 0.700) 0.0;
  (* log_system debug (trace/debug filtered by default) *)
  Hb_geometry.box_scene "level_debug.glb" (-3.050, 0.000, 0.450) (0.720, 0.700, 0.900) 0.0;
  (* log_system info (trace/debug filtered by default) *)
  Hb_geometry.box_scene "level_info.glb" (-2.100, 0.000, 0.900) (0.720, 0.700, 1.800) 0.0;
  (* log_system warn (trace/debug filtered by default) *)
  Hb_geometry.box_scene "level_warn.glb" (-1.150, 0.000, 1.150) (0.720, 0.700, 2.300) 0.0;
  (* log_system error (trace/debug filtered by default) *)
  Hb_geometry.box_scene "level_error.glb" (-0.200, 0.000, 1.400) (0.720, 0.700, 2.800) 0.0;
  (* trace_once: once per call site *)
  Hb_geometry.box_scene "once_trace.glb" (-4.000, 0.000, 3.250) (0.550, 0.700, 0.500) 0.0;
  (* debug_once: once per call site *)
  Hb_geometry.box_scene "once_debug.glb" (-3.050, 0.000, 3.250) (0.550, 0.700, 0.500) 0.0;
  (* info_once: once per call site *)
  Hb_geometry.box_scene "once_info.glb" (-2.100, 0.000, 3.250) (0.550, 0.700, 0.500) 0.0;
  (* warn_once: once per call site *)
  Hb_geometry.box_scene "once_warn.glb" (-1.150, 0.000, 3.250) (0.550, 0.700, 0.500) 0.0;
  (* error_once: once per call site *)
  Hb_geometry.box_scene "once_error.glb" (-0.200, 0.000, 3.250) (0.550, 0.700, 0.500) 0.0;
  (* info_once! in for i in 0..10 (per call site) [0] *)
  Hb_geometry.box_scene "info_once_loop_0.glb" (0.900, 0.000, 0.800) (0.090, 0.700, 0.420) 0.0;
  (* info_once! in for i in 0..10 (per call site) [1] *)
  Hb_geometry.box_scene "info_once_loop_1.glb" (1.200, 0.000, 0.800) (0.090, 0.700, 0.420) 0.0;
  (* info_once! in for i in 0..10 (per call site) [2] *)
  Hb_geometry.box_scene "info_once_loop_2.glb" (1.500, 0.000, 0.800) (0.090, 0.700, 0.420) 0.0;
  (* info_once! in for i in 0..10 (per call site) [3] *)
  Hb_geometry.box_scene "info_once_loop_3.glb" (1.800, 0.000, 0.800) (0.090, 0.700, 0.420) 0.0;
  (* info_once! in for i in 0..10 (per call site) [4] *)
  Hb_geometry.box_scene "info_once_loop_4.glb" (2.100, 0.000, 0.800) (0.090, 0.700, 0.420) 0.0;
  (* info_once! in for i in 0..10 (per call site) [5] *)
  Hb_geometry.box_scene "info_once_loop_5.glb" (2.400, 0.000, 0.800) (0.090, 0.700, 0.420) 0.0;
  (* info_once! in for i in 0..10 (per call site) [6] *)
  Hb_geometry.box_scene "info_once_loop_6.glb" (2.700, 0.000, 0.800) (0.090, 0.700, 0.420) 0.0;
  (* info_once! in for i in 0..10 (per call site) [7] *)
  Hb_geometry.box_scene "info_once_loop_7.glb" (3.000, 0.000, 0.800) (0.090, 0.700, 0.420) 0.0;
  (* info_once! in for i in 0..10 (per call site) [8] *)
  Hb_geometry.box_scene "info_once_loop_8.glb" (3.300, 0.000, 0.800) (0.090, 0.700, 0.420) 0.0;
  (* info_once! in for i in 0..10 (per call site) [9] *)
  Hb_geometry.box_scene "info_once_loop_9.glb" (3.600, 0.000, 0.800) (0.090, 0.700, 0.420) 0.0;
  (* once! expensive computation block *)
  Hb_geometry.box_scene "once_block.glb" (2.200, 0.000, 1.900) (1.500, 0.700, 1.000) 0.0;
  (* panic_on_p: KeyP -> panic! *)
  Hb_geometry.box_scene "panic_p.glb" (4.000, 0.000, 1.400) (1.100, 0.700, 2.400) 0.0;
  (* Similarity redo (docs/SIMILARITY.md): stroke labels so the
     encoding reads from the frame (no-label cap), white neon
     on the front plane; each stroke segment is its own part. *)
  Stroke_scene.text "white" (-4.532, -0.48, 0.780) (0.172, 0., 0.) (0., 0., 0.260) 0.035 "TRACE";
  Stroke_scene.text "white" (-3.582, -0.48, 1.180) (0.172, 0., 0.) (0., 0., 0.260) 0.035 "DEBUG";
  Stroke_scene.text "white" (-2.520, -0.48, 1.880) (0.172, 0., 0.) (0., 0., 0.260) 0.035 "INFO";
  Stroke_scene.text "white" (-1.570, -0.48, 2.380) (0.172, 0., 0.) (0., 0., 0.260) 0.035 "WARN";
  Stroke_scene.text "white" (-0.732, -0.48, 2.880) (0.172, 0., 0.) (0., 0., 0.260) 0.035 "ERROR";
  Stroke_scene.text "white" (-2.650, -0.48, 3.620) (0.224, 0., 0.) (0., 0., 0.340) 0.035 "ONCE";
  Stroke_scene.text "white" (1.620, -0.48, 1.780) (0.145, 0., 0.) (0., 0., 0.220) 0.035 "ONCE X10";
  Stroke_scene.text "white" (3.484, -0.48, 1.250) (0.165, 0., 0.) (0., 0., 0.260) 0.035 "PANIC";
  Printf.printf "app_logs: %d glb parts written\n" (23 + Stroke_scene.count ())
