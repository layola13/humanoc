(* Bevy examples/window/custom_cursor_image.rs (MIT/Apache upstream) -> GLB parts.
   Upstream: animated custom cursor image (spritesheet
   rect cycling), T/X/Y flip_x/flip_y/flip_xy toggles,
   C cycles rect None/Some. Replay: cursor tile flips
   (spin) over a spritesheet frame grid; T/X/Y/C tiles dip.
   SCRIPTED REPLAY, not real interaction: see window_custom_cursor_image.humanoc
   header. Parts are GLB (AGENTS.md default, not OBJ)
   via hb_geometry (tools/hb_geometry.ml glue); run with cwd = this directory;
   generated .glb parts are gitignored, regenerated
   every render. *)
#use "../../tools/hb_geometry.ml";;

let () =
  Hb_geometry.box_scene "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Hb_geometry.box_scene "spritesheet.glb" (0., 0.5, 2.2) (4.8, 0.16, 1.6) 0.;
  Hb_geometry.box_scene "frame_1.glb" (-1.8, 0., 2.2) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "frame_2.glb" (-0.6, 0., 2.2) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "frame_3.glb" (0.6, 0., 2.2) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "frame_4.glb" (1.8, 0., 2.2) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "cursor_image.glb" (0., 0., 1.) (0.7, 0.18, 0.7) 30.;
  Hb_geometry.box_scene "key_t_flip_x.glb" (-2.4, 0., 0.755161852469) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "key_x_flip_y.glb" (-0.8, 0., 0.755161852469) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "key_y_flip_xy.glb" (0.8, 0., 0.755161852469) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "key_c_rect.glb" (2.4, 0., 0.755161852469) (0.85, 0.22, 0.85) 0.;
  print_endline "window_custom_cursor_image: 11 glb parts written"
