(* Bevy examples/app/headless.rs (MIT/Apache upstream) -> GLB parts.
   ScheduleRunnerPlugin without windowing: first app
   run_once() (hello_world_system once), second app
   run_loop(1/60 s) with counter printing every 60 ticks;
   LogPlugin disabled in second app (global once).
   Visualisation: blocks=bodies/systems/states/plugins,
   bars=flow/time, colour+height encode the semantics named
   per part below; scene Z-up, camera/light in app_headless.humanoc.
   BLOCKED / excluded (registered, not faked):
   - bevy_window feature gate / Cargo features: not rendered.
   - 60 fps loop shown as tick bars, print every 60th marked.
   Parts are GLB (AGENTS.md default, not OBJ) via
   tools/hb_geometry.ml (hb_geometry cuboid); run cwd=this dir: (cd examples/app_headless && ocaml gen.ml)
   Generated .glb are gitignored, regenerated every render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;

let () =
  (* ground slab (visualisation plinth, not upstream) *)
  Hb_geometry.box_scene "base.glb" (0.000, 0.000, -0.160) (10.200, 3.600, 0.320) 0.0;
  (* App 1: ScheduleRunnerPlugin::run_once() *)
  Hb_geometry.box_scene "run_once_app.glb" (-3.400, 0.000, 1.300) (1.700, 0.700, 2.200) 0.0;
  (* hello_world_system prints once *)
  Hb_geometry.box_scene "hello_once.glb" (-3.400, 0.000, 2.750) (1.700, 0.700, 0.400) 0.0;
  (* App 2: run_loop(1/60s), LogPlugin disabled *)
  Hb_geometry.box_scene "run_loop_app.glb" (0.200, 0.000, 1.300) (1.700, 0.700, 2.200) 0.0;
  (* counter tick at 60 fps [0] *)
  Hb_geometry.box_scene "loop_tick_0.glb" (1.700, 0.000, 1.900) (0.120, 0.350, 0.420) 0.0;
  (* counter tick at 60 fps [1] *)
  Hb_geometry.box_scene "loop_tick_1.glb" (1.940, 0.000, 1.900) (0.120, 0.350, 0.420) 0.0;
  (* counter tick at 60 fps [2] *)
  Hb_geometry.box_scene "loop_tick_2.glb" (2.180, 0.000, 1.900) (0.120, 0.350, 0.420) 0.0;
  (* counter tick at 60 fps [3] *)
  Hb_geometry.box_scene "loop_tick_3.glb" (2.420, 0.000, 1.900) (0.120, 0.350, 0.420) 0.0;
  (* counter tick at 60 fps [4] *)
  Hb_geometry.box_scene "loop_tick_4.glb" (2.660, 0.000, 1.900) (0.120, 0.350, 0.420) 0.0;
  (* counter tick at 60 fps [5] *)
  Hb_geometry.box_scene "loop_tick_5.glb" (2.900, 0.000, 1.900) (0.120, 0.350, 0.420) 0.0;
  (* counter tick at 60 fps [6] *)
  Hb_geometry.box_scene "loop_tick_6.glb" (3.140, 0.000, 1.900) (0.120, 0.350, 0.420) 0.0;
  (* counter tick at 60 fps [7] *)
  Hb_geometry.box_scene "loop_tick_7.glb" (3.380, 0.000, 1.900) (0.120, 0.350, 0.420) 0.0;
  (* counter tick at 60 fps [8] *)
  Hb_geometry.box_scene "loop_tick_8.glb" (3.620, 0.000, 1.900) (0.120, 0.350, 0.420) 0.0;
  (* counter tick at 60 fps [9] *)
  Hb_geometry.box_scene "loop_tick_9.glb" (3.860, 0.000, 1.900) (0.120, 0.350, 0.420) 0.0;
  (* counter tick at 60 fps [10] *)
  Hb_geometry.box_scene "loop_tick_10.glb" (4.100, 0.000, 1.900) (0.120, 0.350, 0.420) 0.0;
  (* counter tick at 60 fps [11] *)
  Hb_geometry.box_scene "loop_tick_11.glb" (4.340, 0.000, 1.900) (0.120, 0.350, 0.420) 0.0;
  (* prints count when count % 60 == 0 *)
  Hb_geometry.box_scene "print_60.glb" (1.700, 0.000, 2.750) (0.500, 0.700, 0.500) 0.0;
  (* no windowing / no renderer plugins *)
  Hb_geometry.box_scene "no_window.glb" (-1.600, 0.000, 0.350) (8.600, 0.700, 0.140) 0.0;
  (* Similarity redo (docs/SIMILARITY.md): stroke labels so the
     encoding reads from the frame (no-label cap), white neon
     on the front plane; each stroke segment is its own part. *)
  Stroke_scene.text "white" (-1.333, -0.48, 3.350) (0.264, 0., 0.) (0., 0., 0.400) 0.035 "HEADLESS";
  Stroke_scene.text "white" (-4.047, -0.48, 1.120) (0.264, 0., 0.) (0., 0., 0.400) 0.035 "ONCE";
  Stroke_scene.text "white" (-0.447, -0.48, 1.120) (0.264, 0., 0.) (0., 0., 0.400) 0.035 "LOOP";
  Stroke_scene.text "white" (2.263, -0.48, 1.280) (0.238, 0., 0.) (0., 0., 0.360) 0.035 "TICKS";
  Stroke_scene.text "white" (2.100, -0.48, 2.580) (0.200, 0., 0.) (0., 0., 0.300) 0.035 "60";
  Printf.printf "app_headless: %d glb parts written\n" (18 + Stroke_scene.count ())
