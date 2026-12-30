(* Bevy examples/window/window_settings.rs (MIT/Apache upstream) -> GLB parts.
   Upstream toggles: V vsync PresentMode, T window level
   (bottom/normal/top), 1/2/3 enabled buttons, Space
   cursor visible/grab, F light/dark theme, click cycles
   cursor icon, title shows elapsed seconds. Replay:
   window panel with three level layers and toggle tiles
   for each setting, theme halves light vs dark.
   SCRIPTED REPLAY, not real interaction: see window_window_settings.humanoc
   header. Parts are GLB (AGENTS.md default, not OBJ)
   via hb_geometry (tools/hb_geometry.ml glue); run with cwd = this directory;
   generated .glb parts are gitignored, regenerated
   every render. *)
#use "../../tools/hb_geometry.ml";;

let () =
  Hb_geometry.box_scene "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Hb_geometry.box_scene "theme_light_half.glb" (-1.45, 0.5, 2.2) (2.7, 0.16, 2.2) 0.;
  Hb_geometry.box_scene "theme_dark_half.glb" (1.45, 0.5, 2.2) (2.7, 0.16, 2.2) 0.;
  Hb_geometry.box_scene "level_always_on_top.glb" (0., 0., 3.15) (3.6, 0.22, 0.34) 0.;
  Hb_geometry.box_scene "key_v_vsync.glb" (-2.7, 0., 0.85) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "key_t_level.glb" (-1.35, 0., 0.85) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "buttons_123.glb" (0., 0., 0.85) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "space_cursor.glb" (1.35, 0., 0.85) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "key_f_theme.glb" (2.7, 0., 0.85) (0.85, 0.22, 0.85) 0.;
  print_endline "window_window_settings: 9 glb parts written"
