(* Bevy examples/app/plugin_group.rs (MIT/Apache upstream) -> GLB parts.
   HelloWorldPlugins PluginGroup = PluginGroupBuilder
   .add(PrintHelloPlugin).add(PrintWorldPlugin), each adds
   an Update system info!-ing hello / world; added beside
   DefaultPlugins (commented disable/add_before variant
   shown dim).
   Visualisation: blocks=bodies/systems/states/plugins,
   bars=flow/time, colour+height encode the semantics named
   per part below; scene Z-up, camera/light in app_plugin_group.humanoc.
   BLOCKED / excluded (registered, not faked):
   - Log text output: no bob surface. Commented-out group
   - modification is not executed upstream; dim ghost only.
   Parts are GLB (AGENTS.md default, not OBJ) via
   tools/hb_geometry.ml (hb_geometry cuboid); run cwd=this dir: (cd examples/app_plugin_group && ocaml gen.ml)
   Generated .glb are gitignored, regenerated every render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;

let () =
  (* ground slab (visualisation plinth, not upstream) *)
  Hb_geometry.box_scene "base.glb" (0.000, 0.000, -0.160) (10.200, 3.600, 0.320) 0.0;
  (* DefaultPlugins group *)
  Hb_geometry.box_scene "default_plugins.glb" (-3.500, 0.000, 1.500) (1.900, 0.700, 2.600) 0.0;
  (* HelloWorldPlugins (PluginGroupBuilder) *)
  Hb_geometry.box_scene "hello_world_group_top.glb" (1.200, 0.000, 3.400) (5.600, 0.700, 0.140) 0.0;
  (* HelloWorldPlugins (PluginGroupBuilder) *)
  Hb_geometry.box_scene "hello_world_group_bot.glb" (1.200, 0.000, 0.200) (5.600, 0.700, 0.140) 0.0;
  (* HelloWorldPlugins (PluginGroupBuilder) *)
  Hb_geometry.box_scene "hello_world_group_left.glb" (-1.600, 0.000, 1.800) (0.140, 0.700, 3.200) 0.0;
  (* HelloWorldPlugins (PluginGroupBuilder) *)
  Hb_geometry.box_scene "hello_world_group_right.glb" (4.000, 0.000, 1.800) (0.140, 0.700, 3.200) 0.0;
  (* PrintHelloPlugin -> print_hello_system *)
  Hb_geometry.box_scene "hello_plugin.glb" (-0.200, 0.000, 1.800) (1.700, 0.700, 2.200) 0.0;
  (* PrintWorldPlugin -> print_world_system *)
  Hb_geometry.box_scene "world_plugin.glb" (2.000, 0.000, 1.800) (1.700, 0.700, 2.200) 0.0;
  (* info!("hello") every Update *)
  Hb_geometry.box_scene "hello_log.glb" (-0.200, 0.000, 3.250) (1.200, 0.700, 0.350) 0.0;
  (* info!("world") every Update *)
  Hb_geometry.box_scene "world_log.glb" (2.000, 0.000, 3.250) (1.200, 0.700, 0.350) 0.0;
  (* commented .disable::<PrintWorldPlugin>() (not run) *)
  Hb_geometry.box_scene "disabled_ghost.glb" (4.100, 0.000, 0.700) (1.200, 0.700, 1.000) 0.0;
  (* detail batch1: labels (ledger claimed them, preview had
     none), white neon front plane *)
  Stroke_scene.text "white" (-4.283, -0.48, 1.320) (0.179, 0., 0.) (0., 0., 0.270) 0.035 "DEFAULT";
  Stroke_scene.text "white" (0.415, -0.48, 3.620) (0.251, 0., 0.) (0., 0., 0.380) 0.035 "GROUP";
  Stroke_scene.text "white" (-0.785, -0.48, 1.620) (0.234, 0., 0.) (0., 0., 0.350) 0.035 "HELLO";
  Stroke_scene.text "white" (1.415, -0.48, 1.620) (0.234, 0., 0.) (0., 0., 0.350) 0.035 "WORLD";
  Stroke_scene.text "white" (3.776, -0.48, 0.580) (0.173, 0., 0.) (0., 0., 0.260) 0.035 "OFF";
  Printf.printf "app_plugin_group: %d glb parts written\n" (11 + Stroke_scene.count ())
