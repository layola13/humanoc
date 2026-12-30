(* Bevy examples/app/without_winit.rs (MIT/Apache upstream) -> GLB parts.
   DefaultPlugins.build().disable::<WinitPlugin>(): runs
   once, no event loop; Update setup_system spawns
   Camera3d::default().
   Visualisation: blocks=bodies/systems/states/plugins,
   bars=flow/time, colour+height encode the semantics named
   per part below; scene Z-up, camera/light in app_without_winit.humanoc.
   BLOCKED / excluded (registered, not faked):
   - winit event loop: platform excluded by design upstream;
   - disabled plugin crossed, single tick marked.
   Parts are GLB (AGENTS.md default, not OBJ) via
   tools/hb_geometry.ml (hb_geometry cuboid); run cwd=this dir: (cd examples/app_without_winit && ocaml gen.ml)
   Generated .glb are gitignored, regenerated every render. *)
#use "../../tools/hb_geometry.ml";;

let () =
  (* ground slab (visualisation plinth, not upstream) *)
  Hb_geometry.box_scene "base.glb" (0.000, 0.000, -0.160) (10.200, 3.600, 0.320) 0.0;
  (* DefaultPlugins member (enabled) [0] *)
  Hb_geometry.box_scene "default_plugin_0.glb" (-3.900, 0.000, 2.200) (1.000, 0.700, 1.400) 0.0;
  (* DefaultPlugins member (enabled) [1] *)
  Hb_geometry.box_scene "default_plugin_1.glb" (-2.650, 0.000, 2.200) (1.000, 0.700, 1.400) 0.0;
  (* DefaultPlugins member (enabled) [2] *)
  Hb_geometry.box_scene "default_plugin_2.glb" (-1.400, 0.000, 2.200) (1.000, 0.700, 1.400) 0.0;
  (* DefaultPlugins member (enabled) [3] *)
  Hb_geometry.box_scene "default_plugin_3.glb" (-0.150, 0.000, 2.200) (1.000, 0.700, 1.400) 0.0;
  (* WinitPlugin disabled via .disable::<>() *)
  Hb_geometry.box_scene "winit_disabled.glb" (1.600, 0.000, 2.200) (1.300, 0.700, 1.700) 0.0;
  (* winit disabled *)
  Hb_geometry.box_scene "winit_cross_a.glb" (1.600, 0.000, 2.200) (1.700, 0.500, 0.150) 35.0;
  (* winit disabled *)
  Hb_geometry.box_scene "winit_cross_b.glb" (1.600, 0.000, 2.200) (1.700, 0.500, 0.150) (-35.0);
  (* runs single time, no event loop *)
  Hb_geometry.box_scene "single_tick.glb" (-2.200, 0.000, 0.800) (3.400, 0.700, 0.400) 0.0;
  (* setup_system spawns Camera3d::default() *)
  Hb_geometry.box_scene "camera3d.glb" (2.900, 0.000, 0.850) (1.500, 0.700, 1.300) 0.0;
  print_endline "app_without_winit: 10 glb parts written"
