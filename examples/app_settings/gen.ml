(* Bevy examples/app/settings.rs (MIT/Apache upstream) -> GLB parts.
   SettingsPlugin persistence: Counter{count} + OtherSettings
   {enabled:true} same group 'counter' merged into one TOML
   section; Space +1, Backspace/Delete -1, deferred save
   0.1s; window close -> SaveSettingsSync + AppExit; count
   displayed (33px) unless disabled.
   Visualisation: blocks=bodies/systems/states/plugins,
   bars=flow/time, colour+height encode the semantics named
   per part below; scene Z-up, camera/light in app_settings.humanoc.
   BLOCKED / excluded (registered, not faked):
   - Reflect settings derive (iron rule: no reflection), TOML
   - file/preferences dir, window/UI text/keyboard: blocked/
   - excluded; merge + counter + save paths schematic.
   Parts are GLB (AGENTS.md default, not OBJ) via
   tools/hb_geometry.ml (hb_geometry cuboid); run cwd=this dir: (cd examples/app_settings && ocaml gen.ml)
   Generated .glb are gitignored, regenerated every render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;

let () =
  (* ground slab (visualisation plinth, not upstream) *)
  Hb_geometry.box_scene "base.glb" (0.000, 0.000, -0.160) (10.200, 3.600, 0.320) 0.0;
  (* Counter{count} SettingsGroup *)
  Hb_geometry.box_scene "counter_group.glb" (-3.800, 0.000, 2.600) (1.700, 0.700, 1.100) 0.0;
  (* OtherSettings{enabled} group=counter *)
  Hb_geometry.box_scene "other_group.glb" (-3.800, 0.000, 1.100) (1.700, 0.700, 1.100) 0.0;
  (* same group name merges *)
  Hb_geometry.box_scene "merge_shaft.glb" (-2.400, 0.000, 1.850) (1.000, 0.700, 0.200) 0.0;
  (* same group name merges *)
  Hb_geometry.box_scene "merge_head.glb" (-1.900, 0.000, 1.850) (0.440, 0.500, 0.440) 45.0;
  (* settings.toml [counter] section *)
  Hb_geometry.box_scene "toml_section.glb" (-0.900, 0.000, 1.850) (1.700, 0.700, 2.200) 0.0;
  (* CounterDisplay text (UI excluded) *)
  Hb_geometry.box_scene "display_top.glb" (1.900, 0.000, 3.250) (2.600, 0.700, 0.140) 0.0;
  (* CounterDisplay text (UI excluded) *)
  Hb_geometry.box_scene "display_bot.glb" (1.900, 0.000, 1.550) (2.600, 0.700, 0.140) 0.0;
  (* CounterDisplay text (UI excluded) *)
  Hb_geometry.box_scene "display_left.glb" (0.600, 0.000, 2.400) (0.140, 0.700, 1.700) 0.0;
  (* CounterDisplay text (UI excluded) *)
  Hb_geometry.box_scene "display_right.glb" (3.200, 0.000, 2.400) (0.140, 0.700, 1.700) 0.0;
  (* Count: N (or Disabled) *)
  Hb_geometry.box_scene "count_value.glb" (1.900, 0.000, 2.400) (1.200, 0.700, 0.600) 0.0;
  (* Space: count += 1 *)
  Hb_geometry.box_scene "space_plus.glb" (1.200, 0.000, 0.750) (1.200, 0.700, 0.900) 0.0;
  (* Backspace/Delete: count -= 1 *)
  Hb_geometry.box_scene "backspace_minus.glb" (2.700, 0.000, 0.750) (1.200, 0.700, 0.900) 0.0;
  (* SaveSettingsDeferred(0.1s) *)
  Hb_geometry.box_scene "save_deferred.glb" (4.100, 0.000, 2.200) (1.300, 0.700, 1.000) 0.0;
  (* close: SaveSettingsSync + AppExit *)
  Hb_geometry.box_scene "save_sync_exit.glb" (4.100, 0.000, 0.750) (1.300, 0.700, 1.000) 0.0;
  (* Similarity redo (docs/SIMILARITY.md): stroke labels so the
     encoding reads from the frame (no-label cap), white neon
     on the front plane; each stroke segment is its own part. *)
  Stroke_scene.text "white" (-4.460, -0.55, 2.420) (0.150, 0., 0.) (0., 0., 0.280) 0.035 "COUNTER";
  Stroke_scene.text "white" (-4.455, -0.48, 0.920) (0.211, 0., 0.) (0., 0., 0.320) 0.035 "OTHER";
  Stroke_scene.text "white" (-1.514, -0.48, 1.680) (0.251, 0., 0.) (0., 0., 0.380) 0.035 "TOML";
  Stroke_scene.text "white" (1.204, -0.55, 1.780) (0.224, 0., 0.) (0., 0., 0.340) 0.035 "COUNT";
  Stroke_scene.text "white" (0.927, -0.48, 0.580) (0.238, 0., 0.) (0., 0., 0.360) 0.035 "+1";
  Stroke_scene.text "white" (2.427, -0.48, 0.580) (0.238, 0., 0.) (0., 0., 0.360) 0.035 "-1";
  Stroke_scene.text "white" (3.550, -0.48, 2.020) (0.224, 0., 0.) (0., 0., 0.340) 0.035 "SAVE";
  Stroke_scene.text "white" (3.550, -0.48, 0.580) (0.224, 0., 0.) (0., 0., 0.340) 0.035 "EXIT";
  Printf.printf "app_settings: %d glb parts written\n" (15 + Stroke_scene.count ())
