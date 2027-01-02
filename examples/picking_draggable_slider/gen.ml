(* Bevy examples/picking/draggable_slider.rs (MIT/Apache
   upstream) -> GLB parts. Upstream: a UI slider (track,
   SliderFill, thumb) demonstrating PointerCaptureMap:
   on PointerDragStart the pointer is captured to the
   slider entity (when CaptureEnabled) so dragging keeps
   working outside the slider bounds, fill brightens to
   COLOR_FILL_DRAGGING; PointerDrag updates the value
   from pointer position; PointerDragEnd releases the
   capture and restores COLOR_FILL.
   Replay form (see .humanoc header): 3D visualization --
   track bar, bright fill bar, thumb knob + pointer cone
   sweeping along (and past) the track on one pendulum
   bone, capture lamp lit, value bars behind.
   Parts are GLB (AGENTS.md default, not OBJ) via
   hb_geometry primitives via tools/hb_geometry.ml (hb_cli geometry); run with cwd = this directory; generated
   .glb parts are gitignored, regenerated every render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;

let () =
  Hb_geometry.box_scene "board.glb" (0., 0.55, 1.65) (10.6, 0.18, 5.9) 0.;
  (* Slider track + end stops, standing facing camera. *)
  Hb_geometry.box_scene "track.glb" (0., 0., 2.45) (5.6, 0.26, 0.34) 0.;
  Hb_geometry.box_scene "stop_left.glb" (-2.92, 0., 2.45)
    (0.2, 0.3, 0.7) 0.;
  Hb_geometry.box_scene "stop_right.glb" (2.92, 0., 2.45)
    (0.2, 0.3, 0.7) 0.;
  Hb_geometry.box_scene "post_left.glb" (-2.5, 0.3, 1.9)
    (0.18, 0.18, 0.9) 0.;
  Hb_geometry.box_scene "post_right.glb" (2.5, 0.3, 1.9)
    (0.18, 0.18, 0.9) 0.;
  (* SliderFill in dragging-bright colour, left half. *)
  Hb_geometry.box_scene "fill.glb" (-1.4, -0.16, 2.45)
    (2.8, 0.12, 0.22) 0.;
  (* Thumb knob + pointer cone, centred x=0. *)
  Hb_geometry.sphere_scene "thumb.glb" (0., -0.3, 2.45) 0.34 28 18;
  Hb_geometry.cone_scene "cursor.glb" (0., -0.55, 3.35) (0., -0.55, 2.95)
    0.2 24;
  (* Capture lamp + CaptureEnabled toggle tile. *)
  (* Line4 residual: upstream column order -- decoy button
     row under the slider, toggle+reset row below it; the
     green/purple tiles no longer overlap the blue row. *)
  Hb_geometry.box_scene "capture_lamp.glb" (-1.35, -0.1, 0.3)
    (2.3, 0.24, 0.5) 0.;
  Hb_geometry.box_scene "capture_toggle.glb" (1.35, -0.1, 0.3)
    (1.5, 0.24, 0.5) 0.;
  (* Decoy buttons A-E (value bars) under the track. *)
  for i = 0 to 4 do
    Hb_geometry.box_scene
      (Printf.sprintf "value_bar_%d.glb" i)
      (-2.4 +. 1.2 *. float_of_int i, 0.05, 1.05)
      (1.0, 0.22, 0.5) 0.
  done;
  Stroke_scene.text "lbl" (-1.93, 0.0, 3.35) (0.3, 0., 0.)
    (0., 0., 0.3) 0.05 "CAPTURE ON";
  print_endline "picking_draggable_slider: 16 glb parts written"
