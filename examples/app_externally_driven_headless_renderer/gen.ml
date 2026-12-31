(* Bevy examples/app/externally_driven_headless_renderer.rs (MIT/Apache upstream) -> GLB parts.
   Externally pumped renderer: no winit, WindowPlugin with
   no primary window + DontExit, finish/cleanup by hand,
   500x500 render target, Camera3d at origin, scene Circle
   r=4 white + Cuboid 2 srgb(124,144,255) at y=1, PointLight
   (4,8,4); 10 screenshot+update pumps, then 2 extra updates
   for readback; camera orbits radius 10, angle frame*0.3.
   Visualisation: blocks=bodies/systems/states/plugins,
   bars=flow/time, colour+height encode the semantics named
   per part below; scene Z-up, camera/light in app_externally_driven_headless_renderer.humanoc.
   BLOCKED / excluded (registered, not faked):
   - SubApps/wgpu device poll, Screenshot readback to disk:
   - no bob surface; pumps shown as 10+2 tick bars, orbit as
   - camera markers. Cube/base keep upstream size/colour.
   Parts are GLB (AGENTS.md default, not OBJ) via
   tools/hb_geometry.ml (hb_geometry cuboid); run cwd=this dir: (cd examples/app_externally_driven_headless_renderer && ocaml gen.ml)
   Generated .glb are gitignored, regenerated every render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;

let () =
  (* ground slab (visualisation plinth, not upstream) *)
  Hb_geometry.box_scene "base.glb" (0.000, 0.000, -0.160) (10.200, 3.600, 0.320) 0.0;
  (* Circle r=4 white base (slab approx) *)
  Hb_geometry.box_scene "circle_base.glb" (-1.600, 0.000, 0.060) (5.200, 3.000, 0.120) 0.0;
  (* Cuboid 2x2x2 srgb(124,144,255) at y=1 *)
  Hb_geometry.box_scene "cube.glb" (-1.600, 0.000, 1.120) (2.000, 1.400, 2.000) 0.0;
  (* 500x500 render target texture *)
  Hb_geometry.box_scene "target_top.glb" (2.900, 0.000, 3.300) (2.200, 0.700, 0.140) 0.0;
  (* 500x500 render target texture *)
  Hb_geometry.box_scene "target_bot.glb" (2.900, 0.000, 1.100) (2.200, 0.700, 0.140) 0.0;
  (* 500x500 render target texture *)
  Hb_geometry.box_scene "target_left.glb" (1.800, 0.000, 2.200) (0.140, 0.700, 2.200) 0.0;
  (* 500x500 render target texture *)
  Hb_geometry.box_scene "target_right.glb" (4.000, 0.000, 2.200) (0.140, 0.700, 2.200) 0.0;
  (* screenshot + bw.update() pump (10) [0] *)
  Hb_geometry.box_scene "pump_0.glb" (1.300, 0.000, 0.550) (0.090, 0.700, 0.420) 0.0;
  (* screenshot + bw.update() pump (10) [1] *)
  Hb_geometry.box_scene "pump_1.glb" (1.640, 0.000, 0.550) (0.090, 0.700, 0.420) 0.0;
  (* screenshot + bw.update() pump (10) [2] *)
  Hb_geometry.box_scene "pump_2.glb" (1.980, 0.000, 0.550) (0.090, 0.700, 0.420) 0.0;
  (* screenshot + bw.update() pump (10) [3] *)
  Hb_geometry.box_scene "pump_3.glb" (2.320, 0.000, 0.550) (0.090, 0.700, 0.420) 0.0;
  (* screenshot + bw.update() pump (10) [4] *)
  Hb_geometry.box_scene "pump_4.glb" (2.660, 0.000, 0.550) (0.090, 0.700, 0.420) 0.0;
  (* screenshot + bw.update() pump (10) [5] *)
  Hb_geometry.box_scene "pump_5.glb" (3.000, 0.000, 0.550) (0.090, 0.700, 0.420) 0.0;
  (* screenshot + bw.update() pump (10) [6] *)
  Hb_geometry.box_scene "pump_6.glb" (3.340, 0.000, 0.550) (0.090, 0.700, 0.420) 0.0;
  (* screenshot + bw.update() pump (10) [7] *)
  Hb_geometry.box_scene "pump_7.glb" (3.680, 0.000, 0.550) (0.090, 0.700, 0.420) 0.0;
  (* screenshot + bw.update() pump (10) [8] *)
  Hb_geometry.box_scene "pump_8.glb" (4.020, 0.000, 0.550) (0.090, 0.700, 0.420) 0.0;
  (* screenshot + bw.update() pump (10) [9] *)
  Hb_geometry.box_scene "pump_9.glb" (4.360, 0.000, 0.550) (0.090, 0.700, 0.420) 0.0;
  (* 2 extra updates for GPU readback [0] *)
  Hb_geometry.box_scene "extra_pump_0.glb" (4.050, 0.000, 0.550) (0.090, 0.700, 0.420) 0.0;
  (* 2 extra updates for GPU readback [1] *)
  Hb_geometry.box_scene "extra_pump_1.glb" (4.390, 0.000, 0.550) (0.090, 0.700, 0.420) 0.0;
  (* update_camera orbit radius 10 angle=frame*0.3 *)
  Hb_geometry.box_scene "camera_orbit_0.glb" (-3.900, 0.000, 3.350) (0.320, 0.700, 0.320) 0.0;
  (* update_camera orbit radius 10 angle=frame*0.3 *)
  Hb_geometry.box_scene "camera_orbit_1.glb" (-2.750, 0.000, 3.350) (0.320, 0.700, 0.320) 0.0;
  (* update_camera orbit radius 10 angle=frame*0.3 *)
  Hb_geometry.box_scene "camera_orbit_2.glb" (-1.600, 0.000, 3.350) (0.320, 0.700, 0.320) 0.0;
  (* update_camera orbit radius 10 angle=frame*0.3 *)
  Hb_geometry.box_scene "camera_orbit_3.glb" (-0.450, 0.000, 3.350) (0.320, 0.700, 0.320) 0.0;
  (* update_camera orbit radius 10 angle=frame*0.3 *)
  Hb_geometry.box_scene "camera_orbit_4.glb" (0.700, 0.000, 3.350) (0.320, 0.700, 0.320) 0.0;
  (* Similarity redo (docs/SIMILARITY.md): stroke labels so the
     encoding reads from the frame (no-label cap), white neon
     on the front plane; each stroke segment is its own part. *)
  Stroke_scene.text "white" (-2.377, -0.85, 2.320) (0.251, 0., 0.) (0., 0., 0.380) 0.035 "SCENE";
  Stroke_scene.text "white" (2.009, -0.48, 2.020) (0.238, 0., 0.) (0., 0., 0.360) 0.035 "TARGET";
  Stroke_scene.text "white" (1.767, -0.48, 0.020) (0.224, 0., 0.) (0., 0., 0.340) 0.035 "10 PUMPS";
  Stroke_scene.text "white" (-2.296, -0.95, 3.620) (0.224, 0., 0.) (0., 0., 0.340) 0.035 "ORBIT";
  Printf.printf "app_externally_driven_headless_renderer: %d glb parts written\n" (24 + Stroke_scene.count ())
