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

let () =
  Hb_geometry.box_scene "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Hb_geometry.box_scene "res_small_640x360.glb" (-2.5, 0.5, 1.7) (1.78, 0.16, 1.) 0.;
  Hb_geometry.box_scene "res_medium_800x600.glb" (0., 0.5, 1.85) (2., 0.16, 1.5) 0.;
  Hb_geometry.box_scene "res_large_1920x1080.glb" (2.6, 0.5, 2.) (2.4, 0.16, 1.35) 0.;
  Hb_geometry.box_scene "key_1.glb" (-2.5, 0., 0.755161852469) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "key_2.glb" (0., 0., 0.755161852469) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "key_3.glb" (2.6, 0., 0.755161852469) (0.85, 0.22, 0.85) 0.;
  print_endline "window_window_resizing: 7 glb parts written"
