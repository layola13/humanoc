(* Generator for examples/billboard: Bevy examples/3d/
   billboard.rs semantic copy (MIT/Apache-2.0 bevy). Upstream:
   18 BillboardMaterial 1x1 quads (9 per row, spacing 1.5,
   rows z=-2/+2, y=1) cycling 3 alpha-masked textures
   (branding/icon.png, branding/bevy_bird_dark.png,
   textures/rpg/chars/hat-guy/hat-guy.png nearest), always
   facing the auto-orbiting camera (0,5,12)->(0,1,0); 20x20
   green ground, 12x3x0.2 red-brown wall at y=1.5 splitting
   the rows, floating 3x0.2x2 blue slab at (1.5,4,5) casting
   the warm SpotLight (0,7,8)->(0,0,2), inner 0.4/outer 0.5,
   intensity 3e6, srgb(1,0.7,0.4) shadow across the middle
   billboards; DirectionalLight illuminance 1000 from
   (4,8,2). Bevy Y-up (x,y,z) -> humanoc Z-up (x,-z,y).
   Blocked / approximated (static rig=none project, preset+
   colour only, no textures / custom material / UI):
   - BillboardMaterial camera-facing + lock_y / alpha-mask /
     blend / unlit / receive-shadows toggles: no project form;
     quads are fixed facing the fixed camera (the t=0 frame),
     auto-orbit and radio UI excluded.
   - The 3 PNG textures: texture blocked; each quad is a pale
     card with a raised emblem cycling disc (icon) / diamond
     (bird) / hat+head (hat-guy) in the same x%3 order.
   - SpotLight cone: no spot form; warm point light at the
     spot position, slab shadow falls from it; cone angles
     blocked. Directional 1000 -> calibrated bob sun.
   Run: (cd examples/billboard && ocaml gen.ml)
   Geometry via hb_geometry (tools/hb_geometry.ml glue). *)
#use "../../tools/hb_geometry.ml";;

let dir = Filename.dirname Sys.argv.(0)
let path name = Filename.concat dir name

(* Flat disc facing scene -Y (toward camera), thickness t:
   bevy cylinder axis +Y rotated about X by 90 deg lands on
   bevy Z = scene -Y. *)
let disc_y name (cx, cy, cz) r t segs =
  Hb_geometry.geometry "cylinder" (path name)
    (Some (Printf.sprintf "radius=%s,half_height=%s,resolution=%d"
             (Hb_geometry.num r) (Hb_geometry.num (t /. 2.)) segs))
    (Hb_geometry.to_bevy (cx, cy, cz))
    (Hb_geometry.euler_arg (90., 0., 0.))

let () =
  Hb_geometry.box_scene (path "ground.glb") (0., 0., -0.05)
    (20., 20., 0.1) 0.;
  Hb_geometry.box_scene (path "wall.glb") (0., 0., 1.5)
    (12., 0.2, 3.) 0.;
  (* bevy slab (1.5,4,5) size 3x0.2x2 -> humanoc (1.5,-5,4) 3x2x0.2 *)
  Hb_geometry.box_scene (path "slab.glb") (1.5, -5., 4.)
    (3., 2., 0.2) 0.;
  (* rows bevy z=-2/+2 -> humanoc y=+2 (behind wall) / y=-2 (front) *)
  List.iter
    (fun (row, y) ->
      for x = 0 to 8 do
        let cx = (float_of_int x *. 1.5) -. 6. in
        let kind = x mod 3 in
        let card = Printf.sprintf "card_r%d_%d" row x in
        let emblem = Printf.sprintf "emblem_r%d_%d" row x in
        Hb_geometry.box_scene (path (card ^ ".glb")) (cx, y, 1.)
          (1., 0.04, 1.) 0.;
        (* one solid per part: verify requires single-piece parts,
           so the hat emblem is head / brim / crown parts *)
        (match kind with
         | 0 -> disc_y (emblem ^ ".glb") (cx, y -. 0.05, 1.) 0.32 0.05 40
         | 1 ->
             Hb_geometry.prism_scene (path (emblem ^ ".glb"))
               [ (cx, 1.40); (cx +. 0.34, 1.); (cx, 0.60);
                 (cx -. 0.34, 1.) ]
               (y -. 0.075) (y -. 0.025)
         | _ ->
             disc_y (emblem ^ "_head.glb") (cx, y -. 0.05, 0.88)
               0.24 0.05 32;
             Hb_geometry.box_scene (path (emblem ^ "_brim.glb"))
               (cx, y -. 0.05, 1.16) (0.72, 0.05, 0.10) 0.;
             Hb_geometry.box_scene (path (emblem ^ "_crown.glb"))
               (cx, y -. 0.05, 1.30) (0.40, 0.05, 0.20) 0.)
      done)
    [ (0, -2.); (1, 2.) ];
  Printf.printf "billboard: 18 cards + wall/slab/ground written\n"
