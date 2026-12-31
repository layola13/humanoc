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
   tools/hb_geometry.ml (hb_geometry cuboid); run cwd=this dir: (cd examples/app_no_renderer && ocaml gen.ml)
   Generated .glb are gitignored, regenerated every render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;

let () =
  (* ground slab (visualisation plinth, not upstream) *)
  Hb_geometry.box_scene "base.glb" (0.000, 0.000, -0.160) (9.400, 3.000, 0.320) 0.0;
  (* empty window (DefaultPlugins) *)
  Hb_geometry.box_scene "window_top.glb" (-1.200, 0.000, 3.400) (5.600, 0.700, 0.140) 0.0;
  (* empty window (DefaultPlugins) *)
  Hb_geometry.box_scene "window_bot.glb" (-1.200, 0.000, 0.200) (5.600, 0.700, 0.140) 0.0;
  (* empty window (DefaultPlugins) *)
  Hb_geometry.box_scene "window_left.glb" (-4.000, 0.000, 1.800) (0.140, 0.700, 3.200) 0.0;
  (* empty window (DefaultPlugins) *)
  Hb_geometry.box_scene "window_right.glb" (1.600, 0.000, 1.800) (0.140, 0.700, 3.200) 0.0;
  (* RenderPlugin backends=None (no renderer) *)
  Hb_geometry.box_scene "renderer_none.glb" (3.400, 0.000, 1.800) (1.800, 0.700, 2.600) 0.0;
  (* renderer disabled *)
  Hb_geometry.bar_scene "renderer_cross_a.glb" (2.650, -0.420, 0.750) (4.150, -0.420, 2.850) 0.115;
  (* renderer disabled *)
  Hb_geometry.bar_scene "renderer_cross_b.glb" (2.650, -0.420, 2.850) (4.150, -0.420, 0.750) 0.115;
  (* other DefaultPlugins still run [0] *)
  Hb_geometry.box_scene "default_plugin_0.glb" (-3.400, 0.000, 0.350) (0.800, 0.700, 0.500) 0.0;
  (* other DefaultPlugins still run [1] *)
  Hb_geometry.box_scene "default_plugin_1.glb" (-2.300, 0.000, 0.350) (0.800, 0.700, 0.500) 0.0;
  (* other DefaultPlugins still run [2] *)
  Hb_geometry.box_scene "default_plugin_2.glb" (-1.200, 0.000, 0.350) (0.800, 0.700, 0.500) 0.0;
  (* other DefaultPlugins still run [3] *)
  Hb_geometry.box_scene "default_plugin_3.glb" (-0.100, 0.000, 0.350) (0.800, 0.700, 0.500) 0.0;
  (* other DefaultPlugins still run [4] *)
  Hb_geometry.box_scene "default_plugin_4.glb" (1.000, 0.000, 0.350) (0.800, 0.700, 0.500) 0.0;
  (* detail batch1: labels (preview had none), white neon;
     NONE sits in front of the red cross (y=-0.62) *)
  Stroke_scene.text "white" (-2.141, -0.48, 3.620) (0.251, 0., 0.) (0., 0., 0.380) 0.035 "WINDOW";
  Stroke_scene.text "white" (-2.298, -0.48, 1.050) (0.251, 0., 0.) (0., 0., 0.380) 0.035 "PLUGINS";
  Stroke_scene.text "white" (2.646, -0.48, 3.300) (0.201, 0., 0.) (0., 0., 0.300) 0.035 "RENDER";
  Stroke_scene.text "white" (2.898, -0.62, 0.620) (0.201, 0., 0.) (0., 0., 0.300) 0.035 "NONE";
  Printf.printf "app_no_renderer: %d glb parts written\n" (13 + Stroke_scene.count ())
