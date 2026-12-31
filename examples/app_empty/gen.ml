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
#use "../../tools/stroke_scene.ml";;

let () =
  (* ground slab (visualisation plinth, not upstream) *)
  Hb_geometry.box_scene "base.glb" (0.000, 0.000, -0.160) (6.200, 2.600, 0.320) 0.0;
  (* App::new().run() - empty application *)
  Hb_geometry.box_scene "app.glb" (0.000, 0.000, 1.000) (2.000, 0.700, 2.000) 0.0;
  (* detail batch1: labels so the lone block reads as the
     empty App (no-label cap), white neon front plane *)
  Stroke_scene.text "white" (-0.558, -0.48, 0.820) (0.297, 0., 0.) (0., 0., 0.450) 0.035 "APP";
  Stroke_scene.text "white" (-0.785, -0.48, 2.200) (0.251, 0., 0.) (0., 0., 0.380) 0.035 "EMPTY";
  Printf.printf "app_empty: %d glb parts written\n" (2 + Stroke_scene.count ())
