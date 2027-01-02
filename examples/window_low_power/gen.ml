(* Bevy examples/window/low_power.rs (MIT/Apache upstream) -> GLB parts.
   Upstream scene: rotating Cuboid 0.5 srgb(0.8,0.7,0.6),
   directional light, camera (-2,2,2), top-left text
   (white prompt / LIME mode / YELLOW frame); Space cycles
   WinitSettings game/desktop_app(+RequestRedraw/WakeUp),
   PresentMode::AutoNoVsync. Replay: the cube really
   rotates (clip bone); text lines are the upstream
   overlay content as stroke parts (UI excluded).
   Line8 residual-58 redo 2026-12-31: invented floor +
   four mode bars + bottom caption removed (they are not
   in the upstream frame); cube back to upstream 0.5
   size, overlay text top-left as upstream.
   SCRIPTED REPLAY, not real interaction: see window_low_power.humanoc
   header. Parts are GLB (AGENTS.md default, not OBJ)
   via hb_geometry (tools/hb_geometry.ml glue); run with cwd = this directory;
   generated .glb parts are gitignored, regenerated
   every render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;

let () =
  Hb_geometry.box_scene "rotator_cube.glb" (0., 0., 1.25) (0.5, 0.5, 0.5) 0.;
  Stroke_scene.text "white" (-1.750, -0.800, 2.350) (0.065, 0., 0.) (0., 0., 0.095) 0.012 "PRESS SPACE BAR";
  Stroke_scene.text "lime" (-1.750, -0.800, 2.180) (0.065, 0., 0.) (0., 0., 0.095) 0.012 "GAME CONTINUOUS";
  Stroke_scene.text "yellow" (-1.750, -0.800, 2.010) (0.065, 0., 0.) (0., 0., 0.095) 0.012 "FRAME 0";
  print_endline "window_low_power: glb parts written"
