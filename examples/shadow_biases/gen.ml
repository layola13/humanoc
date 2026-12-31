(* Bevy examples/3d/shadow_biases.rs -> GLB parts
   (MIT/Apache upstream). Semantics copied (see
   shadow_biases.humanoc for lights/camera and the blocked
   shadow-bias concept gap): 151 white spheres r=0.25 in a
   row receding from the camera -- bevy z = 0,-2,...,-300,
   height 2 when z mod 4 = 0 else resting height 0.25, so
   high/low alternate -- over a white 600x600 ground plane.
   Upstream all spheres share one mesh handle and one white
   material; here each instance is its own GLB part
   (sphere_y000..sphere_y300 by humanoc y) because bob
   verify requires one piece per part -- a merged spheres
   part fails "part pieces != 1" (tried, registered).
   Bevy Y-up is mapped to humanoc Z-up, (x,y,z) -> (x,-z,y):
   the row runs along +y (0..300), heights become z. The
   ground slab top is at z=0, 0.1 thick, so every part is
   a closed solid (verify: volume > 0). Default part
   format is GLB, not OBJ (AGENTS.md), via tools/hb_geometry.ml (hb_geometry);
   run with cwd = this directory (tools/humanoc.ml does
   that on every build/render); generated .glb parts are
   gitignored and regenerated each run. *)
#use "../../tools/hb_geometry.ml";;


(* Spheres/boxes: hb_geometry sphere-uv/cuboid via Hb_geometry. *)

let () =
  (* bevy z_i32 = -300..0 step 2, i.e. humanoc y = 300..0;
     iterate k = 0..150 from the camera end: y = 2k,
     height 2 for even k (bevy z mod 4 = 0), else 0.25 *)
  for k = 0 to 150 do
    let y = 2 * k in
    let z = if k mod 2 = 0 then 2. else 0.25 in
    Hb_geometry.sphere_scene
      (Printf.sprintf "sphere_y%03d.glb" y)
      (0., float_of_int y, z) 0.25 40 28
  done;
  (* white ground plane, bevy size 600x600 at origin *)
  Hb_geometry.box_scene "ground.glb" (0., 0., -0.05) (600., 600., 0.1) 0.;
  print_endline "shadow_biases: 152 glb parts written (151 spheres + ground)"
