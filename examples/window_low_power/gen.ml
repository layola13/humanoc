(* Bevy examples/window/low_power.rs (MIT/Apache upstream) -> GLB parts.
   Upstream scene: rotating Cuboid 0.5 srgb(0.8,0.7,0.6),
   directional light, camera (-2,2,2); Space cycles
   WinitSettings game/desktop_app(+RequestRedraw/WakeUp),
   PresentMode::AutoNoVsync. Replay: the cube really
   rotates; four mode bars = the update-mode cycle.
   SCRIPTED REPLAY, not real interaction: see window_low_power.humanoc
   header. Parts are GLB (AGENTS.md default, not OBJ)
   via hb_geometry (tools/hb_geometry.ml glue); run with cwd = this directory;
   generated .glb parts are gitignored, regenerated
   every render. *)
#use "../../tools/hb_geometry.ml";;

let () =
  Hb_geometry.box_scene "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Hb_geometry.box_scene "rotator_cube.glb" (0., 0., 1.5) (0.9, 0.9, 0.9) 0.;
  Hb_geometry.box_scene "mode_game.glb" (-2.2, 0., 0.55) (1.7, 0.22, 0.34) 0.;
  Hb_geometry.box_scene "mode_desktop_app.glb" (-0.75, 0., 0.55) (1.7, 0.22, 0.34) 0.;
  Hb_geometry.box_scene "mode_request_redraw.glb" (0.75, 0., 0.55) (1.7, 0.22, 0.34) 0.;
  Hb_geometry.box_scene "mode_wake_up.glb" (2.2, 0., 0.55) (1.7, 0.22, 0.34) 0.;
  print_endline "window_low_power: 6 glb parts written"
