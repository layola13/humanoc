(* Generator for examples/visibility_range: Bevy
   examples/3d/visibility_range.rs semantic copy
   (MIT/Apache-2.0 bevy). Upstream HLOD demo: 50x50
   plane srgb(0.1,0.2,0.1); FlightHelmet (high-poly) and
   FlightHelmetLowPoly glTF scenes both at the origin
   with VisibilityRange high start 0..0 end 3..4, low
   start 3..4 end 8..9 (use_aabb=false), cross-fading by
   camera distance; keys 1/2/3 force both/high-only/
   low-only, WASD/wheel zoom+pan (min distance 0.5),
   Space toggles Depth+Normal prepass, optional
   --no-cpu-culling (NoCpuCulling). DirectionalLight
   FULL_DAYLIGHT shadows, cascade max 30; camera
   (0.7,0.7,1)->(0,0.3,0), pisa env light 150.
   Bevy Y-up (x,y,z) -> humanoc Z-up (x,-z,y).
   Baked state: default camera distance ~1.28 < 3, so
   upstream shows ONLY the high-poly helmet and the
   low-poly one is range-hidden; this static project
   therefore contains the high-poly proxy and omits the
   low-poly model, which is the correct default frame.
   PIPELINE BLOCKED, not faked: bob project form has no
   VisibilityRange/HLOD cross-fade, camera-distance
   switching, CPU/GPU culling mode, or prepass toggle,
   and no interactive camera -- zooming out past 3..4
   (low-poly) or 8..9 (culled) cannot happen here.
   Approximations: FlightHelmet glTF + pisa env maps
   not copied (detailed proxy dome/visor/pods/ridge/
   stripe/base parts, area fill); bob default world
   approximates default clear colour; help text UI
   excluded.
   Run: (cd examples/visibility_range && ocaml gen.ml)
   Parts are GLB via hb_geometry (tools/hb_geometry.ml glue) (AGENTS.md default). *)
#use "../../tools/hb_geometry.ml";;

(* Scene composition lives in main.rt; geometry presets only. *)
let () =
  Hb_geometry.box_scene "plane.glb" (0., 0., -0.025) (50., 50., 0.05) 0.;
  (* high-poly helmet proxy (visible at default distance) *)
  Hb_geometry.ellipsoid_scene "helmet_dome.glb" (0., 0., 0.32)
    (0.27, 0.29, 0.32) 48 34;
  Hb_geometry.box_scene "helmet_visor.glb" (0., -0.24, 0.36)
    (0.36, 0.14, 0.24) 0.;
  Hb_geometry.box_scene "helmet_pod_l.glb" (-0.3, 0., 0.3)
    (0.12, 0.3, 0.3) 0.;
  Hb_geometry.box_scene "helmet_pod_r.glb" (0.3, 0., 0.3)
    (0.12, 0.3, 0.3) 0.;
  Hb_geometry.box_scene "helmet_ridge.glb" (0., 0.02, 0.64)
    (0.14, 0.44, 0.1) 0.;
  Hb_geometry.box_scene "helmet_stripe.glb" (0., -0.24, 0.52)
    (0.38, 0.08, 0.07) 0.;
  Hb_geometry.box_scene "helmet_base.glb" (0., 0., 0.07)
    (0.42, 0.44, 0.14) 0.;
  print_endline "visibility_range: 8 glb parts written"
