(* Bevy examples/input/touch_input.rs (MIT/Apache upstream) -> GLB parts.
   Upstream iterates Touches: just_pressed (id+position),
   just_released, just_canceled, and all active touches.
   Replay: three touch pads at scripted positions -- green
   just_pressed, yellow active, red just_canceled -- each
   dipping toward the panel.
   SCRIPTED REPLAY, not real interaction: see input_touch_input.humanoc
   header. Parts are GLB (AGENTS.md default, not OBJ)
   via hb_geometry (tools/hb_geometry.ml -> hb_cli geometry); run with cwd = this directory;
   generated .glb parts are gitignored, regenerated
   every render. *)
#use "../../tools/hb_geometry.ml";;

let () =
  Hb_geometry.box_scene "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Hb_geometry.box_scene "touch_surface.glb" (0., 0.5, 1.7) (5.6, 0.16, 2.9) 0.;
  Hb_geometry.box_scene "touch_just_pressed.glb" (-1.9, 0., 2.1) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "touch_active.glb" (0., 0., 1.4) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "touch_just_canceled.glb" (1.9, 0., 2.1) (0.85, 0.22, 0.85) 0.;
  Hb_geometry.box_scene "just_released.glb" (0., 0., 0.55) (3., 0.22, 0.34) 0.;
  print_endline "input_touch_input: 6 glb parts written"
