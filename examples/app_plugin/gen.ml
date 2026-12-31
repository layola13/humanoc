(* Bevy examples/app/plugin.rs (MIT/Apache upstream) -> GLB parts.
   Custom PrintMessagePlugin { wait 1s, message } build():
   insert PrintMessageState resource (message + repeating
   1s Timer) and add Update print_message_system; info!
   each time the timer finishes (5 ticks in 5 s video).
   Visualisation: blocks=bodies/systems/states/plugins,
   bars=flow/time, colour+height encode the semantics named
   per part below; scene Z-up, camera/light in app_plugin.humanoc.
   BLOCKED / excluded (registered, not faked):
   - Log output text: no bob surface; message as bars,
   - timer ticks marked per second.
   Parts are GLB (AGENTS.md default, not OBJ) via
   tools/hb_geometry.ml (hb_geometry cuboid); run cwd=this dir: (cd examples/app_plugin && ocaml gen.ml)
   Generated .glb are gitignored, regenerated every render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;

let () =
  (* ground slab (visualisation plinth, not upstream) *)
  Hb_geometry.box_scene "base.glb" (0.000, 0.000, -0.160) (10.200, 3.600, 0.320) 0.0;
  (* PrintMessagePlugin::build(app) *)
  Hb_geometry.box_scene "plugin_top.glb" (-2.200, 0.000, 3.300) (4.600, 0.700, 0.140) 0.0;
  (* PrintMessagePlugin::build(app) *)
  Hb_geometry.box_scene "plugin_bot.glb" (-2.200, 0.000, 0.100) (4.600, 0.700, 0.140) 0.0;
  (* PrintMessagePlugin::build(app) *)
  Hb_geometry.box_scene "plugin_left.glb" (-4.500, 0.000, 1.700) (0.140, 0.700, 3.200) 0.0;
  (* PrintMessagePlugin::build(app) *)
  Hb_geometry.box_scene "plugin_right.glb" (0.100, 0.000, 1.700) (0.140, 0.700, 3.200) 0.0;
  (* PrintMessageState resource (message+timer) *)
  Hb_geometry.box_scene "state_resource.glb" (-3.200, 0.000, 1.700) (1.500, 0.700, 2.000) 0.0;
  (* print_message_system (Update) *)
  Hb_geometry.box_scene "print_system.glb" (-1.100, 0.000, 1.700) (1.500, 0.700, 2.000) 0.0;
  (* Timer 1s Repeating finished -> info!(message) [0] *)
  Hb_geometry.box_scene "timer_tick_0.glb" (1.200, 0.000, 2.600) (0.160, 0.700, 0.500) 0.0;
  (* Timer 1s Repeating finished -> info!(message) [1] *)
  Hb_geometry.box_scene "timer_tick_1.glb" (1.950, 0.000, 2.600) (0.160, 0.700, 0.500) 0.0;
  (* Timer 1s Repeating finished -> info!(message) [2] *)
  Hb_geometry.box_scene "timer_tick_2.glb" (2.700, 0.000, 2.600) (0.160, 0.700, 0.500) 0.0;
  (* Timer 1s Repeating finished -> info!(message) [3] *)
  Hb_geometry.box_scene "timer_tick_3.glb" (3.450, 0.000, 2.600) (0.160, 0.700, 0.500) 0.0;
  (* Timer 1s Repeating finished -> info!(message) [4] *)
  Hb_geometry.box_scene "timer_tick_4.glb" (4.200, 0.000, 2.600) (0.160, 0.700, 0.500) 0.0;
  (* "This is an example plugin" printed *)
  Hb_geometry.box_scene "message_0.glb" (1.200, 0.000, 1.620) (0.500, 0.700, 0.350) 0.0;
  (* "This is an example plugin" printed *)
  Hb_geometry.box_scene "message_1.glb" (1.950, 0.000, 1.620) (0.500, 0.700, 0.350) 0.0;
  (* "This is an example plugin" printed *)
  Hb_geometry.box_scene "message_2.glb" (2.700, 0.000, 1.620) (0.500, 0.700, 0.350) 0.0;
  (* "This is an example plugin" printed *)
  Hb_geometry.box_scene "message_3.glb" (3.450, 0.000, 1.620) (0.500, 0.700, 0.350) 0.0;
  (* "This is an example plugin" printed *)
  Hb_geometry.box_scene "message_4.glb" (4.200, 0.000, 1.620) (0.500, 0.700, 0.350) 0.0;
  (* App + DefaultPlugins + PrintMessagePlugin *)
  Hb_geometry.box_scene "app_block.glb" (3.200, 0.000, 0.550) (2.600, 0.700, 0.700) 0.0;
  (* Similarity redo (docs/SIMILARITY.md): stroke labels so the
     encoding reads from the frame (no-label cap), white neon
     on the front plane; each stroke segment is its own part. *)
  Stroke_scene.text "white" (-3.141, -0.48, 3.520) (0.251, 0., 0.) (0., 0., 0.380) 0.035 "PLUGIN";
  Stroke_scene.text "white" (-3.851, -0.48, 1.520) (0.210, 0., 0.) (0., 0., 0.360) 0.035 "STATE";
  Stroke_scene.text "white" (-1.751, -0.48, 1.520) (0.210, 0., 0.) (0., 0., 0.360) 0.035 "PRINT";
  Stroke_scene.text "white" (1.963, -0.48, 2.980) (0.238, 0., 0.) (0., 0., 0.360) 0.035 "TIMER";
  Stroke_scene.text "white" (2.150, -0.48, 0.920) (0.224, 0., 0.) (0., 0., 0.340) 0.035 "INFO";
  Stroke_scene.text "white" (2.844, -0.48, 0.380) (0.198, 0., 0.) (0., 0., 0.300) 0.035 "APP";
  Printf.printf "app_plugin: %d glb parts written\n" (18 + Stroke_scene.count ())
