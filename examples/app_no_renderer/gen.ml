(* Bevy examples/app/no_renderer.rs (MIT/Apache upstream) -> GLB parts.
   DefaultPlugins with RenderPlugin WgpuSettings backends:
   None: empty window, no renderer (CI/integration tests).
   Window frame present, renderer block hollow/grey.
   Visualisation: blocks=bodies/systems/states/plugins,
   bars=flow/time, colour+height encode the semantics named
   per part below; scene Z-up, camera/light in app_no_renderer.humanoc.
   BLOCKED / excluded (registered, not faked):
   - winit window + wgpu backend selection: platform/render
   - surface excluded; shown schematically.
   Parts are GLB (AGENTS.md default, not OBJ) via
   tools/glb.ml; run cwd=this dir: (cd examples/app_no_renderer && ocaml gen.ml)
   Generated .glb are gitignored, regenerated every render. *)
#use "../../tools/glb.ml";;

let () =
  (* ground slab (visualisation plinth, not upstream) *)
  Glb.write_box "base.glb" (0.000, 0.000, -0.160) (10.200, 3.600, 0.320) 0.0;
  (* empty window (DefaultPlugins) *)
  Glb.write_box "window_top.glb" (-1.200, 0.000, 3.400) (5.600, 0.700, 0.140) 0.0;
  (* empty window (DefaultPlugins) *)
  Glb.write_box "window_bot.glb" (-1.200, 0.000, 0.200) (5.600, 0.700, 0.140) 0.0;
  (* empty window (DefaultPlugins) *)
  Glb.write_box "window_left.glb" (-4.000, 0.000, 1.800) (0.140, 0.700, 3.200) 0.0;
  (* empty window (DefaultPlugins) *)
  Glb.write_box "window_right.glb" (1.600, 0.000, 1.800) (0.140, 0.700, 3.200) 0.0;
  (* RenderPlugin backends=None (no renderer) *)
  Glb.write_box "renderer_none.glb" (3.400, 0.000, 1.800) (1.800, 0.700, 2.600) 0.0;
  (* renderer disabled *)
  Glb.write_box "renderer_cross_a.glb" (3.400, 0.000, 1.800) (2.200, 0.500, 0.160) 38.0;
  (* renderer disabled *)
  Glb.write_box "renderer_cross_b.glb" (3.400, 0.000, 1.800) (2.200, 0.500, 0.160) (-38.0);
  (* other DefaultPlugins still run [0] *)
  Glb.write_box "default_plugin_0.glb" (-3.400, 0.000, 0.350) (0.800, 0.700, 0.500) 0.0;
  (* other DefaultPlugins still run [1] *)
  Glb.write_box "default_plugin_1.glb" (-2.300, 0.000, 0.350) (0.800, 0.700, 0.500) 0.0;
  (* other DefaultPlugins still run [2] *)
  Glb.write_box "default_plugin_2.glb" (-1.200, 0.000, 0.350) (0.800, 0.700, 0.500) 0.0;
  (* other DefaultPlugins still run [3] *)
  Glb.write_box "default_plugin_3.glb" (-0.100, 0.000, 0.350) (0.800, 0.700, 0.500) 0.0;
  (* other DefaultPlugins still run [4] *)
  Glb.write_box "default_plugin_4.glb" (1.000, 0.000, 0.350) (0.800, 0.700, 0.500) 0.0;
  print_endline "app_no_renderer: 13 glb parts written"
