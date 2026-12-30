(* Bevy examples/window/transparent_window.rs (MIT/Apache upstream) -> GLB parts.
   Upstream: transparent undecorated window, ClearColor
   alpha 0, sprite of branding/icon.png floating over the
   desktop. Replay: light background = desktop stand-in,
   icon cube floats and rotates with no window frame
   around it (decorations off).
   SCRIPTED REPLAY, not real interaction: see window_transparent_window.humanoc
   header. Parts are GLB (AGENTS.md default, not OBJ)
   via hb_geometry (tools/hb_geometry.ml glue); run with cwd = this directory;
   generated .glb parts are gitignored, regenerated
   every render. *)
#use "../../tools/hb_geometry.ml";;

let () =
  Hb_geometry.box_scene "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Hb_geometry.box_scene "icon_cube.glb" (0., 0., 1.7) (1.3, 1.3, 1.3) 0.;
  Hb_geometry.box_scene "clear_alpha_zero.glb" (0., 0., 0.55) (3.2, 0.22, 0.34) 0.;
  print_endline "window_transparent_window: 3 glb parts written"
