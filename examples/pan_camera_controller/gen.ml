(* Bevy examples/camera/pan_camera_controller.rs -> GLB parts
   (MIT/Apache upstream). Upstream is a 2D example: Camera2d +
   PanCamera over a Sprite of branding/bevy_bird_dark.png.
   Sprite/2D is excluded by AGENTS.md and the texture cannot
   be driven, so the subject is a geometric stand-in: a flat
   panel carrying a blocky bird emblem (body/head/wing/beak/
   eye boxes flush on the panel face), registered as such in
   pan_camera_controller.humanoc -- no texture is faked.
   Scene Z-up: panel 6x4 centred (0,0,2), emblem on its -Y
   face toward the camera. Default part format is GLB, not
   OBJ (AGENTS.md), via hb_geometry cuboid via tools/hb_geometry.ml (hb_cli geometry); run with cwd = this
   directory (tools/humanoc.ml does that on every
   build/render); generated .glb parts are gitignored and
   regenerated each run. *)
#use "../../tools/hb_geometry.ml";;

let () =
  (* Similarity redo (line7): panel removed -- upstream sprite
     sits directly on the clear colour, no panel border. *)
  (* emblem boxes: centre (x,z), size (sx,sz), depth 0.1 with
     back flush on the panel front face y=-0.05 *)
  (* base layer flush on the panel, detail layer flush on the
     base layer's front face; boxes abut, never interpenetrate
     (bob verify fail-closes on overlap warnings) *)
  List.iter
    (fun (name, cx, cy, cz, sx, sz) ->
       Hb_geometry.box_scene name (cx, cy, cz) (sx, 0.1, sz) 0.)
    [ ("bird_body.glb", -0.4, -0.1, 1.85, 2.4, 1.3);
      ("bird_head.glb", 1.35, -0.1, 2.8, 1.1, 1.1);
      ("bird_tail.glb", -2.0, -0.1, 2.375, 0.8, 0.55);
      ("bird_wing.glb", -0.6, -0.2, 2.0, 1.4, 0.75);
      ("bird_beak.glb", 2.175, -0.2, 2.725, 0.55, 0.35);
      ("bird_eye.glb", 1.5, -0.2, 3.0, 0.22, 0.22) ];
  print_endline "pan_camera_controller: 7 glb parts written"
