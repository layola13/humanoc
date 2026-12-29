(* Bevy examples/window/multi_window_text.rs (MIT/Apache upstream) -> GLB parts.
   Upstream: primary window scale-factor override 1.0,
   secondary 2.0; UI Text per window, Text2d on render
   layers 0 / 1 / both (yellow, light cyan). Replay: two
   window panels, text bars at 1x vs 2x height, cyan bar
   spanning both = layer [0,1] text.
   SCRIPTED REPLAY, not real interaction: see window_multi_window_text.humanoc
   header. Parts are GLB (AGENTS.md default, not OBJ)
   via tools/glb.ml; run with cwd = this directory;
   generated .glb parts are gitignored, regenerated
   every render. *)
#use "../../tools/glb.ml";;

let () =
  Glb.write_box "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Glb.write_box "primary_window_sf1.glb" (-2., 0.5, 1.9) (3.4, 0.16, 2.6) 0.;
  Glb.write_box "secondary_window_sf2.glb" (2., 0.5, 1.9) (3.4, 0.16, 2.6) 0.;
  Glb.write_box "text_primary_1x.glb" (-2., 0., 2.3) (2.2, 0.22, 0.34) 0.;
  Glb.write_box "text_secondary_2x.glb" (2., 0., 2.3) (2.2, 0.22, 0.68) 0.;
  Glb.write_box "text_both_layers.glb" (0., 0., 0.7) (5.6, 0.22, 0.34) 0.;
  print_endline "window_multi_window_text: 6 glb parts written"
