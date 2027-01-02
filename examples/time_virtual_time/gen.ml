(* Bevy examples/time/virtual_time.rs (MIT/Apache upstream) -> GLB parts.
   Two sprites x=sin(elapsed)*500: Real-time sprite (white)
   and Virtual-time sprite (GOLD, y=-160) starting at
   relative_speed 2; Space pause toggle, Up/Down speed
   +-1 clamped 0.25..5; info text refreshed on_real_timer
   250ms. Lanes show sin positions, virtual phase doubled.
   Visualisation: blocks=bodies/systems/states/plugins,
   bars=flow/time, colour+height encode the semantics named
   per part below; scene Z-up, camera/light in time_virtual_time.humanoc.
   BLOCKED / excluded (registered, not faked):
   - Sprite asset/UI text/keyboard: excluded; GOLD colour and
   - 2x phase kept, lanes schematic.
   Parts are GLB (AGENTS.md default, not OBJ) via
   hb_geometry (tools/hb_geometry.ml glue); run cwd=this dir: (cd examples/time_virtual_time && ocaml gen.ml)
   Generated .glb are gitignored, regenerated every render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;

let () =
  (* ground slab (visualisation plinth, not upstream) *)
  Hb_geometry.box_scene "base.glb" (0.000, 0.000, -0.160) (10.200, 3.600, 0.320) 0.0;
  (* Real time lane (unscaled, unpaused) *)
  Hb_geometry.box_scene "real_lane.glb" (0.000, 0.000, 2.700) (8.800, 0.700, 0.140) 0.0;
  (* Virtual time lane (scaled/paused), sprite y=-160 upstream *)
  Hb_geometry.box_scene "virtual_lane.glb" (0.000, 0.000, 1.200) (8.800, 0.700, 0.140) 0.0;
  (* Real sprite x=sin(elapsed)*500 (samples) *)
  Hb_geometry.box_scene "real_sprite_0.glb" (0.000, 0.000, 2.700) (0.550, 0.700, 0.550) 0.0;
  (* Virtual GOLD sprite, relative_speed=2 phase *)
  Hb_geometry.box_scene "virtual_sprite_0.glb" (0.000, 0.000, 1.200) (0.550, 0.700, 0.550) 0.0;
  (* Real sprite x=sin(elapsed)*500 (samples) *)
  Hb_geometry.box_scene "real_sprite_1.glb" (2.820, 0.000, 2.700) (0.550, 0.700, 0.550) 0.0;
  (* Virtual GOLD sprite, relative_speed=2 phase *)
  Hb_geometry.box_scene "virtual_sprite_1.glb" (3.507, 0.000, 1.200) (0.550, 0.700, 0.550) 0.0;
  (* Real sprite x=sin(elapsed)*500 (samples) *)
  Hb_geometry.box_scene "real_sprite_2.glb" (3.507, 0.000, 2.700) (0.550, 0.700, 0.550) 0.0;
  (* Virtual GOLD sprite, relative_speed=2 phase *)
  Hb_geometry.box_scene "virtual_sprite_2.glb" (-1.594, 0.000, 1.200) (0.550, 0.700, 0.550) 0.0;
  (* Real sprite x=sin(elapsed)*500 (samples) *)
  Hb_geometry.box_scene "real_sprite_3.glb" (1.539, 0.000, 2.700) (0.550, 0.700, 0.550) 0.0;
  (* Virtual GOLD sprite, relative_speed=2 phase *)
  Hb_geometry.box_scene "virtual_sprite_3.glb" (-2.782, 0.000, 1.200) (0.550, 0.700, 0.550) 0.0;
  (* Real sprite x=sin(elapsed)*500 (samples) *)
  Hb_geometry.box_scene "real_sprite_4.glb" (-1.594, 0.000, 2.700) (0.550, 0.700, 0.550) 0.0;
  (* Virtual GOLD sprite, relative_speed=2 phase *)
  Hb_geometry.box_scene "virtual_sprite_4.glb" (2.857, 0.000, 1.200) (0.550, 0.700, 0.550) 0.0;
  (* Real sprite x=sin(elapsed)*500 (samples) *)
  Hb_geometry.box_scene "real_sprite_5.glb" (-3.521, 0.000, 2.700) (0.550, 0.700, 0.550) 0.0;
  (* Virtual GOLD sprite, relative_speed=2 phase *)
  Hb_geometry.box_scene "virtual_sprite_5.glb" (1.484, 0.000, 1.200) (0.550, 0.700, 0.550) 0.0;
  (* Real sprite x=sin(elapsed)*500 (samples) *)
  Hb_geometry.box_scene "real_sprite_6.glb" (-2.782, 0.000, 2.700) (0.550, 0.700, 0.550) 0.0;
  (* Virtual GOLD sprite, relative_speed=2 phase *)
  Hb_geometry.box_scene "virtual_sprite_6.glb" (-3.557, 0.000, 1.200) (0.550, 0.700, 0.550) 0.0;
  (* Space: toggle pause Virtual *)
  Hb_geometry.box_scene "pause_toggle.glb" (-3.400, 0.000, 0.400) (1.700, 0.700, 0.600) 0.0;
  (* Up: speed +1 (clamp 0.25..5) *)
  Hb_geometry.box_scene "speed_up.glb" (-1.200, 0.000, 0.400) (1.700, 0.700, 0.600) 0.0;
  (* Down: speed -1 *)
  Hb_geometry.box_scene "speed_down.glb" (1.000, 0.000, 0.400) (1.700, 0.700, 0.600) 0.0;
  (* info text on_real_timer 250ms *)
  Hb_geometry.box_scene "info_refresh.glb" (3.300, 0.000, 0.400) (2.000, 0.700, 0.350) 0.0;
  (* Similarity redo (docs/SIMILARITY.md): stroke labels so the
     encoding reads from the frame (no-label cap), white neon
     on the front plane; each stroke segment is its own part. *)
  Stroke_scene.text "white" (-4.282, -0.48, 3.020) (0.238, 0., 0.) (0., 0., 0.360) 0.035 "REAL";
  Stroke_scene.text "white" (-4.641, -0.48, 1.560) (0.190, 0., 0.) (0., 0., 0.300) 0.035 "VIRTUAL 2X";
  Stroke_scene.text "white" (-3.940, -0.48, 0.260) (0.180, 0., 0.) (0., 0., 0.280) 0.035 "PAUSE";
  Stroke_scene.text "white" (-1.875, -0.48, 0.260) (0.180, 0., 0.) (0., 0., 0.280) 0.035 "+SPEED";
  Stroke_scene.text "white" (0.325, -0.48, 0.260) (0.180, 0., 0.) (0., 0., 0.280) 0.035 "-SPEED";
  Stroke_scene.text "dark" (2.970, -0.48, 0.300) (0.185, 0., 0.) (0., 0., 0.280) 0.035 "INFO";
  Printf.printf "time_virtual_time: %d glb parts written\n" (21 + Stroke_scene.count ())
