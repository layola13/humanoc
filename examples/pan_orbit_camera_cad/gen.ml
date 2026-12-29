(* Bevy examples/camera/pan_orbit_camera_cad.rs -> GLB parts
   (MIT/Apache upstream). Upstream loads a web glTF CAD model
   (PlaneEngine/scene.gltf, scale 2) with pisa environment
   maps; neither the remote asset nor ktx2 envmaps can be
   driven here, so the inspected model is a procedural
   stand-in engine assembly (crankcase, cylinder block, head,
   four cylinder caps, exhaust manifold, oil pan, flywheel),
   registered as such in pan_orbit_camera_cad.humanoc.
   Scene Z-up, model centred on the origin (the orbit focus),
   parts abut flush, never interpenetrate (bob verify
   fail-closes on overlap warnings). Default part format is
   GLB, not OBJ (AGENTS.md), via tools/glb.ml; run with cwd =
   this directory (tools/humanoc.ml does that on every
   build/render); generated .glb parts are gitignored and
   regenerated each run. *)
#use "../../tools/glb.ml";;

let pi = 4.0 *. atan 1.0

(* Vertical-axis disc (cylinder cap) radius [r], thickness
   [t], top at height [ztop], centred at (cx,cy). *)
let write_cap path cx cy ztop r t =
  let n = 32 in
  let pt i z =
    let a = 2. *. pi *. float i /. float n in
    (cx +. r *. cos a, cy +. r *. sin a, z)
  in
  let nrm i =
    let a = 2. *. pi *. float i /. float n in
    (cos a, sin a, 0.)
  in
  let verts = ref [ ((cx, cy, ztop), (0., 0., 1.));
                    ((cx, cy, ztop -. t), (0., 0., -1.)) ] in
  for i = 0 to n - 1 do
    verts := !verts @ [ (pt i ztop, (0., 0., 1.)) ]
  done;
  for i = 0 to n - 1 do
    verts := !verts @ [ (pt i (ztop -. t), (0., 0., -1.)) ]
  done;
  let side_base = 2 + 2 * n in
  for i = 0 to n - 1 do
    let j = (i + 1) mod n in
    verts := !verts @ [ (pt i ztop, nrm i); (pt j ztop, nrm j);
                        (pt j (ztop -. t), nrm j);
                        (pt i (ztop -. t), nrm i) ]
  done;
  let tris = ref [] in
  for i = 0 to n - 1 do
    let j = (i + 1) mod n in
    tris := (0, 2 + i, 2 + j) :: !tris;
    tris := (1, 2 + n + j, 2 + n + i) :: !tris;
    let b = side_base + 4 * i in
    tris := (b, b + 3, b + 2) :: (b, b + 2, b + 1) :: !tris
  done;
  Glb.write path !verts !tris

let () =
  Glb.write_box "crankcase.glb" (0., 0., -0.1) (1.6, 0.9, 0.7) 0.;
  Glb.write_box "cyl_block.glb" (0., 0., 0.45) (1.5, 0.8, 0.4) 0.;
  Glb.write_box "head.glb" (0., 0., 0.8) (1.55, 0.85, 0.3) 0.;
  Glb.write_box "oil_pan.glb" (0., 0., -0.55) (1.2, 0.7, 0.2) 0.;
  Glb.write_box "flywheel.glb" (0.9, 0., 0.) (0.2, 0.9, 0.9) 0.;
  Glb.write_box "manifold.glb" (0., 0.49, 0.55) (1.4, 0.18, 0.18) 0.;
  List.iteri
    (fun i cx ->
       write_cap (Printf.sprintf "cap_%d.glb" i) cx 0. 1.07 0.16 0.12)
    [ -0.55; -0.18; 0.18; 0.55 ];
  print_endline "pan_orbit_camera_cad: 10 glb parts written"
