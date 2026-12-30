(* Bevy examples/window/scale_factor_override.rs (MIT/Apache upstream) -> GLB parts.
   Upstream: WindowResolution 500x300 with scale-factor
   override 1.0; Enter toggles override, ArrowUp/Down
   adjust it (min 1.0), title shows current factor.
   Replay: 500x300-proportioned window panel with text
   bars at 1x/2x/3x heights = override steps.
   SCRIPTED REPLAY, not real interaction: see window_scale_factor_override.humanoc
   header. Parts are GLB (AGENTS.md default, not OBJ)
   via hb_geometry (tools/hb_geometry.ml glue); run with cwd = this directory;
   generated .glb parts are gitignored, regenerated
   every render. *)
#use "../../tools/hb_geometry.ml";;

let () =
  Hb_geometry.box_scene "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Hb_geometry.box_scene "window_500x300.glb" (0., 0.5, 2.) (5., 0.16, 3.) 0.;
  Hb_geometry.box_scene "text_scale_1x.glb" (-1.6, 0., 1.6) (1.6, 0.22, 0.34) 0.;
  Hb_geometry.box_scene "text_scale_2x.glb" (0., 0., 1.6) (1.6, 0.22, 0.68) 0.;
  Hb_geometry.box_scene "text_scale_3x.glb" (1.6, 0., 1.6) (1.6, 0.22, 1.02) 0.;
  Hb_geometry.box_scene "enter_toggle.glb" (-2.6, 0., 0.755161852469) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "arrow_up_down.glb" (2.6, 0., 0.755161852469) (0.85, 0.22, 0.85) 0.;
  print_endline "window_scale_factor_override: 7 glb parts written"
