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
#use "../../tools/stroke_scene.ml";;

let () =
  Hb_geometry.box_scene "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Hb_geometry.box_scene "window_frame.glb" (0., 0.5, 1.8) (5.2, 0.16, 2.8) 0.;
  Hb_geometry.box_scene "cursor.glb" (-2.2, 0., 2.) (0.5, 0.16, 0.8) 35.;
  Hb_geometry.box_scene "locked_state.glb" (0., 0., 0.95) (3., 0.22, 0.34) 0.;
  Hb_geometry.box_scene "escape_release.glb" (2.9, 0., 0.786240651251) (0.85, 0.22, 0.85) 0.;
  (* Similarity redo (docs/SIMILARITY.md input B, line5): stroke
     semantic labels naming every part/mechanism + caption,
     breaking the unlabeled-block cap; dark on bright parts,
     white neon else. Each stroke segment is its own part. *)
  Stroke_scene.text "white" (-2.794, -0.450, 2.620) (0.158, 0., 0.) (0., 0., 0.240) 0.035 "CURSOR";
  Stroke_scene.text "white" (0.480, -0.450, 2.620) (0.172, 0., 0.) (0., 0., 0.260) 0.035 "GRAB";
  Stroke_scene.text "white" (-0.594, -0.450, 0.830) (0.158, 0., 0.) (0., 0., 0.240) 0.035 "LOCKED";
  Stroke_scene.text "dark" (2.591, -0.450, 0.660) (0.172, 0., 0.) (0., 0., 0.260) 0.035 "ESC";
  Stroke_scene.text "white" (2.319, -0.450, 1.420) (0.132, 0., 0.) (0., 0., 0.200) 0.035 "RELEASE";
  Stroke_scene.text "white" (-1.341, -1.550, 0.020) (0.211, 0., 0.) (0., 0., 0.320) 0.035 "MOUSE GRAB";
  Printf.printf "input_mouse_grab: %d glb parts written\n" (5 + Stroke_scene.count ())
