(* Bevy examples/window/monitor_info.rs (MIT/Apache upstream) -> GLB parts.
   Upstream spawns a fullscreen window per Monitor showing
   name/size/refresh/position/scale, despawns on removal,
   Esc exits. Replay: two monitor panels with info bars
   (size, Hz, position, scale) sliding in as monitors are
   added; red tile = removed monitor / Esc.
   SCRIPTED REPLAY, not real interaction: see window_monitor_info.humanoc
   header. Parts are GLB (AGENTS.md default, not OBJ)
   via tools/glb.ml; run with cwd = this directory;
   generated .glb parts are gitignored, regenerated
   every render. *)
#use "../../tools/glb.ml";;

let () =
  Glb.write_box "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Glb.write_box "monitor_a.glb" (-1.9, 0.5, 2.) (3.2, 0.16, 2.2) 0.;
  Glb.write_box "monitor_b.glb" (1.9, 0.5, 2.) (3.2, 0.16, 2.2) 0.;
  Glb.write_box "info_size_hz.glb" (-1.9, 0., 0.95) (2.4, 0.22, 0.34) 0.;
  Glb.write_box "info_position_scale.glb" (1.9, 0., 0.95) (2.4, 0.22, 0.34) 0.;
  Glb.write_box "esc_exit.glb" (0., 0., 0.755161852469) (0.85, 0.22, 0.85) 0.;
  print_endline "window_monitor_info: 6 glb parts written"
