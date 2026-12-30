(* Bevy examples/input/mouse_grab.rs (MIT/Apache upstream) -> GLB parts.
   Upstream: left click hides cursor + CursorGrabMode::Locked,
   Escape restores visible + None. Replay: cursor tile
   slides to centre and locks (red frame = locked), Escape
   tile dips for the release. Grab/hide itself is platform.
   SCRIPTED REPLAY, not real interaction: see input_mouse_grab.humanoc
   header. Parts are GLB (AGENTS.md default, not OBJ)
   via hb_geometry (tools/hb_geometry.ml -> hb_cli geometry); run with cwd = this directory;
   generated .glb parts are gitignored, regenerated
   every render. *)
#use "../../tools/hb_geometry.ml";;

let () =
  Hb_geometry.box_scene "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Hb_geometry.box_scene "window_frame.glb" (0., 0.5, 1.8) (5.2, 0.16, 2.8) 0.;
  Hb_geometry.box_scene "cursor.glb" (-2.2, 0., 2.) (0.5, 0.16, 0.8) 35.;
  Hb_geometry.box_scene "locked_state.glb" (0., 0., 0.95) (3., 0.22, 0.34) 0.;
  Hb_geometry.box_scene "escape_release.glb" (2.9, 0., 0.786240651251) (0.85, 0.22, 0.85) 0.;
  print_endline "input_mouse_grab: 5 glb parts written"
