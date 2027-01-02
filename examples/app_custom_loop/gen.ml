(* Bevy examples/app/custom_loop.rs (MIT/Apache upstream) -> GLB parts.
   Custom runner: finish()+cleanup(), then per stdin line set
   Input(String) resource and app.update(); Update runs
   (print_system, exit_system); input "exit" writes
   AppExit::Success and should_exit() returns it from main.
   Visualisation: blocks=bodies/systems/states/plugins,
   bars=flow/time, colour+height encode the semantics named
   per part below; scene Z-up, camera/light in app_custom_loop.humanoc.
   BLOCKED / excluded (registered, not faked):
   - stdin/console IO and text printing: no bob surface; lines
   - shown as input slabs, print/exit as system blocks.
   - Live runner/AppExit plumbing is hb_app domain, not rendered.
   Parts are GLB (AGENTS.md default, not OBJ) via
   tools/hb_geometry.ml (hb_geometry cuboid); run cwd=this dir: (cd examples/app_custom_loop && ocaml gen.ml)
   Generated .glb are gitignored, regenerated every render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;

let () =
  (* ground slab (visualisation plinth, not upstream) *)
  Hb_geometry.box_scene "base.glb" (0.000, 0.000, -0.160) (10.200, 3.600, 0.320) 0.0;
  (* stdin line read by my_runner *)
  Hb_geometry.box_scene "stdin_line_0.glb" (-4.000, 0.000, 0.350) (1.500, 0.700, 0.400) 0.0;
  (* stdin line read by my_runner *)
  Hb_geometry.box_scene "stdin_line_1.glb" (-4.000, 0.000, 0.900) (1.500, 0.700, 0.400) 0.0;
  (* stdin line read by my_runner *)
  Hb_geometry.box_scene "stdin_line_2.glb" (-4.000, 0.000, 1.450) (1.500, 0.700, 0.400) 0.0;
  (* line stored into Input resource *)
  Hb_geometry.box_scene "to_resource_shaft.glb" (-2.650, 0.000, 1.200) (0.900, 0.700, 0.120) 0.0;
  (* line stored into Input resource *)
  Hb_geometry.box_scene "to_resource_head.glb" (-2.200, 0.000, 1.200) (0.340, 0.500, 0.340) 45.0;
  (* Input(String) resource *)
  Hb_geometry.box_scene "input_resource.glb" (-1.500, 0.000, 1.200) (1.200, 0.700, 1.600) 0.0;
  (* app.update() per line (custom runner loop) *)
  Hb_geometry.box_scene "to_update_shaft.glb" (-0.450, 0.000, 1.200) (0.700, 0.700, 0.120) 0.0;
  (* app.update() per line (custom runner loop) *)
  Hb_geometry.box_scene "to_update_head.glb" (-0.100, 0.000, 1.200) (0.340, 0.500, 0.340) 45.0;
  (* print_system (Update): prints You typed: .. *)
  Hb_geometry.box_scene "print_system.glb" (0.700, 0.000, 1.900) (1.400, 0.700, 1.000) 0.0;
  (* exit_system (Update): input==exit writes AppExit *)
  Hb_geometry.box_scene "exit_system.glb" (0.700, 0.000, 0.600) (1.400, 0.700, 1.000) 0.0;
  (* AppExit::Success *)
  Hb_geometry.box_scene "to_exit_shaft.glb" (1.950, 0.000, 0.600) (0.900, 0.700, 0.120) 0.0;
  (* AppExit::Success *)
  Hb_geometry.box_scene "to_exit_head.glb" (2.400, 0.000, 0.600) (0.340, 0.500, 0.340) 45.0;
  (* should_exit() -> return AppExit from main *)
  Hb_geometry.box_scene "app_exit.glb" (3.300, 0.000, 0.900) (1.500, 0.700, 1.800) 0.0;
  (* runner loop repeats until exit/EOF *)
  Hb_geometry.box_scene "loop_back.glb" (-0.200, 0.000, 3.100) (6.400, 0.700, 0.120) 0.0;
  (* app.finish(); app.cleanup() before loop *)
  Hb_geometry.box_scene "finish_cleanup.glb" (-1.500, 0.000, 3.100) (1.600, 0.700, 0.450) 0.0;
  (* Similarity redo (docs/SIMILARITY.md): stroke labels so the
     encoding reads from the frame (no-label cap), white neon
     on the front plane; each stroke segment is its own part. *)
  Stroke_scene.text "white" (-4.777, -0.48, 1.850) (0.251, 0., 0.) (0., 0., 0.380) 0.035 "STDIN";
  Stroke_scene.text "white" (-2.196, -0.48, 0.020) (0.224, 0., 0.) (0., 0., 0.340) 0.035 "INPUT";
  Stroke_scene.text "white" (0.004, -0.48, 1.680) (0.224, 0., 0.) (0., 0., 0.340) 0.035 "PRINT";
  Stroke_scene.text "white" (0.004, -0.48, 0.380) (0.224, 0., 0.) (0., 0., 0.340) 0.035 "CHECK";
  Stroke_scene.text "white" (2.621, -0.48, 0.750) (0.277, 0., 0.) (0., 0., 0.420) 0.035 "EXIT";
  Stroke_scene.text "white" (-2.341, -0.48, 3.480) (0.224, 0., 0.) (0., 0., 0.340) 0.035 "FINISH";
  Printf.printf "app_custom_loop: %d glb parts written\n" (16 + Stroke_scene.count ())
