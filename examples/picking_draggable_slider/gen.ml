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
  Hb_geometry.box_scene "board.glb" (0., 0., -0.03) (9.6, 5.2, 0.06) 0.;
  (* Slider track + end stops, standing facing camera. *)
  Hb_geometry.box_scene "track.glb" (0., 0., 1.15) (6.4, 0.3, 0.42) 0.;
  Hb_geometry.box_scene "stop_left.glb" (-3.35, 0., 1.15)
    (0.22, 0.36, 0.9) 0.;
  Hb_geometry.box_scene "stop_right.glb" (3.35, 0., 1.15)
    (0.22, 0.36, 0.9) 0.;
  Hb_geometry.box_scene "post_left.glb" (-2.8, 0.1, 0.5)
    (0.2, 0.2, 1.0) 0.;
  Hb_geometry.box_scene "post_right.glb" (2.8, 0.1, 0.5)
    (0.2, 0.2, 1.0) 0.;
  (* SliderFill in dragging-bright colour, left half. *)
  Hb_geometry.box_scene "fill.glb" (-1.6, -0.19, 1.15)
    (3.2, 0.1, 0.3) 0.;
  (* Thumb knob + pointer cone, centred x=0. *)
  Hb_geometry.sphere_scene "thumb.glb" (0., -0.28, 1.15) 0.42 28 18;
  Hb_geometry.cone_scene "cursor.glb" (0., -0.75, 2.5) (0., -0.75, 1.95)
    0.22 24;
  (* Capture lamp + CaptureEnabled toggle tile. *)
  Hb_geometry.box_scene "capture_lamp.glb" (-3.3, -1.8, 0.42)
    (0.95, 0.16, 0.5) 0.;
  Hb_geometry.box_scene "capture_toggle.glb" (3.3, -1.8, 0.42)
    (0.95, 0.16, 0.5) 0.;
  (* Value readout bars behind the track. *)
  for i = 0 to 4 do
    Hb_geometry.box_scene
      (Printf.sprintf "value_bar_%d.glb" i)
      (-2.4 +. 1.2 *. float_of_int i, 1.9,
       0.55 +. 0.24 *. float_of_int i)
      (0.8, 0.14, 0.16) 0.
  done;
  Stroke_scene.text "lbl" (-2.2, 1.8, 2.6) (0.35, 0., 0.)
    (0., 0., 0.35) 0.056 "CAPTURE ON";
  print_endline "picking_draggable_slider: 16 glb parts written"
