(* Bevy examples/3d/rotate_environment_map.rs -> GLB
   parts (MIT/Apache upstream, attribution retained).
   Semantics copied: gold sphere Sphere r=1 scaled 1.25
   at origin (clearcoat 1, clearcoat roughness 0.3,
   metallic 0.9, roughness 0.1, base GOLD, scratched-gold
   normal texture); pisa skybox + EnvironmentMapLight
   (diffuse+specular ktx2, skybox brightness 5000, env
   intensity 2000) both rotating Quat::from_rotation_y
   (0.2*t); camera bevy (0,0,10) fov 27, Hdr, AcesFitted.
   Humanoc form: gold-preset sphere, pale backdrop
   sphere r=30 and abstract neon environment panels
   (windows / arches / ceiling) around it, so the sphere
   reflects a structured environment like the pisa map;
   panels are a stand-in, not the pisa photo. Frozen at
   t=0 (rotation angle 0); the rotation itself is
   blocked, registered in rotate_environment_map.humanoc.
   Bevy y-up -> bob z-up (x,y,z)->(x,-z,y): camera at
   scene (0,-10,0), panels behind the sphere at +y and
   behind the camera at -y (for front reflections).
   Default part format is GLB, not OBJ (AGENTS.md), via
   tools/hb_geometry.ml (hb_geometry); run with cwd = this directory
   (tools/humanoc.ml does that on every build/render);
   generated .glb parts are gitignored. *)
#use "../../tools/hb_geometry.ml";;

(* Gold sphere + backdrop sphere (hb_geometry sphere-uv) and
   environment panels (hb_geometry cuboid): tall bright windows
   behind the sphere, side arches, ceiling strip, and panels
   behind the camera so the gold front reflects structure too.
   Each panel is its own part. *)
let () =
  Hb_geometry.sphere_scene "gold_sphere.glb" (0., 0., 0.) 1.25 56 40;
  Hb_geometry.sphere_scene "backdrop.glb" (0., 0., 0.) 30. 40 28;
  List.iter
    (fun (name, centre, size) ->
      Hb_geometry.box_scene name centre size 0.)
    [ ("env_window_l.glb", (-6., 9., 1.), (2.6, 0.2, 8.));
      ("env_window_c.glb", (0., 10., 2.), (3.2, 0.2, 9.));
      ("env_window_r.glb", (6., 9., 1.), (2.6, 0.2, 8.));
      ("env_arch_l.glb", (-9., 0., 0.), (0.2, 5., 6.));
      ("env_arch_r.glb", (9., 0., 0.), (0.2, 5., 6.));
      ("env_ceiling.glb", (0., 2., 8.), (9., 7., 0.2));
      ("env_front_l.glb", (-5., -11., 2.), (2.4, 0.2, 7.));
      ("env_front_r.glb", (5., -11., 2.), (2.4, 0.2, 7.));
      ("env_front_top.glb", (0., -11., 6.), (7., 0.2, 2.2)) ];
  print_endline "rotate_environment_map: 11 glb parts written"
