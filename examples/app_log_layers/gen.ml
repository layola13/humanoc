(* Bevy examples/app/log_layers.rs (MIT/Apache upstream) -> GLB parts.
   LogPlugin custom_layer (fmt layer with_file + CustomLayer
   printing level/target/name) and fmt_layer override
   (without_time, debug-alt fields, stderr); log_system
   emits error/warn/info(+debug-sigil)/debug/trace.
   Visualisation: blocks=bodies/systems/states/plugins,
   bars=flow/time, colour+height encode the semantics named
   per part below; scene Z-up, camera/light in app_log_layers.humanoc.
   BLOCKED / excluded (registered, not faked):
   - tracing/tracing-subscriber layers + stderr formatting:
   - no bob surface; levels as coloured bars by severity,
   - layers as stacked slabs the bars pass through.
   Parts are GLB (AGENTS.md default, not OBJ) via
   tools/hb_geometry.ml (hb_geometry cuboid); run cwd=this dir: (cd examples/app_log_layers && ocaml gen.ml)
   Generated .glb are gitignored, regenerated every render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;

let () =
  (* ground slab (visualisation plinth, not upstream) *)
  Hb_geometry.box_scene "base.glb" (0.000, 0.000, -0.160) (10.200, 3.600, 0.320) 0.0;
  (* log level error emitted by log_system *)
  Hb_geometry.box_scene "level_error.glb" (-3.600, 0.000, 1.500) (0.800, 0.700, 3.000) 0.0;
  (* log level warn emitted by log_system *)
  Hb_geometry.box_scene "level_warn.glb" (-2.550, 0.000, 1.250) (0.800, 0.700, 2.500) 0.0;
  (* log level info emitted by log_system *)
  Hb_geometry.box_scene "level_info.glb" (-1.500, 0.000, 1.000) (0.800, 0.700, 2.000) 0.0;
  (* log level debug emitted by log_system *)
  Hb_geometry.box_scene "level_debug.glb" (-0.450, 0.000, 0.750) (0.800, 0.700, 1.500) 0.0;
  (* log level trace emitted by log_system *)
  Hb_geometry.box_scene "level_trace.glb" (0.600, 0.000, 0.500) (0.800, 0.700, 1.000) 0.0;
  (* info!(?secret_message) debug-sigil field *)
  Hb_geometry.box_scene "secret_debug.glb" (1.900, 0.000, 1.000) (0.800, 0.700, 2.000) 0.0;
  (* custom_layer: fmt layer with_file(true) *)
  Hb_geometry.box_scene "fmt_layer_slab.glb" (3.400, 0.350, 1.500) (2.000, 0.250, 3.000) 0.0;
  (* CustomLayer on_event: level/target/name *)
  Hb_geometry.box_scene "custom_layer_slab.glb" (3.400, -0.350, 1.500) (2.000, 0.250, 3.000) 0.0;
  (* fmt_layer: without_time + debug_alt + stderr *)
  Hb_geometry.box_scene "fmt_override.glb" (3.400, 0.000, 3.350) (2.200, 0.700, 0.400) 0.0;
  (* Similarity redo (docs/SIMILARITY.md): stroke labels so the
     encoding reads from the frame (no-label cap), white neon
     on the front plane; each stroke segment is its own part. *)
  Stroke_scene.text "white" (-4.214, -0.48, 3.120) (0.198, 0., 0.) (0., 0., 0.300) 0.035 "ERROR";
  Stroke_scene.text "white" (-3.035, -0.48, 2.620) (0.198, 0., 0.) (0., 0., 0.300) 0.035 "WARN";
  Stroke_scene.text "white" (-1.985, -0.48, 2.120) (0.198, 0., 0.) (0., 0., 0.300) 0.035 "INFO";
  Stroke_scene.text "white" (-1.064, -0.48, 1.620) (0.198, 0., 0.) (0., 0., 0.300) 0.035 "DEBUG";
  Stroke_scene.text "white" (-0.014, -0.48, 1.120) (0.198, 0., 0.) (0., 0., 0.300) 0.035 "TRACE";
  Stroke_scene.text "white" (2.509, -0.62, 3.680) (0.238, 0., 0.) (0., 0., 0.360) 0.035 "LAYERS";
  Stroke_scene.text "white" (2.925, -0.62, 1.300) (0.264, 0., 0.) (0., 0., 0.400) 0.035 "FMT";
  Stroke_scene.text "white" (1.355, -0.48, 2.120) (0.145, 0., 0.) (0., 0., 0.220) 0.035 "SECRET";
  Printf.printf "app_log_layers: %d glb parts written\n" (10 + Stroke_scene.count ())
