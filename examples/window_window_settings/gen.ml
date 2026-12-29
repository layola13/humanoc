(* Bevy examples/window/window_settings.rs (MIT/Apache upstream) -> GLB parts.
   Upstream toggles: V vsync PresentMode, T window level
   (bottom/normal/top), 1/2/3 enabled buttons, Space
   cursor visible/grab, F light/dark theme, click cycles
   cursor icon, title shows elapsed seconds. Replay:
   window panel with three level layers and toggle tiles
   for each setting, theme halves light vs dark.
   SCRIPTED REPLAY, not real interaction: see window_window_settings.humanoc
   header. Parts are GLB (AGENTS.md default, not OBJ)
   via tools/glb.ml; run with cwd = this directory;
   generated .glb parts are gitignored, regenerated
   every render. *)
#use "../../tools/glb.ml";;

let () =
  Glb.write_box "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Glb.write_box "theme_light_half.glb" (-1.45, 0.5, 2.2) (2.7, 0.16, 2.2) 0.;
  Glb.write_box "theme_dark_half.glb" (1.45, 0.5, 2.2) (2.7, 0.16, 2.2) 0.;
  Glb.write_box "level_always_on_top.glb" (0., 0., 3.15) (3.6, 0.22, 0.34) 0.;
  Glb.write_box "key_v_vsync.glb" (-2.7, 0., 0.85) (0.85, 0.22, 0.85) 0.;
  Glb.write_box "key_t_level.glb" (-1.35, 0., 0.85) (0.85, 0.22, 0.85) 0.;
  Glb.write_box "buttons_123.glb" (0., 0., 0.85) (0.85, 0.22, 0.85) 0.;
  Glb.write_box "space_cursor.glb" (1.35, 0., 0.85) (0.85, 0.22, 0.85) 0.;
  Glb.write_box "key_f_theme.glb" (2.7, 0., 0.85) (0.85, 0.22, 0.85) 0.;
  print_endline "window_window_settings: 9 glb parts written"
