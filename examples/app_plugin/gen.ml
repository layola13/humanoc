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
   tools/glb.ml; run cwd=this dir: (cd examples/app_plugin && ocaml gen.ml)
   Generated .glb are gitignored, regenerated every render. *)
#use "../../tools/glb.ml";;

let () =
  (* ground slab (visualisation plinth, not upstream) *)
  Glb.write_box "base.glb" (0.000, 0.000, -0.160) (10.200, 3.600, 0.320) 0.0;
  (* PrintMessagePlugin::build(app) *)
  Glb.write_box "plugin_top.glb" (-2.200, 0.000, 3.300) (4.600, 0.700, 0.140) 0.0;
  (* PrintMessagePlugin::build(app) *)
  Glb.write_box "plugin_bot.glb" (-2.200, 0.000, 0.100) (4.600, 0.700, 0.140) 0.0;
  (* PrintMessagePlugin::build(app) *)
  Glb.write_box "plugin_left.glb" (-4.500, 0.000, 1.700) (0.140, 0.700, 3.200) 0.0;
  (* PrintMessagePlugin::build(app) *)
  Glb.write_box "plugin_right.glb" (0.100, 0.000, 1.700) (0.140, 0.700, 3.200) 0.0;
  (* PrintMessageState resource (message+timer) *)
  Glb.write_box "state_resource.glb" (-3.200, 0.000, 1.700) (1.500, 0.700, 2.000) 0.0;
  (* print_message_system (Update) *)
  Glb.write_box "print_system.glb" (-1.100, 0.000, 1.700) (1.500, 0.700, 2.000) 0.0;
  (* Timer 1s Repeating finished -> info!(message) [0] *)
  Glb.write_box "timer_tick_0.glb" (1.200, 0.000, 2.600) (0.090, 0.700, 0.420) 0.0;
  (* Timer 1s Repeating finished -> info!(message) [1] *)
  Glb.write_box "timer_tick_1.glb" (1.950, 0.000, 2.600) (0.090, 0.700, 0.420) 0.0;
  (* Timer 1s Repeating finished -> info!(message) [2] *)
  Glb.write_box "timer_tick_2.glb" (2.700, 0.000, 2.600) (0.090, 0.700, 0.420) 0.0;
  (* Timer 1s Repeating finished -> info!(message) [3] *)
  Glb.write_box "timer_tick_3.glb" (3.450, 0.000, 2.600) (0.090, 0.700, 0.420) 0.0;
  (* Timer 1s Repeating finished -> info!(message) [4] *)
  Glb.write_box "timer_tick_4.glb" (4.200, 0.000, 2.600) (0.090, 0.700, 0.420) 0.0;
  (* "This is an example plugin" printed *)
  Glb.write_box "message_0.glb" (1.200, 0.000, 1.500) (0.550, 0.700, 0.350) 0.0;
  (* "This is an example plugin" printed *)
  Glb.write_box "message_1.glb" (1.950, 0.000, 1.500) (0.550, 0.700, 0.350) 0.0;
  (* "This is an example plugin" printed *)
  Glb.write_box "message_2.glb" (2.700, 0.000, 1.500) (0.550, 0.700, 0.350) 0.0;
  (* "This is an example plugin" printed *)
  Glb.write_box "message_3.glb" (3.450, 0.000, 1.500) (0.550, 0.700, 0.350) 0.0;
  (* "This is an example plugin" printed *)
  Glb.write_box "message_4.glb" (4.200, 0.000, 1.500) (0.550, 0.700, 0.350) 0.0;
  (* App + DefaultPlugins + PrintMessagePlugin *)
  Glb.write_box "app_block.glb" (3.200, 0.000, 0.550) (2.600, 0.700, 0.700) 0.0;
  print_endline "app_plugin: 18 glb parts written"
