(* Bevy examples/app/log_layers_ecs.rs (MIT/Apache upstream) -> GLB parts.
   CaptureLayer -> mpsc channel -> CapturedLogMessages
   (non-send resource) -> transfer_log_messages -> ECS
   LogMessage messages -> print_logs viewer rows coloured
   by level_color: ERROR red400 WARN orange400 INFO
   green400 DEBUG blue400 TRACE purple400 (tailwind).
   Visualisation: blocks=bodies/systems/states/plugins,
   bars=flow/time, colour+height encode the semantics named
   per part below; scene Z-up, camera/light in app_log_layers_ecs.humanoc.
   BLOCKED / excluded (registered, not faked):
   - tracing Layer, mpsc channel, UI log viewer (Text spans):
   - UI excluded; viewer as panel with level-coloured rows.
   Parts are GLB (AGENTS.md default, not OBJ) via
   tools/hb_geometry.ml (hb_geometry cuboid); run cwd=this dir: (cd examples/app_log_layers_ecs && ocaml gen.ml)
   Generated .glb are gitignored, regenerated every render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;

let () =
  (* ground slab (visualisation plinth, not upstream) *)
  Hb_geometry.box_scene "base.glb" (0.000, 0.000, -0.160) (10.200, 3.600, 0.320) 0.0;
  (* CaptureLayer (tracing Layer on_event) *)
  Hb_geometry.box_scene "capture_layer.glb" (-3.800, 0.000, 1.600) (1.500, 0.700, 2.400) 0.0;
  (* mpsc channel *)
  Hb_geometry.box_scene "mpsc_shaft.glb" (-2.500, 0.000, 1.600) (1.000, 0.700, 0.120) 0.0;
  (* mpsc channel *)
  Hb_geometry.box_scene "mpsc_head.glb" (-2.000, 0.000, 1.600) (0.340, 0.500, 0.340) 45.0;
  (* CapturedLogMessages (NonSend resource) *)
  Hb_geometry.box_scene "captured.glb" (-1.300, 0.000, 1.600) (1.300, 0.700, 2.000) 0.0;
  (* transfer_log_messages system *)
  Hb_geometry.box_scene "transfer_shaft.glb" (-0.150, 0.000, 1.600) (0.900, 0.700, 0.120) 0.0;
  (* transfer_log_messages system *)
  Hb_geometry.box_scene "transfer_head.glb" (0.300, 0.000, 1.600) (0.340, 0.500, 0.340) 45.0;
  (* LogMessage ECS messages *)
  Hb_geometry.box_scene "ecs_message.glb" (1.000, 0.000, 1.600) (1.300, 0.700, 2.000) 0.0;
  (* log viewer UI (excluded, panel schematic) *)
  Hb_geometry.box_scene "viewer_top.glb" (3.300, 0.000, 3.200) (2.200, 0.700, 0.140) 0.0;
  (* log viewer UI (excluded, panel schematic) *)
  Hb_geometry.box_scene "viewer_bot.glb" (3.300, 0.000, 0.200) (2.200, 0.700, 0.140) 0.0;
  (* log viewer UI (excluded, panel schematic) *)
  Hb_geometry.box_scene "viewer_left.glb" (2.200, 0.000, 1.700) (0.140, 0.700, 3.000) 0.0;
  (* log viewer UI (excluded, panel schematic) *)
  Hb_geometry.box_scene "viewer_right.glb" (4.400, 0.000, 1.700) (0.140, 0.700, 3.000) 0.0;
  (* viewer row, level_color tailwind 400 *)
  Hb_geometry.box_scene "viewer_row_0.glb" (3.300, 0.000, 2.850) (1.800, 0.700, 0.380) 0.0;
  (* viewer row, level_color tailwind 400 *)
  Hb_geometry.box_scene "viewer_row_1.glb" (3.300, 0.000, 2.300) (1.800, 0.700, 0.380) 0.0;
  (* viewer row, level_color tailwind 400 *)
  Hb_geometry.box_scene "viewer_row_2.glb" (3.300, 0.000, 1.750) (1.800, 0.700, 0.380) 0.0;
  (* viewer row, level_color tailwind 400 *)
  Hb_geometry.box_scene "viewer_row_3.glb" (3.300, 0.000, 1.200) (1.800, 0.700, 0.380) 0.0;
  (* viewer row, level_color tailwind 400 *)
  Hb_geometry.box_scene "viewer_row_4.glb" (3.300, 0.000, 0.650) (1.800, 0.700, 0.380) 0.0;
  (* Similarity redo (docs/SIMILARITY.md): stroke labels so the
     encoding reads from the frame (no-label cap), white neon
     on the front plane; each stroke segment is its own part. *)
  Stroke_scene.text "white" (-4.671, -0.48, 2.950) (0.198, 0., 0.) (0., 0., 0.300) 0.035 "CAPTURE";
  Stroke_scene.text "white" (-2.850, -1.10, 2.200) (0.211, 0., 0.) (0., 0., 0.320) 0.035 "MPSC";
  Stroke_scene.text "white" (-2.167, -0.95, 0.780) (0.172, 0., 0.) (0., 0., 0.260) 0.035 "RESOURCE";
  Stroke_scene.text "white" (0.525, -0.48, 1.380) (0.264, 0., 0.) (0., 0., 0.400) 0.035 "ECS";
  Stroke_scene.text "white" (2.409, -0.48, 3.420) (0.238, 0., 0.) (0., 0., 0.360) 0.035 "VIEWER";
  Printf.printf "app_log_layers_ecs: %d glb parts written\n" (17 + Stroke_scene.count ())
