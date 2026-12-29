(* Bevy examples/camera/custom_projection.rs -> GLB parts
   (MIT/Apache upstream). Semantics copied: Circle::new(4.0)
   white rotated -PI/2 about X (flat on ground), Cuboid 1x1x1
   srgb_u8(124,144,255) at Bevy (0,0.5,0); PointLight Bevy
   (4,8,4) shadows on and the oblique-projection camera live in
   custom_projection.humanoc. Bevy y-up -> bob z-up:
   (x,y,z)->(x,-z,y); geometry below is scene Z-up directly.
   The flat circle gets 0.02 thickness so bob sees a closed
   solid. Default part format is GLB, not OBJ (AGENTS.md), via
   tools/glb.ml; run with cwd = this directory
   (tools/humanoc.ml does that on every build/render);
   generated .glb parts are gitignored and regenerated each run. *)
#use "../../tools/glb.ml";;

let pi = 4.0 *. atan 1.0

(* Flat disc radius [r], thickness 0.02, top at z=0, scene frame.
   64 segments, flat top/bottom normals, radial side normals. *)
let write_disc path r =
  let n = 64 and t = 0.02 in
  let pt i z =
    let a = 2. *. pi *. float i /. float n in
    (r *. cos a, r *. sin a, z)
  in
  let nrm i =
    let a = 2. *. pi *. float i /. float n in
    (cos a, sin a, 0.)
  in
  (* vertex layout: 0 top centre, 1 bottom centre,
     2..2+n-1 top ring, 2+n..2+2n-1 bottom ring,
     then per-segment side quads with radial normals *)
  let verts = ref [ ((0., 0., 0.), (0., 0., 1.));
                    ((0., 0., -.t), (0., 0., -1.)) ] in
  for i = 0 to n - 1 do verts := !verts @ [ (pt i 0., (0., 0., 1.)) ] done;
  for i = 0 to n - 1 do
    verts := !verts @ [ (pt i (-.t), (0., 0., -1.)) ]
  done;
  let side_base = 2 + 2 * n in
  for i = 0 to n - 1 do
    let j = (i + 1) mod n in
    verts := !verts @ [ (pt i 0., nrm i); (pt j 0., nrm j);
                        (pt j (-.t), nrm j); (pt i (-.t), nrm i) ]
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
  write_disc "circle.glb" 4.;
  Glb.write_box "cube.glb" (0., 0., 0.5) (1., 1., 1.) 0.;
  print_endline "custom_projection: 2 glb parts written"
