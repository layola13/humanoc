(* Bevy examples/window/framepace.rs (MIT/Apache upstream) -> GLB parts.
   Upstream: FramepacePlugin limiter cycles Auto -> Off ->
   Manual(30fps) on Space; gizmo circle follows cursor,
   crosshair cursor icon. Replay: three limiter bars
   (Auto green / Off red / 30fps yellow) and a green
   cursor ring tile orbiting in x over the scene.
   SCRIPTED REPLAY, not real interaction: see window_framepace.humanoc
   header. Parts are GLB (AGENTS.md default, not OBJ)
   via hb_geometry (tools/hb_geometry.ml glue); run with cwd = this directory;
   generated .glb parts are gitignored, regenerated
   every render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;

let () =
  Hb_geometry.box_scene "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Hb_geometry.box_scene "limiter_auto.glb" (0., 0., 2.9) (3.4, 0.22, 0.34) 0.;
  Hb_geometry.box_scene "limiter_off.glb" (0., 0., 2.35) (3.4, 0.22, 0.34) 0.;
  Hb_geometry.box_scene "limiter_manual_30fps.glb" (0., 0., 1.8) (3.4, 0.22, 0.34) 0.;
  Hb_geometry.box_scene "cursor_gizmo_circle.glb" (0., 0., 0.946567621663) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "cube.glb" (-2.6, 0., 0.5) (1., 1., 1.) 0.;
  (* Similarity redo line6 (docs/SIMILARITY.md): caption plate +
     stroke label naming the mechanism (no-label cap), white neon
     on dark plate; each stroke segment is its own part. *)
  Hb_geometry.box_scene "caption_plate.glb" (0.000, -1.900, 0.320) (7.900, 0.160, 0.560) 0.;
  Stroke_scene.text "white" (-3.650, -2.020, 0.140) (0.4078, 0., 0.) (0., 0., 0.380) 0.035 "AUTO OFF 30FPS";
  print_endline "window_framepace: 6 glb parts written"
