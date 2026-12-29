(* Bevy examples/camera/projection_zoom.rs -> GLB parts
   (MIT/Apache upstream, attribution retained). Semantics
   copied: Plane3d 5x5 srgb(0.3,0.5,0.3) cull_mode None, the
   animated Fox.glb at the origin scaled 0.025, PointLight at
   Bevy (3,8,5), orthographic camera at Bevy (5,5,5) looking
   at origin (projection/zoom semantics in the .humanoc).
   Fox.glb is an external animated asset not in this repo
   (blocked), so the fox is a low-poly box stand-in (mirror
   example precedent), head toward +X, ~1.9 long / 1.35 tall
   on the plane, static. Bevy y-up -> bob z-up
   (x,y,z)->(x,-z,y): plane is a thin box centred
   (0,0,-0.01) size (5,5,0.02), fox parts below are already
   in scene Z-up coordinates (z = height). Each fox piece is
   its own part (verify rejects multi-piece parts). Default
   part format is GLB, not OBJ (AGENTS.md), via tools/glb.ml;
   run with cwd = this directory (tools/humanoc.ml does that
   on every build/render); generated .glb parts are
   gitignored. *)
#use "../../tools/glb.ml";;

let pi = 4.0 *. atan 1.0

(* box pitched about scene Y by [deg] (fox head/snout/ears/
   tail), centre + full size, scene Z-up *)
let pitched_box name (cx, cy, cz) (sx, sy, sz) deg =
  let th = deg *. pi /. 180. in
  let c = cos th and s = sin th in
  let axes = ((c, 0., -.s), (0., 1., 0.), (s, 0., c)) in
  let (a1, a2, a3) = axes in
  let corner s1 s2 s3 =
    let (x1, y1, z1) = a1 and (x2, y2, z2) = a2
    and (x3, y3, z3) = a3 in
    (cx +. s1 *. sx /. 2. *. x1 +. s2 *. sy /. 2. *. x2
     +. s3 *. sz /. 2. *. x3,
     cy +. s1 *. sx /. 2. *. y1 +. s2 *. sy /. 2. *. y2
     +. s3 *. sz /. 2. *. y3,
     cz +. s1 *. sx /. 2. *. z1 +. s2 *. sy /. 2. *. z2
     +. s3 *. sz /. 2. *. z3) in
  let verts = ref [] and tris = ref [] in
  let vert p n =
    verts := (p, n) :: !verts; List.length !verts - 1 in
  let face n p1 p2 p3 p4 =
    let a = vert p1 n and b = vert p2 n in
    let cc = vert p3 n and d = vert p4 n in
    tris := (a, b, cc) :: (a, cc, d) :: !tris in
  let neg (x, y, z) = (-.x, -.y, -.z) in
  face a1 (corner 1. (-1.) (-1.)) (corner 1. 1. (-1.))
    (corner 1. 1. 1.) (corner 1. (-1.) 1.);
  face (neg a1) (corner (-1.) (-1.) 1.) (corner (-1.) 1. 1.)
    (corner (-1.) 1. (-1.)) (corner (-1.) (-1.) (-1.));
  face a2 (corner (-1.) 1. (-1.)) (corner (-1.) 1. 1.)
    (corner 1. 1. 1.) (corner 1. 1. (-1.));
  face (neg a2) (corner (-1.) (-1.) (-1.))
    (corner 1. (-1.) (-1.)) (corner 1. (-1.) 1.)
    (corner (-1.) (-1.) 1.);
  face a3 (corner (-1.) (-1.) 1.) (corner 1. (-1.) 1.)
    (corner 1. 1. 1.) (corner (-1.) 1. 1.);
  face (neg a3) (corner (-1.) 1. (-1.)) (corner 1. 1. (-1.))
    (corner 1. (-1.) (-1.)) (corner (-1.) (-1.) (-1.));
  Glb.write name (List.rev !verts) (List.rev !tris)

let () =
  Glb.write_box "plane.glb" (0., 0., -0.01) (5., 5., 0.02) 0.;
  (* name, centre, size, pitch deg; head toward +X *)
  List.iter
    (fun (name, c, s, deg) -> pitched_box name c s deg)
    [ ("fox_body.glb", (-0.1, 0., 0.66), (1.15, 0.44, 0.52), 0.);
      ("fox_chest.glb", (0.42, 0., 0.6), (0.28, 0.4, 0.55), 0.);
      ("fox_head.glb", (0.72, 0., 0.92), (0.42, 0.36, 0.38), -12.);
      ("fox_snout.glb", (1.02, 0., 0.82), (0.3, 0.2, 0.2), -12.);
      ("fox_nose.glb", (1.18, 0., 0.86), (0.07, 0.1, 0.09), -12.);
      ("fox_ear_l.glb", (0.62, -0.12, 1.24), (0.1, 0.07, 0.3), 14.);
      ("fox_ear_r.glb", (0.62, 0.12, 1.24), (0.1, 0.07, 0.3), 14.);
      ("fox_leg_fl.glb", (0.38, -0.14, 0.22), (0.13, 0.13, 0.44), 0.);
      ("fox_leg_fr.glb", (0.38, 0.14, 0.22), (0.13, 0.13, 0.44), 0.);
      ("fox_leg_bl.glb", (-0.5, -0.14, 0.22), (0.15, 0.14, 0.44), 0.);
      ("fox_leg_br.glb", (-0.5, 0.14, 0.22), (0.15, 0.14, 0.44), 0.);
      ("fox_tail.glb", (-0.88, 0., 0.78), (0.62, 0.26, 0.3), 32.);
      ("fox_tail_tip.glb", (-1.18, 0., 0.98), (0.26, 0.22, 0.24), 32.) ];
  print_endline "projection_zoom: 14 glb parts written"
