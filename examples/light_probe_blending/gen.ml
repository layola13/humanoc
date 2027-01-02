(* Bevy examples/3d/light_probe_blending.rs -> GLB parts
   (MIT/Apache upstream, attribution retained). Upstream
   scene: two_rooms.glb (web asset, not in the local refs)
   with two rooms (side 10, centres 11 apart along bevy
   -Z), each with a LightProbe (side 15, falloff 0.5,
   EnvironmentMapLight intensity 500, parallax correction
   half-extent 10/15*0.5+0.01) and gizmo cubes (tan =
   probe bounds, crimson = falloff bounds, cornflower
   blue = parallax bounds, depth_bias -1); a perfectly
   reflective sphere (Sphere::default r=0.5, metallic 1,
   reflectance 1, roughness 0) ping-pongs between the
   room centres; hidden reflective prism Cuboid half
   (2,1,10) at bevy (0,-4,-5.5) toggleable via UI.
   Humanoc form: procedural two-room stand-in (warm room
   1, cool room 2, partition with doorway) rebuilt from
   the constants above -- the asset's exact geometry /
   colours and the probe cubemaps are blocked, registered
   in light_probe_blending.humanoc; room colours here are
   a stand-in so the chrome sphere's live reflection
   shows the warm/cool blend the probes pre-bake.
   Frozen state: sphere at the blend midpoint between the
   rooms (animation blocked), gizmos on (default).
   Bevy y-up -> bob z-up (x,y,z)->(x,-z,y): room 1 centre
   (0,0,0), room 2 centre (0,11,0), sphere (0,5.5,0),
   interior 10-cubes x[-5,5], z[-5,5]. Gizmo frames:
   falloff cube side 15*(1-0.5)=7.5 and parallax cube
   side 15*2*(10/15*0.5+0.01)=10.3 as thin matte edge
   bars; the 15-side tan probe-bounds frame is also
   drawn as matte bars (mostly out of frame).
   Default part format is GLB, not OBJ (AGENTS.md), via
   hb_geometry (hb_cli geometry); run with cwd = this directory
   (tools/humanoc.ml does that on every build/render);
   generated .glb parts are gitignored. One connected
   piece per part (bob verify): frame bars are separate
   parts, walls are separate parts. *)
#use "../../tools/hb_geometry.ml";;

(* Walls/frame bars are hb_geometry cuboids, the probe
   sphere an hb_geometry UV sphere: one solid per part. *)
let wall name centre size =
  Hb_geometry.box_scene name centre size 0.

(* Wireframe cube frame: 12 edge bars, side [s], bar [t],
   each bar its own part [<prefix>_eNN.glb]. *)
let write_frame prefix (cx, cy, cz) s t =
  let h = s /. 2. in
  let bars =
    List.map
      (fun (dy, dz) -> ((cx, cy +. dy, cz +. dz), (s +. t, t, t)))
      [ (-.h, -.h); (h, -.h); (h, h); (-.h, h) ]
    @ List.map
        (fun (dx, dz) -> ((cx +. dx, cy, cz +. dz), (t, s +. t, t)))
        [ (-.h, -.h); (h, -.h); (h, h); (-.h, h) ]
    @ List.map
        (fun (dx, dy) -> ((cx +. dx, cy +. dy, cz), (t, t, s +. t)))
        [ (-.h, -.h); (h, -.h); (h, h); (-.h, h) ] in
  List.iteri
    (fun i (centre, size) ->
      Hb_geometry.box_scene
        (Printf.sprintf "%s_e%02d.glb" prefix i) centre size 0.)
    bars

let () =
  (* Room 1 (warm), centre y=0; room 2 (cool), centre y=11.
     Interior 10-cube, wall thickness 0.2. *)
  List.iter
    (fun (name, centre, size) -> wall name centre size)
    [ ("r1_floor.glb", (0., 0., -5.1), (10.4, 10.4, 0.2));
      ("r1_ceiling.glb", (0., 0., 5.1), (10.4, 10.4, 0.2));
      ("r1_wall_l.glb", (-5.1, 0., 0.), (0.2, 10.4, 10.4));
      ("r1_wall_r.glb", (5.1, 0., 0.), (0.2, 10.4, 10.4));
      ("r1_back.glb", (0., -5.1, 0.), (10.4, 0.2, 10.4));
      ("r2_floor.glb", (0., 11., -5.1), (10.4, 10.4, 0.2));
      ("r2_ceiling.glb", (0., 11., 5.1), (10.4, 10.4, 0.2));
      ("r2_wall_l.glb", (-5.1, 11., 0.), (0.2, 10.4, 10.4));
      ("r2_wall_r.glb", (5.1, 11., 0.), (0.2, 10.4, 10.4));
      ("r2_back.glb", (0., 16.1, 0.), (10.4, 0.2, 10.4));
      (* Partition y in [5,6] with doorway x[-1.5,1.5],
         z[-2,2] the sphere travels through. *)
      ("partition_l.glb", (-3.25, 5.5, 0.), (3.5, 1., 10.4));
      ("partition_r.glb", (3.25, 5.5, 0.), (3.5, 1., 10.4));
      ("partition_bottom.glb", (0., 5.5, -3.5), (3., 1., 3.4));
      ("partition_top.glb", (0., 5.5, 3.5), (3., 1., 3.4)) ];
  Hb_geometry.sphere_scene "probe_sphere.glb" (0., 5.5, 0.) 0.5 48 32;
  write_frame "gizmo_falloff_r1" (0., 0., 0.) 7.5 0.03;
  write_frame "gizmo_falloff_r2" (0., 11., 0.) 7.5 0.03;
  write_frame "gizmo_parallax_r1" (0., 0., 0.) 10.3 0.03;
  write_frame "gizmo_parallax_r2" (0., 11., 0.) 10.3 0.03;
  write_frame "gizmo_probe_r1" (0., 0., 0.) 15. 0.03;
  write_frame "gizmo_probe_r2" (0., 11., 0.) 15. 0.03;
  print_endline "light_probe_blending: 87 glb parts written"
