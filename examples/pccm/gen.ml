(* Bevy examples/3d/pccm.rs -> GLB parts (MIT/Apache-2.0
   upstream bevy; attribution retained).
   Semantics copied: inner reflective cuboid half_size
   bevy (5,1,2) at bevy (0,-4,-2.5), white metallic 1
   reflectance 1 perceptual_roughness 0 (material in
   pccm.humanoc); outer_cube.glb room (remote asset, NOT
   copied) rebuilt as a 10x10x10 room (the light-probe
   influence volume is scale 10.01, so the room is ~10):
   black-white checker back-wall panels, quadrant floor, tinted side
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
  (* Back wall (bevy z=-5): 4x4 uv_checker_bw checker panels
     (asset TestMaterial truth), row-major from floor. *)
  for row = 0 to 3 do
    for col = 0 to 3 do
      box
        (Printf.sprintf "back_panel%d.glb" ((row * 4) + col))
        (-3.75 +. (2.5 *. float_of_int col), 5.05,
         -3.75 +. (2.5 *. float_of_int row))
        (2.5, 0.1, 2.5)
    done
  done;
  (* Quadrant floor (bevy y=-5). *)
  List.iter
    (fun (name, x, y) -> box name (x, y, -5.05) (5., 5., 0.1))
    [ ("floor_fl.glb", -2.5, -2.5); ("floor_fr.glb", 2.5, -2.5);
      ("floor_bl.glb", -2.5, 2.5); ("floor_br.glb", 2.5, 2.5) ];
  (* Side walls, ceiling + bright panel, front wall. *)
  for row = 0 to 3 do
    for col = 0 to 3 do
      let y = -3.75 +. (2.5 *. float_of_int col) in
      let z = -3.75 +. (2.5 *. float_of_int row) in
      box (Printf.sprintf "wall_left%d.glb" ((row * 4) + col))
        (-5.05, y, z) (0.1, 2.5, 2.5);
      box (Printf.sprintf "wall_right%d.glb" ((row * 4) + col))
        (5.05, y, z) (0.1, 2.5, 2.5)
    done
  done;
  box "ceiling.glb" (0., 0., 5.05) (10., 10., 0.1);
  box "ceiling_panel.glb" (0., 0.5, 4.92) (4.5, 4.5, 0.12);
  box "front_wall.glb" (0., -5.05, 0.) (10., 0.1, 10.);
  box "front_panel.glb" (0., -4.92, 1.5) (5., 0.12, 3.);
  print_endline "pccm: 57 glb parts written"
