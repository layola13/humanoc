(* Bevy examples/app/empty.rs (MIT/Apache upstream) -> GLB parts.
   App::new().run() and nothing else: no plugins, no systems,
   no window content. One lone App block on the plinth is
   the whole semantics.
   Visualisation: blocks=bodies/systems/states/plugins,
   bars=flow/time, colour+height encode the semantics named
   per part below; scene Z-up, camera/light in app_empty.humanoc.
   BLOCKED / excluded (registered, not faked):
   - Nothing to render upstream; no bob surface needed.
   - Runner immediately exits (no winit plugin added).
   Parts are GLB (AGENTS.md default, not OBJ) via
   tools/hb_geometry.ml (hb_geometry cuboid); run cwd=this dir: (cd examples/app_empty && ocaml gen.ml)
   Generated .glb are gitignored, regenerated every render. *)
#use "../../tools/hb_geometry.ml";;

let () =
  (* ground slab (visualisation plinth, not upstream) *)
  Hb_geometry.box_scene "base.glb" (0.000, 0.000, -0.160) (10.200, 3.600, 0.320) 0.0;
  (* App::new().run() - empty application *)
  Hb_geometry.box_scene "app.glb" (0.000, 0.000, 1.000) (2.000, 0.700, 2.000) 0.0;
  print_endline "app_empty: 2 glb parts written"
