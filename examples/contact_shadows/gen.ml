(* Generator for examples/contact_shadows: Bevy examples/3d/
   contact_shadows.rs semantic copy (MIT/Apache-2.0 bevy).
   Upstream: FlightHelmet glTF on a dark ground circle
   (srgb 0.06), camera (-0.8,0.6,-0.8) -> (0,0.35,0) with
   ContactShadows + TAA + SSAO + Bloom + Hdr + pisa skybox/env
   map + AcesFitted + MotionBlur; three lights (directional /
   point / spot, all shadow_maps + contact_shadows enabled) in a
   container at (-0.8,1.5,1.2) rotating around origin, point
   visible by default (VERY_LARGE_CINEMA_LIGHT * 0.4); feathers
   radio UI toggles contact shadows / shadow maps / rotation /
   light type / ground NotShadowReceiver; drag spins the model.
   Bevy Y-up (x,y,z) -> humanoc Z-up (x,-z,y). The helmet is
   rebuilt procedurally (shell, gold visor, ear cups, oxygen
   mask + hose, neck ring) facing the camera (+y), point-light
   default state frozen at t=0. bob path tracing casts real
   contact shadows of its own; the screen-space pass itself is
   blocked, registered in contact_shadows.humanoc.
   Run: (cd examples/contact_shadows && ocaml gen.ml)
   Parts are GLB (AGENTS.md default) via tools/glb.ml; each part
   is a single connected component (verify rejects multi). *)
#use "../../tools/hb_geometry.ml";;

let dir = Filename.dirname Sys.argv.(0)
let path name = Filename.concat dir name

(* Capped cylinder, axis scene X (ear cups). *)
let cylinder_x name cx cy cz r height resolution =
  Hb_geometry.geometry "cylinder" (path name)
    (Some (Printf.sprintf "radius=%s,half_height=%s,resolution=%d"
             (Hb_geometry.num r) (Hb_geometry.num (height /. 2.))
             resolution))
    (Hb_geometry.to_bevy (cx, cy, cz))
    (Hb_geometry.euler_arg (0., 0., -90.))

let () =
  (* dark ground circle (upstream Circle, srgb 0.06) *)
  Hb_geometry.lathe_scene (path "ground.glb") (0., 0.)
    [ (0.0, -0.012); (0.62, -0.012); (0.62, 0.0); (0.0, 0.0) ] 72;
  (* helmet shell: lathe dome with a flared neck skirt *)
  Hb_geometry.lathe_scene (path "shell.glb") (0., 0.)
    [ (0.0, 0.02); (0.20, 0.02); (0.235, 0.06); (0.24, 0.14);
      (0.235, 0.24); (0.225, 0.34); (0.20, 0.44); (0.155, 0.52);
      (0.09, 0.575); (0.0, 0.60) ]
    72;
  (* gold visor patch on the camera side (+y), slightly proud
     of the shell ellipsoid it approximates *)
  Hb_geometry.ellipsoid_scene (path "visor.glb") (0., 0.10, 0.30)
    (0.19, 0.145, 0.135) 56 36;
  (* ear cups / comms housings *)
  cylinder_x "cup_l.glb" (-0.245) 0. 0.30 0.085 0.08 40;
  cylinder_x "cup_r.glb" 0.245 0. 0.30 0.085 0.08 40;
  (* oxygen mask below the visor + regulator block *)
  Hb_geometry.ellipsoid_scene (path "mask.glb") (0., 0.155, 0.155)
    (0.105, 0.085, 0.095) 40 28;
  Hb_geometry.box_scene (path "regulator.glb") (0., 0.225, 0.13)
    (0.09, 0.05, 0.09) 0.;
  (* corrugated hose arcing down from the mask to the ground:
     tapered partial torus, ring in scene YZ plane
     (a = -1.15..0.55 rad), hb_geometry arc-tube *)
  Hb_geometry.geometry "arc-tube" (path "hose.glb")
    (Some "centre=0.1:0.3:-0.02,u=0:0:-1,v=0:1:0,major_radius=0.24,minor_radius=0.028,start_deg=-65.897,end_deg=31.512,major_resolution=40,minor_resolution=20,taper=6")
    (0., 0., 0.) [];
  (* neck ring the shell sits in *)
  Hb_geometry.lathe_scene (path "neck_ring.glb") (0., 0.)
    [ (0.16, 0.0); (0.25, 0.0); (0.255, 0.045); (0.22, 0.075);
      (0.17, 0.06); (0.16, 0.02); (0.16, 0.0) ]
    64;
  (* top lamp / camera block + side knobs for contact detail *)
  Hb_geometry.box_scene (path "top_block.glb") (0., 0.02, 0.605)
    (0.11, 0.09, 0.045) 0.;
  Hb_geometry.sphere_scene (path "knob_l.glb") (-0.29, 0., 0.30)
    0.032 24 16;
  Hb_geometry.sphere_scene (path "knob_r.glb") (0.29, 0., 0.30)
    0.032 24 16;
  (* dark backdrop sphere (pisa skybox approximation):
     encloses the scene so bob's light world does not wash
     out the contact shadows *)
  Hb_geometry.sphere_scene (path "backdrop.glb") (0., 0., 0.3)
    14. 48 32;
  Printf.printf "contact_shadows: helmet + ground + backdrop written\n"
