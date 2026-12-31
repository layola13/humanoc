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
#use "../../tools/stroke_scene.ml";;

let () =
  Hb_geometry.box_scene "floor.glb" (0., 0.6, 1.55) (10.8, 0.16, 6.0) 0.;
  Hb_geometry.box_scene "window_500x300.glb" (-2.15, 0.35, 1.55) (6.5, 0.2, 6.0) 0.;
  Hb_geometry.box_scene "text_scale_1x.glb" (-2.7, 0.05, 0.42) (2.6, 0.22, 0.3) 0.;
  Hb_geometry.box_scene "text_scale_2x.glb" (-2.7, 0.05, 0.95) (2.6, 0.22, 0.44) 0.;
  Hb_geometry.box_scene "text_scale_3x.glb" (-2.7, 0.05, 1.58) (2.6, 0.22, 0.58) 0.;
  Hb_geometry.box_scene "enter_toggle.glb" (3.4, -0.4, 2.7) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "arrow_up_down.glb" (3.4, -0.4, 1.45) (0.85, 0.22, 0.85) 0.;
  (* Similarity redo line6 (docs/SIMILARITY.md): caption plate +
     stroke label naming the mechanism (no-label cap), white neon
     on dark plate; each stroke segment is its own part. *)
  Hb_geometry.box_scene "caption_plate.glb" (3.400, -0.050, 0.450) (3.600, 0.160, 0.500) 0.;
  Stroke_scene.text "white" (1.690, -0.160, 0.320) (0.190, 0., 0.) (0., 0., 0.190) 0.028 "SCALE 1X 2X 3X";
  print_endline "window_scale_factor_override: 7 glb parts written"
