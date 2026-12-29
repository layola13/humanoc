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
   tools/glb.ml; run cwd=this dir: (cd examples/app_custom_loop && ocaml gen.ml)
   Generated .glb are gitignored, regenerated every render. *)
#use "../../tools/glb.ml";;

let () =
  (* ground slab (visualisation plinth, not upstream) *)
  Glb.write_box "base.glb" (0.000, 0.000, -0.160) (10.200, 3.600, 0.320) 0.0;
  (* stdin line read by my_runner *)
  Glb.write_box "stdin_line_0.glb" (-4.000, 0.000, 0.350) (1.500, 0.700, 0.400) 0.0;
  (* stdin line read by my_runner *)
  Glb.write_box "stdin_line_1.glb" (-4.000, 0.000, 0.900) (1.500, 0.700, 0.400) 0.0;
  (* stdin line read by my_runner *)
  Glb.write_box "stdin_line_2.glb" (-4.000, 0.000, 1.450) (1.500, 0.700, 0.400) 0.0;
  (* line stored into Input resource *)
  Glb.write_box "to_resource_shaft.glb" (-2.650, 0.000, 1.200) (0.900, 0.700, 0.120) 0.0;
  (* line stored into Input resource *)
  Glb.write_box "to_resource_head.glb" (-2.200, 0.000, 1.200) (0.340, 0.500, 0.340) 45.0;
  (* Input(String) resource *)
  Glb.write_box "input_resource.glb" (-1.500, 0.000, 1.200) (1.200, 0.700, 1.600) 0.0;
  (* app.update() per line (custom runner loop) *)
  Glb.write_box "to_update_shaft.glb" (-0.450, 0.000, 1.200) (0.700, 0.700, 0.120) 0.0;
  (* app.update() per line (custom runner loop) *)
  Glb.write_box "to_update_head.glb" (-0.100, 0.000, 1.200) (0.340, 0.500, 0.340) 45.0;
  (* print_system (Update): prints You typed: .. *)
  Glb.write_box "print_system.glb" (0.700, 0.000, 1.900) (1.400, 0.700, 1.000) 0.0;
  (* exit_system (Update): input==exit writes AppExit *)
  Glb.write_box "exit_system.glb" (0.700, 0.000, 0.600) (1.400, 0.700, 1.000) 0.0;
  (* AppExit::Success *)
  Glb.write_box "to_exit_shaft.glb" (1.950, 0.000, 0.600) (0.900, 0.700, 0.120) 0.0;
  (* AppExit::Success *)
  Glb.write_box "to_exit_head.glb" (2.400, 0.000, 0.600) (0.340, 0.500, 0.340) 45.0;
  (* should_exit() -> return AppExit from main *)
  Glb.write_box "app_exit.glb" (3.300, 0.000, 0.900) (1.500, 0.700, 1.800) 0.0;
  (* runner loop repeats until exit/EOF *)
  Glb.write_box "loop_back.glb" (-0.200, 0.000, 3.100) (6.400, 0.700, 0.120) 0.0;
  (* app.finish(); app.cleanup() before loop *)
  Glb.write_box "finish_cleanup.glb" (-1.500, 0.000, 3.100) (1.600, 0.700, 0.450) 0.0;
  print_endline "app_custom_loop: 16 glb parts written"
