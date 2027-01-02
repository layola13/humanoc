(* Bevy examples/window/clear_color.rs (MIT/Apache upstream) -> GLB parts.
   Upstream: ClearColor srgb(0.5,0.5,0.9) background, Space
   sets it to PURPLE; scene is Camera2d only. Here the
   background= line is the initial clear colour and a
   purple panel swings in = the after-Space clear colour
   state, over a 3D cube/plane stand-in scene.
   SCRIPTED REPLAY, not real interaction: see window_clear_color.humanoc
   header. Parts are GLB (AGENTS.md default, not OBJ)
   via hb_geometry (tools/hb_geometry.ml glue); run with cwd = this directory;
   generated .glb parts are gitignored, regenerated
   every render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;

let () =
  Hb_geometry.box_scene "floor.glb" (0., 0., -0.01) (8.4, 5., 0.02) 0.;
  Hb_geometry.box_scene "purple_clear_state.glb" (0., 0.5, 2.4) (4.6, 0.16, 2.4) 0.;
  Hb_geometry.box_scene "cube.glb" (0., 0., 0.5) (1., 1., 1.) 0.;
  (* Similarity redo line6 (docs/SIMILARITY.md): caption plate +
     stroke label naming the mechanism (no-label cap), white neon
     on dark plate; each stroke segment is its own part. *)
  Hb_geometry.box_scene "caption_plate.glb" (0.000, -1.900, 0.320) (7.900, 0.160, 0.560) 0.;
  Stroke_scene.text "white" (-3.650, -2.020, 0.140) (0.3160, 0., 0.) (0., 0., 0.380) 0.035 "SPACE CLEAR PURPLE";
  print_endline "window_clear_color: 3 glb parts written"
