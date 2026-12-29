(* Bevy examples/window/multiple_windows.rs (MIT/Apache upstream) -> GLB parts.
   Upstream: torus GLTF viewed by two Camera3d in two
   windows, from (0,0,6) and (6,0,0), directional light
   (3,3,3). Replay: a box-ring torus stand-in rotates
   between two view panels (front view / side view).
   SCRIPTED REPLAY, not real interaction: see window_multiple_windows.humanoc
   header. Parts are GLB (AGENTS.md default, not OBJ)
   via tools/glb.ml; run with cwd = this directory;
   generated .glb parts are gitignored, regenerated
   every render. *)
#use "../../tools/glb.ml";;

let () =
  Glb.write_box "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Glb.write_box "first_window_view.glb" (-2.7, 0.5, 1.9) (2.4, 0.16, 2.6) 0.;
  Glb.write_box "second_window_view.glb" (2.7, 0.5, 1.9) (2.4, 0.16, 2.6) 0.;
  Glb.write_box "torus_top.glb" (0., 0., 2.5) (1.8, 0.45, 0.45) 0.;
  Glb.write_box "torus_bottom.glb" (0., 0., 1.1) (1.8, 0.45, 0.45) 0.;
  Glb.write_box "torus_left.glb" (-0.85, 0., 1.8) (0.45, 0.45, 1.8) 0.;
  Glb.write_box "torus_right.glb" (0.85, 0., 1.8) (0.45, 0.45, 1.8) 0.;
  print_endline "window_multiple_windows: 7 glb parts written"
