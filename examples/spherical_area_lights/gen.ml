(* Bevy examples/3d/spherical_area_lights.rs -> GLB parts
   (MIT/Apache-2.0 upstream bevy; attribution retained).
   Semantics copied: COUNT=6 sphere lights, percent=i/6,
   x=-2+percent*4, radius=percent*0.4 (0, 1/15, 2/15, 0.2,
   4/15, 1/3), centre bevy (x,0.3,0), unlit srgb(0.5,0.5,1)
   sphere scaled by radius; floor Plane3d 100x100 srgb
   (0.2,0.2,0.2) perceptual_roughness 0.08. The radius=0
   sphere has scale 0 upstream (invisible), so no part is
   written for i=0; its point light (radius 0) is in the
   .humanoc. Floor is a 30x30 slab (100x100 clipped by the
   camera frustum anyway; bob ground off, see .humanoc).
   Bevy y-up -> bob z-up: (x,y,z)->(x,-z,y), centres below
   are scene Z-up. Default part format is GLB, not OBJ
   (AGENTS.md), via tools/hb_geometry.ml (hb_geometry); run with cwd = this
   directory (tools/humanoc.ml does that on every
   build/render); generated .glb parts are gitignored. *)
#use "../../tools/hb_geometry.ml";;



let () =
  Hb_geometry.box_scene "floor.glb" (0., 0., -0.05) (30., 30., 0.1) 0.;
  for i = 1 to 5 do
    let percent = float_of_int i /. 6. in
    let x = -2. +. percent *. 4. in
    let radius = percent *. 0.4 in
    Hb_geometry.sphere_scene
      (Printf.sprintf "sphere%d.glb" i)
      (x, 0., 0.3) radius 48 32
  done;
  print_endline "spherical_area_lights: 6 glb parts written"
