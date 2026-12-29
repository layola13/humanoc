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
   tools/glb.ml; run cwd=this dir: (cd examples/app_settings && ocaml gen.ml)
   Generated .glb are gitignored, regenerated every render. *)
#use "../../tools/glb.ml";;

let () =
  (* ground slab (visualisation plinth, not upstream) *)
  Glb.write_box "base.glb" (0.000, 0.000, -0.160) (10.200, 3.600, 0.320) 0.0;
  (* Counter{count} SettingsGroup *)
  Glb.write_box "counter_group.glb" (-3.800, 0.000, 2.600) (1.700, 0.700, 1.100) 0.0;
  (* OtherSettings{enabled} group=counter *)
  Glb.write_box "other_group.glb" (-3.800, 0.000, 1.100) (1.700, 0.700, 1.100) 0.0;
  (* same group name merges *)
  Glb.write_box "merge_shaft.glb" (-2.400, 0.000, 1.850) (1.000, 0.700, 0.120) 0.0;
  (* same group name merges *)
  Glb.write_box "merge_head.glb" (-1.900, 0.000, 1.850) (0.340, 0.500, 0.340) 45.0;
  (* settings.toml [counter] section *)
  Glb.write_box "toml_section.glb" (-0.900, 0.000, 1.850) (1.700, 0.700, 2.200) 0.0;
  (* CounterDisplay text (UI excluded) *)
  Glb.write_box "display_top.glb" (1.900, 0.000, 3.250) (2.600, 0.700, 0.140) 0.0;
  (* CounterDisplay text (UI excluded) *)
  Glb.write_box "display_bot.glb" (1.900, 0.000, 1.550) (2.600, 0.700, 0.140) 0.0;
  (* CounterDisplay text (UI excluded) *)
  Glb.write_box "display_left.glb" (0.600, 0.000, 2.400) (0.140, 0.700, 1.700) 0.0;
  (* CounterDisplay text (UI excluded) *)
  Glb.write_box "display_right.glb" (3.200, 0.000, 2.400) (0.140, 0.700, 1.700) 0.0;
  (* Count: N (or Disabled) *)
  Glb.write_box "count_value.glb" (1.900, 0.000, 2.400) (1.200, 0.700, 0.600) 0.0;
  (* Space: count += 1 *)
  Glb.write_box "space_plus.glb" (1.200, 0.000, 0.750) (1.200, 0.700, 0.900) 0.0;
  (* Backspace/Delete: count -= 1 *)
  Glb.write_box "backspace_minus.glb" (2.700, 0.000, 0.750) (1.200, 0.700, 0.900) 0.0;
  (* SaveSettingsDeferred(0.1s) *)
  Glb.write_box "save_deferred.glb" (4.100, 0.000, 2.200) (1.300, 0.700, 1.000) 0.0;
  (* close: SaveSettingsSync + AppExit *)
  Glb.write_box "save_sync_exit.glb" (4.100, 0.000, 0.750) (1.300, 0.700, 1.000) 0.0;
  print_endline "app_settings: 15 glb parts written"
