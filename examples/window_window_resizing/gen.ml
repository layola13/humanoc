(* Bevy examples/window/window_resizing.rs (MIT/Apache upstream) -> GLB parts.
   Upstream: keys 1/2/3 set window resolution small
   640x360 / medium 800x600 / large 1920x1080,
   WindowResized updates the label. Replay: three window
   panels at those aspect ratios (scaled), key tiles
   1/2/3 dip in turn.
   SCRIPTED REPLAY, not real interaction: see window_window_resizing.humanoc
   header. Parts are GLB (AGENTS.md default, not OBJ)
   via hb_geometry (tools/hb_geometry.ml glue); run with cwd = this directory;
   generated .glb parts are gitignored, regenerated
   every render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;

let () =
  Hb_geometry.box_scene "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Hb_geometry.box_scene "res_small_640x360.glb" (-2.5, 0.5, 1.7) (1.78, 0.16, 1.) 0.;
  Hb_geometry.box_scene "res_medium_800x600.glb" (0., 0.5, 1.85) (2., 0.16, 1.5) 0.;
  Hb_geometry.box_scene "res_large_1920x1080.glb" (2.6, 0.5, 2.) (2.4, 0.16, 1.35) 0.;
  Hb_geometry.box_scene "key_1.glb" (-2.5, 0., 0.755161852469) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "key_2.glb" (0., 0., 0.755161852469) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "key_3.glb" (2.6, 0., 0.755161852469) (0.85, 0.22, 0.85) 0.;
  (* Similarity redo line6 (docs/SIMILARITY.md): caption plate +
     stroke label naming the mechanism (no-label cap), white neon
     on dark plate; each stroke segment is its own part. *)
  Hb_geometry.box_scene "caption_plate.glb" (0.000, -1.900, 0.320) (7.900, 0.160, 0.560) 0.;
  Stroke_scene.text "white" (-3.650, -2.020, 0.140) (0.2992, 0., 0.) (0., 0., 0.380) 0.035 "RESIZE 640 800 1920";
  print_endline "window_window_resizing: 7 glb parts written"
