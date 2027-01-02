(* Bevy examples/3d/fog.rs -> GLB parts (MIT/Apache upstream).
   Semantics copied: stone srgba 28221B pillars Cuboid(1,3,1) at
   (+-1.5, 1.5, +-1.5), orb Sphere::default() (r=0.5) scaled 1.75
   (r=0.875) at (0,4,0), 50 pyramid steps Cuboid(2*half, 0.5,
   2*half), half=i/2+3, centre y=-i/2+0.25 for i=0..49. Each
   pillar/step is its own GLB part (bob verify requires one piece
   per part); the sky cuboid (scale 1e6, unlit, cull none), point
   light, orbiting fog camera live in / are registered blocked in
   fog.humanoc + main.rt header. Bevy y-up -> bob z-up:
   (x,y,z)->(x,-z,y), so centres/sizes below are scene Z-up
   (pillar at Bevy (x,1.5,z) -> scene (x,-z,1.5) size (1,1,3);
   step centre height -i/2+0.25, size (2*half,2*half,0.5); orb
   at scene (0,0,4)).
   Default part format is GLB, not OBJ (AGENTS.md), via
   hb_geometry (tools/hb_geometry.ml -> hb_cli geometry
   cuboid/sphere-uv); run with cwd = this directory
   (tools/humanoc.ml does that on every build/render);
   generated .glb parts are gitignored and regenerated each run. *)
#use "../../tools/hb_geometry.ml";;

let () =
  List.iter
    (fun (name, x, z) ->
      Hb_geometry.box_scene name (x, -.z, 1.5) (1., 1., 3.) 0.)
    [ ("pillar_nx_nz.glb", -1.5, -1.5); ("pillar_px_nz.glb", 1.5, -1.5);
      ("pillar_px_pz.glb", 1.5, 1.5); ("pillar_nx_pz.glb", -1.5, 1.5) ];
  Hb_geometry.sphere_scene "orb.glb" (0., 0., 4.) 0.875 48 32;
  for i = 0 to 49 do
    let half = float_of_int i /. 2. +. 3. in
    Hb_geometry.box_scene
      (Printf.sprintf "step%02d.glb" i)
      (0., 0., -.float_of_int i /. 2. +. 0.25)
      (2. *. half, 2. *. half, 0.5) 0.
  done;
  print_endline "fog: 55 glb parts written"
