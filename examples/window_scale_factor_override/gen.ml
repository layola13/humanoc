(* Bevy examples/window/scale_factor_override.rs (MIT/Apache upstream) -> GLB parts.
   Upstream: WindowResolution 500x300 with scale-factor
   override 1.0; grey panel 300px (60% width) full
   height srgb(0.65,0.65,0.65), bottom-aligned text
   "Scale factor: 1.0 (overridden)"; Enter toggles
   override, ArrowUp/Down adjust it (min 1.0).
   Line8 residual-58 redo 2026-12-31: invented floor +
   three text slabs + toggle tiles + right caption
   removed (not in upstream frame); panel fills left
   60% edge-to-edge full height, white text bottom
   inside panel as upstream.
   SCRIPTED REPLAY, not real interaction: see window_scale_factor_override.humanoc
   header. Parts are GLB (AGENTS.md default, not OBJ)
   via hb_geometry (tools/hb_geometry.ml glue); run with cwd = this directory;
   generated .glb parts are gitignored, regenerated
   every render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;

let () =
  Hb_geometry.box_scene "window_500x300.glb" (-2.150, 0.350, 1.550) (6.500, 0.200, 6.000) 0.;
  Stroke_scene.text "white" (-5.150, 0.100, -1.150) (0.200, 0., 0.) (0., 0., 0.300) 0.035 "SCALE FACTOR 1.0";
  print_endline "window_scale_factor_override: glb parts written"
