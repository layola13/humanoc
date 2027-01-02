(* Bevy examples/window/monitor_info.rs (MIT/Apache upstream) -> GLB parts.
   Upstream spawns a fullscreen window per Monitor showing
   name/size/refresh/position/scale, despawns on removal,
   Esc exits. Replay: two monitor panels with info bars
   (size, Hz, position, scale) sliding in as monitors are
   added; red tile = removed monitor / Esc.
   SCRIPTED REPLAY, not real interaction: see window_monitor_info.humanoc
   header. Parts are GLB (AGENTS.md default, not OBJ)
   via hb_geometry (tools/hb_geometry.ml glue); run with cwd = this directory;
   generated .glb parts are gitignored, regenerated
   every render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;

let () =
  Hb_geometry.box_scene "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Hb_geometry.box_scene "monitor_a.glb" (-1.9, 0.5, 2.) (3.2, 0.16, 2.2) 0.;
  Hb_geometry.box_scene "monitor_b.glb" (1.9, 0.5, 2.) (3.2, 0.16, 2.2) 0.;
  Hb_geometry.box_scene "info_size_hz.glb" (-1.9, 0., 0.95) (2.4, 0.22, 0.34) 0.;
  Hb_geometry.box_scene "info_position_scale.glb" (1.9, 0., 0.95) (2.4, 0.22, 0.34) 0.;
  Hb_geometry.box_scene "esc_exit.glb" (0., 0., 0.755161852469) (0.85, 0.22, 0.85) 0.;
  (* Similarity redo line6 (docs/SIMILARITY.md): caption plate +
     stroke label naming the mechanism (no-label cap), white neon
     on dark plate; each stroke segment is its own part. *)
  Hb_geometry.box_scene "caption_plate.glb" (0.000, -1.900, 0.320) (7.900, 0.160, 0.560) 0.;
  Stroke_scene.text "white" (-3.650, -2.020, 0.140) (0.2704, 0., 0.) (0., 0., 0.380) 0.035 "MONITOR SIZE HZ SCALE";
  print_endline "window_monitor_info: 6 glb parts written"
