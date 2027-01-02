(* Bevy examples/picking/simple_picking.rs (MIT/Apache upstream)
   -> GLB parts. Upstream: white Circle r=4 base, PointLight
   (4,8,4) shadows, Camera3d (-2.5,4.5,9) -> origin; a UI text
   "Click Me to get a box / Drag cubes to rotate" whose click
   spawns a Cuboid 0.5 srgb(124,144,255) at
   (0, 0.25 + 0.55*n, 0) and whose hover turns the text
   CYAN_400; spawned cubes rotate on PointerDrag
   (rotate_y dx*0.02, rotate_x dy*0.02).
   Replay form (see .humanoc header): base disc + a stack of
   4 spawned cubes rotating on drag bones (top cube most),
   a pointer cone sweeping over the stack, and a cyan click
   tile standing in for the UI text button. Bevy y-up ->
   bob z-up (x,y,z)->(x,-z,y) baked into part positions.
   Parts are GLB (AGENTS.md default, not OBJ) via
   hb_geometry primitives via tools/hb_geometry.ml (hb_cli geometry); run with cwd = this directory; generated
   .glb parts are gitignored, regenerated every render. *)
#use "../../tools/hb_geometry.ml";;

let () =
  (* Circle r=4 base: hb_geometry cylinder disc, top z=0.04. *)
  Hb_geometry.disc_scene "base.glb" (0., 0., 0.02) 4. 0.04 64;
  (* 4 spawned cubes, upstream stack heights 0.25+0.55*n. *)
  for n = 0 to 3 do
    Hb_geometry.box_scene
      (Printf.sprintf "cube_%d.glb" n)
      (0., 0., 0.25 +. 0.55 *. float_of_int n)
      (0.5, 0.5, 0.5) 0.
  done;
  (* Pointer cone, tip down: hb_geometry cone base->tip. *)
  Hb_geometry.cone_scene "cursor.glb" (0., -1.5, 2.62) (0., -1.5, 2.42)
    0.07 24;
  (* Click tile: replay stand-in for the UI text button.
     Line4 residual: shrunk/moved to disc edge so the
     invented tile/cursor no longer dominate frame 0. *)
  Hb_geometry.box_scene "click_tile.glb" (-2.75, -2.15, 0.22)
    (0.62, 0.1, 0.3) 0.;
  print_endline "picking_simple_picking: 7 glb parts written"
