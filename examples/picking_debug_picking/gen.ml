(* Bevy examples/picking/debug_picking.rs (MIT/Apache
   upstream) -> GLB parts. Upstream is the simple_picking
   scene (white Circle r=4 base, click-spawned Cuboid 0.5
   srgb(124,144,255) stack, drag-rotate cubes, PointLight
   (4,8,4), Camera3d (-2.5,4.5,9) -> origin) plus
   DebugPickingPlugin: DebugPickingMode starts Normal,
   F3 cycles Disabled -> Normal -> Noisy -> Disabled,
   picking events are logged (Normal at debug level,
   Noisy at trace level) as the debug overlay/feedback.
   Replay form (see .humanoc header): base disc + 3-cube
   stack + pointer cone, three mode lamps in front
   (Disabled gray / Normal green / Noisy orange) dipping
   in turn by amplitude, and neon event-log bars behind
   rising/falling like log lines. Bevy y-up -> bob z-up
   (x,y,z)->(x,-z,y) baked into part positions.
   Parts are GLB (AGENTS.md default, not OBJ) via
   hb_geometry primitives via tools/hb_geometry.ml (hb_cli geometry); run with cwd = this directory; generated
   .glb parts are gitignored, regenerated every render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;

let () =
  Hb_geometry.disc_scene "base.glb" (0., 0., 0.02) 4. 0.04 64;
  for n = 0 to 2 do
    Hb_geometry.box_scene
      (Printf.sprintf "cube_%d.glb" n)
      (0., 0., 0.25 +. 0.55 *. float_of_int n)
      (0.5, 0.5, 0.5) 0.
  done;
  Hb_geometry.cone_scene "cursor.glb" (0., -1.5, 2.55) (0., -1.5, 2.05)
    0.13 24;
  (* Debug mode lamps: Disabled / Normal / Noisy tiles. *)
  Hb_geometry.box_scene "mode_disabled.glb" (-1.7, -3.1, 0.3)
    (0.45, 0.14, 0.22) 0.;
  Hb_geometry.box_scene "mode_normal.glb" (0., -3.1, 0.3)
    (0.45, 0.14, 0.22) 0.;
  Hb_geometry.box_scene "mode_noisy.glb" (1.7, -3.1, 0.3)
    (0.45, 0.14, 0.22) 0.;
  (* Event-log bars behind the stack (debug/trace lines). *)
  for i = 0 to 4 do
    Hb_geometry.box_scene
      (Printf.sprintf "log_bar_%d.glb" i)
      (-2.4 +. 1.2 *. float_of_int i, 2.2,
       0.7 +. 0.22 *. float_of_int (i mod 3))
      (0.55, 0.14, 0.12) 0.
  done;
  Stroke_scene.text "lbl" (-1.2, 2.6, 2.2) (0.26, 0., 0.)
    (0., 0., 0.26) 0.042 "F3 DEBUG";
  print_endline "picking_debug_picking: 13 glb parts written"
