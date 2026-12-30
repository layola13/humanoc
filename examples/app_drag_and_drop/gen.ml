(* Bevy examples/app/drag_and_drop.rs (MIT/Apache upstream) -> GLB parts.
   DefaultPlugins + Update file_drag_and_drop_system reading
   MessageReader<FileDragAndDrop>, info!-logging each event.
   Visualisation: blocks=bodies/systems/states/plugins,
   bars=flow/time, colour+height encode the semantics named
   per part below; scene Z-up, camera/light in app_drag_and_drop.humanoc.
   BLOCKED / excluded (registered, not faked):
   - winit window + OS file drag-and-drop events: platform
   - surface excluded (AGENTS.md); dropped files shown as
   - cards falling into the window frame, log as a bar.
   Parts are GLB (AGENTS.md default, not OBJ) via
   tools/hb_geometry.ml (hb_geometry cuboid); run cwd=this dir: (cd examples/app_drag_and_drop && ocaml gen.ml)
   Generated .glb are gitignored, regenerated every render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;

let () =
  (* ground slab (visualisation plinth, not upstream) *)
  Hb_geometry.box_scene "base.glb" (0.000, 0.000, -0.160) (10.200, 3.600, 0.320) 0.0;
  (* window (DefaultPlugins; winit excluded) *)
  Hb_geometry.box_scene "window_top.glb" (-0.600, 0.000, 3.300) (6.400, 0.700, 0.140) 0.0;
  (* window (DefaultPlugins; winit excluded) *)
  Hb_geometry.box_scene "window_bot.glb" (-0.600, 0.000, 0.100) (6.400, 0.700, 0.140) 0.0;
  (* window (DefaultPlugins; winit excluded) *)
  Hb_geometry.box_scene "window_left.glb" (-3.800, 0.000, 1.700) (0.140, 0.700, 3.200) 0.0;
  (* window (DefaultPlugins; winit excluded) *)
  Hb_geometry.box_scene "window_right.glb" (2.600, 0.000, 1.700) (0.140, 0.700, 3.200) 0.0;
  (* FileDragAndDrop event (dropped file) *)
  Hb_geometry.box_scene "dropped_file_0.glb" (-2.600, 0.000, 2.900) (0.900, 0.500, 1.150) (-18.0);
  (* FileDragAndDrop event (dropped file) *)
  Hb_geometry.box_scene "dropped_file_1.glb" (-0.900, 0.000, 2.150) (0.900, 0.500, 1.150) (-18.0);
  (* FileDragAndDrop event (dropped file) *)
  Hb_geometry.box_scene "dropped_file_2.glb" (0.800, 0.000, 1.400) (0.900, 0.500, 1.150) (-18.0);
  (* file_drag_and_drop_system (Update) *)
  Hb_geometry.box_scene "reader_system.glb" (3.600, 0.000, 1.900) (1.500, 0.700, 1.600) 0.0;
  (* MessageReader<FileDragAndDrop> *)
  Hb_geometry.box_scene "to_reader_shaft.glb" (2.500, 0.000, 1.900) (0.600, 0.700, 0.120) 0.0;
  (* MessageReader<FileDragAndDrop> *)
  Hb_geometry.box_scene "to_reader_head.glb" (2.800, 0.000, 1.900) (0.340, 0.500, 0.340) 45.0;
  (* info!("{:?}", event) per drop *)
  Hb_geometry.box_scene "info_log.glb" (3.600, 0.000, 0.550) (1.700, 0.700, 0.350) 0.0;
  (* Similarity redo (docs/SIMILARITY.md): stroke labels so the
     encoding reads from the frame (no-label cap), white neon
     on the front plane; each stroke segment is its own part. *)
  Stroke_scene.text "white" (-1.541, -0.48, 3.520) (0.251, 0., 0.) (0., 0., 0.380) 0.035 "WINDOW";
  Stroke_scene.text "white" (-1.547, -0.48, 0.350) (0.264, 0., 0.) (0., 0., 0.400) 0.035 "FILE";
  Stroke_scene.text "white" (2.857, -0.48, 1.720) (0.198, 0., 0.) (0., 0., 0.300) 0.035 "READER";
  Stroke_scene.text "dark" (3.115, -0.48, 0.380) (0.198, 0., 0.) (0., 0., 0.300) 0.035 "INFO";
  Printf.printf "app_drag_and_drop: %d glb parts written\n" (12 + Stroke_scene.count ())
