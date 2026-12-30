(* Bevy examples/app/empty_defaults.rs (MIT/Apache upstream) -> GLB parts.
   App::new().add_plugins(DefaultPlugins).run(): empty app
   plus the default plugin set (arc of plugin blocks around
   the App); no user systems.
   Visualisation: blocks=bodies/systems/states/plugins,
   bars=flow/time, colour+height encode the semantics named
   per part below; scene Z-up, camera/light in app_empty_defaults.humanoc.
   BLOCKED / excluded (registered, not faked):
   - DefaultPlugins' window/winit/render surfaces excluded;
   - plugin blocks are schematic (set membership, not count-
   - exact upstream plugin list).
   Parts are GLB (AGENTS.md default, not OBJ) via
   tools/hb_geometry.ml (hb_geometry cuboid); run cwd=this dir: (cd examples/app_empty_defaults && ocaml gen.ml)
   Generated .glb are gitignored, regenerated every render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;

let () =
  (* ground slab (visualisation plinth, not upstream) *)
  Hb_geometry.box_scene "base.glb" (0.000, 0.000, -0.160) (10.200, 3.600, 0.320) 0.0;
  (* App *)
  Hb_geometry.box_scene "app.glb" (0.000, 0.000, 1.100) (1.900, 0.700, 2.200) 0.0;
  (* DefaultPlugins member *)
  Hb_geometry.box_scene "default_plugin_0.glb" (3.600, 0.000, 0.550) (0.850, 0.700, 0.850) 0.0;
  (* DefaultPlugins member *)
  Hb_geometry.box_scene "default_plugin_1.glb" (3.243, 0.000, 1.678) (0.850, 0.700, 0.850) 0.0;
  (* DefaultPlugins member *)
  Hb_geometry.box_scene "default_plugin_2.glb" (2.245, 0.000, 2.583) (0.850, 0.700, 0.850) 0.0;
  (* DefaultPlugins member *)
  Hb_geometry.box_scene "default_plugin_3.glb" (0.801, 0.000, 3.085) (0.850, 0.700, 0.850) 0.0;
  (* DefaultPlugins member *)
  Hb_geometry.box_scene "default_plugin_4.glb" (-0.801, 0.000, 3.085) (0.850, 0.700, 0.850) 0.0;
  (* DefaultPlugins member *)
  Hb_geometry.box_scene "default_plugin_5.glb" (-2.245, 0.000, 2.583) (0.850, 0.700, 0.850) 0.0;
  (* DefaultPlugins member *)
  Hb_geometry.box_scene "default_plugin_6.glb" (-3.243, 0.000, 1.678) (0.850, 0.700, 0.850) 0.0;
  (* DefaultPlugins member *)
  Hb_geometry.box_scene "default_plugin_7.glb" (-3.600, 0.000, 0.550) (0.850, 0.700, 0.850) 0.0;
  (* Similarity redo (docs/SIMILARITY.md): stroke labels so the
     encoding reads from the frame (no-label cap), white neon
     on the front plane; each stroke segment is its own part. *)
  Stroke_scene.text "white" (-0.535, -0.48, 0.880) (0.297, 0., 0.) (0., 0., 0.450) 0.035 "APP";
  Stroke_scene.text "white" (-1.104, -0.48, 3.680) (0.251, 0., 0.) (0., 0., 0.380) 0.035 "DEFAULT";
  Stroke_scene.text "white" (-0.987, -0.48, 0.060) (0.224, 0., 0.) (0., 0., 0.340) 0.035 "PLUGINS";
  Printf.printf "app_empty_defaults: %d glb parts written\n" (10 + Stroke_scene.count ())
