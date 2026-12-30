(* Bevy examples/3d/pccm.rs -> GLB parts (MIT/Apache-2.0
   upstream bevy; attribution retained).
   Semantics copied: inner reflective cuboid half_size
   bevy (5,1,2) at bevy (0,-4,-2.5), white metallic 1
   reflectance 1 perceptual_roughness 0 (material in
   pccm.humanoc); outer_cube.glb room (remote asset, NOT
   copied) rebuilt as a 10x10x10 room (the light-probe
   influence volume is scale 10.01, so the room is ~10):
   coloured back-wall panels, quadrant floor, tinted side
   walls, ceiling with a bright panel, front wall behind
   the camera -- all so the chrome slab has a room to
   reflect, which is the whole point of the example.
   Bevy y-up -> bob z-up: (x,y,z)->(x,-z,y): slab centre
   scene (0,2.5,-4) size (10,4,2), room x/y/z in +-5.
   Default part format is GLB, not OBJ (AGENTS.md), via
   hb_geometry cuboid via tools/hb_geometry.ml (hb_cli geometry); run with cwd = this directory; generated
   .glb parts are gitignored. *)
#use "../../tools/hb_geometry.ml";;

let box name centre size = Hb_geometry.box_scene name centre size 0.

let () =
  (* Inner chrome slab (the PCCM test surface). *)
  box "inner_cube.glb" (0., 2.5, -4.) (10., 4., 2.);
  (* Back wall (bevy z=-5) as 4 coloured panels + header. *)
  List.iteri
    (fun i x ->
      box
        (Printf.sprintf "back_panel%d.glb" i)
        (x, 5.05, -1.25) (2.5, 0.1, 7.5))
    [ -3.75; -1.25; 1.25; 3.75 ];
  box "back_header.glb" (0., 5.05, 3.75) (10., 0.1, 2.5);
  (* Quadrant floor (bevy y=-5). *)
  List.iter
    (fun (name, x, y) -> box name (x, y, -5.05) (5., 5., 0.1))
    [ ("floor_fl.glb", -2.5, -2.5); ("floor_fr.glb", 2.5, -2.5);
      ("floor_bl.glb", -2.5, 2.5); ("floor_br.glb", 2.5, 2.5) ];
  (* Side walls, ceiling + bright panel, front wall. *)
  box "wall_left.glb" (-5.05, 0., 0.) (0.1, 10., 10.);
  box "wall_right.glb" (5.05, 0., 0.) (0.1, 10., 10.);
  box "ceiling.glb" (0., 0., 5.05) (10., 10., 0.1);
  box "ceiling_panel.glb" (0., 0.5, 4.92) (4.5, 4.5, 0.12);
  box "front_wall.glb" (0., -5.05, 0.) (10., 0.1, 10.);
  box "front_panel.glb" (0., -4.92, 1.5) (5., 0.12, 3.);
  print_endline "pccm: 16 glb parts written"
