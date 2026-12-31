(* Bevy examples/app/render_recovery.rs (MIT/Apache upstream) -> GLB parts.
   Scene Circle r=4 + Cuboid 2 srgb(124,144,255) + light/
   camera as headless_renderer; keys O/V/D/L trigger
   OutOfMemory/Validation/DeviceLost/Loop errors; keys
   1..5 set RenderErrorPolicy Ignore/Panic/AppExit-error/
   StopRendering/Recover. Camera orbits elapsed*0.3 r=10.
   Visualisation: blocks=bodies/systems/states/plugins,
   bars=flow/time, colour+height encode the semantics named
   per part below; scene Z-up, camera/light in app_render_recovery.humanoc.
   BLOCKED / excluded (registered, not faked):
   - wgpu device loss/OOM/validation, compute-shader loop,
   - keyboard, help Text UI: excluded/blocked; triggers and
   - policies as two block rows over the real scene blocks.
   Parts are GLB (AGENTS.md default, not OBJ) via
   tools/hb_geometry.ml (hb_geometry cuboid); run cwd=this dir: (cd examples/app_render_recovery && ocaml gen.ml)
   Generated .glb are gitignored, regenerated every render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;

let () =
  (* ground slab (visualisation plinth, not upstream) *)
  Hb_geometry.box_scene "base.glb" (0.000, 0.000, -0.160) (10.200, 3.600, 0.320) 0.0;
  (* Circle r=4 white *)
  Hb_geometry.box_scene "circle_base.glb" (-3.300, 0.000, 0.060) (3.200, 2.600, 0.120) 0.0;
  (* Cuboid 2 srgb(124,144,255) at y=1 (depth trimmed) *)
  Hb_geometry.box_scene "cube.glb" (-3.300, 0.000, 1.120) (1.600, 1.200, 2.000) 0.0;
  (* error trigger key O/V/D/L *)
  Hb_geometry.box_scene "trigger_o_oom.glb" (-0.900, 0.000, 2.900) (1.050, 0.700, 0.950) 0.0;
  (* error trigger key O/V/D/L *)
  Hb_geometry.box_scene "trigger_v_validation.glb" (0.350, 0.000, 2.900) (1.050, 0.700, 0.950) 0.0;
  (* error trigger key O/V/D/L *)
  Hb_geometry.box_scene "trigger_d_device_lost.glb" (1.600, 0.000, 2.900) (1.050, 0.700, 0.950) 0.0;
  (* error trigger key O/V/D/L *)
  Hb_geometry.box_scene "trigger_l_loop.glb" (2.850, 0.000, 2.900) (1.050, 0.700, 0.950) 0.0;
  (* RenderErrorPolicy key 1..5 *)
  Hb_geometry.box_scene "policy_1_ignore.glb" (-1.300, 0.000, 1.350) (1.050, 0.700, 1.150) 0.0;
  (* RenderErrorPolicy key 1..5 *)
  Hb_geometry.box_scene "policy_2_panic.glb" (-0.050, 0.000, 1.350) (1.050, 0.700, 1.150) 0.0;
  (* RenderErrorPolicy key 1..5 *)
  Hb_geometry.box_scene "policy_3_exit.glb" (1.200, 0.000, 1.350) (1.050, 0.700, 1.150) 0.0;
  (* RenderErrorPolicy key 1..5 *)
  Hb_geometry.box_scene "policy_4_stop.glb" (2.450, 0.000, 1.350) (1.050, 0.700, 1.150) 0.0;
  (* RenderErrorPolicy key 1..5 *)
  Hb_geometry.box_scene "policy_5_recover.glb" (3.700, 0.000, 1.350) (1.050, 0.700, 1.150) 0.0;
  (* RenderErrorHandler resource (ExtractResource to RenderApp) *)
  Hb_geometry.box_scene "handler_bar.glb" (1.200, 0.000, 0.450) (6.200, 0.700, 0.300) 0.0;
  (* Similarity redo (docs/SIMILARITY.md): stroke labels so the
     encoding reads from the frame (no-label cap), white neon
     on the front plane; each stroke segment is its own part. *)
  Stroke_scene.text "white" (-4.077, -0.72, 2.320) (0.251, 0., 0.) (0., 0., 0.380) 0.035 "SCENE";
  Stroke_scene.text "white" (-1.256, -0.48, 2.720) (0.198, 0., 0.) (0., 0., 0.300) 0.035 "OOM";
  Stroke_scene.text "white" (-0.141, -0.48, 2.720) (0.158, 0., 0.) (0., 0., 0.240) 0.035 "VALID";
  Stroke_scene.text "white" (1.115, -0.48, 2.720) (0.198, 0., 0.) (0., 0., 0.300) 0.035 "LOST";
  Stroke_scene.text "white" (2.365, -0.48, 2.720) (0.198, 0., 0.) (0., 0., 0.300) 0.035 "LOOP";
  Stroke_scene.text "white" (-1.712, -0.48, 1.260) (0.110, 0., 0.) (0., 0., 0.170) 0.035 "IGNORE";
  Stroke_scene.text "white" (-0.459, -0.48, 1.220) (0.132, 0., 0.) (0., 0., 0.200) 0.035 "PANIC";
  Stroke_scene.text "white" (0.877, -0.48, 1.220) (0.132, 0., 0.) (0., 0., 0.200) 0.035 "EXIT";
  Stroke_scene.text "white" (2.127, -0.48, 1.220) (0.132, 0., 0.) (0., 0., 0.200) 0.035 "STOP";
  Stroke_scene.text "white" (3.263, -0.48, 1.260) (0.100, 0., 0.) (0., 0., 0.160) 0.035 "RECOVER";
  Stroke_scene.text "white" (-0.057, -0.48, 0.020) (0.198, 0., 0.) (0., 0., 0.300) 0.035 "POLICY 1-5";
  Printf.printf "app_render_recovery: %d glb parts written\n" (13 + Stroke_scene.count ())
