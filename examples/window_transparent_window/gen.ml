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
#use "../../tools/stroke_scene.ml";;

let () =
  Hb_geometry.box_scene "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Hb_geometry.box_scene "icon_cube.glb" (0., 0., 1.7) (1.3, 1.3, 1.3) 0.;
  Hb_geometry.box_scene "clear_alpha_zero.glb" (0., 0., 0.55) (3.2, 0.22, 0.34) 0.;
  (* Similarity redo line6 (docs/SIMILARITY.md): caption plate +
     stroke label naming the mechanism (no-label cap), white neon
     on dark plate; each stroke segment is its own part. *)
  for ix = 0 to 9 do for iz = 0 to 4 do
    Stroke_scene.box (if (ix+iz) mod 2 = 0 then "chkw" else "chkg")
      (-3.6 +. 0.8 *. float ix, 1.25, 0.35 +. 0.72 *. float iz) (0.8, 0.1, 0.72)
  done done;
  Hb_geometry.box_scene "caption_plate.glb" (0.000, -1.900, 0.320) (7.900, 0.160, 0.560) 0.;
  Stroke_scene.text "white" (-3.650, -2.020, 0.140) (0.2992, 0., 0.) (0., 0., 0.380) 0.035 "ALPHA 0 TRANSPARENT";
  print_endline "window_transparent_window: 3 glb parts written"
