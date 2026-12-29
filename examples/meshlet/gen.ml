(* Bevy examples/3d/meshlet.rs -> GLB parts (MIT/Apache-2.0
   upstream bevy; attribution retained).
   Semantics copied: two rows of 5 bunnies, x=-1,-0.5,0,0.5,1
   (bevy x/2 for x=-2..2), front row bevy z=-0.3 with
   StandardMaterial colours #dc2626 #ea580c #facc15 #16a34a
   #0284c7 and perceptual_roughness 0,0.25,0.5,0.75,1 (in
   meshlet.humanoc), back row bevy z=0.3 rotated PI about Y
   with the custom MeshletDebugMaterial; white roughness-1
   plane 5x5. The bunny.meshlet_mesh asset (remote, dense
   meshlet-cluster format) is NOT copied: each bunny is
   rebuilt procedurally from ellipsoids (body/head/ears/
   tail, ~0.55 tall at the upstream 0.2 scale's visual
   size), one GLB part per piece (bob verify requires one
   piece per part). Back-row pieces get patchwork colours
   in the .humanoc as a labelled stand-in for cluster
   debug colouring -- NOT real meshlet clusters.
   Bevy y-up -> bob z-up: (x,y,z)->(x,-z,y): front row
   scene y=0.3 facing -y, back row scene y=-0.3 facing +y
   (the PI rotation). Default part format is GLB, not OBJ
   (AGENTS.md), via tools/glb.ml; run with cwd = this
   directory; generated .glb parts are gitignored. *)
#use "../../tools/glb.ml";;

let pi = acos (-1.)

(* Ellipsoid, scene Z-up centre + radii, smooth normals. *)
let write_ellipsoid path (cx, cy, cz) (rx, ry, rz) segs rings =
  let verts = ref [] in
  for j = 0 to rings do
    let phi = pi *. float_of_int j /. float_of_int rings in
    for i = 0 to segs - 1 do
      let th = 2. *. pi *. float_of_int i /. float_of_int segs in
      let nx = sin phi *. cos th and ny = sin phi *. sin th
      and nz = cos phi in
      let gx = nx /. rx and gy = ny /. ry and gz = nz /. rz in
      let gl = sqrt (gx *. gx +. gy *. gy +. gz *. gz) in
      verts :=
        ( (cx +. rx *. nx, cy +. ry *. ny, cz +. rz *. nz),
          (gx /. gl, gy /. gl, gz /. gl) )
        :: !verts
    done
  done;
  let idx i j = (j * segs) + (i mod segs) in
  let faces = ref [] in
  for j = 0 to rings - 1 do
    for i = 0 to segs - 1 do
      let a = idx i j and b = idx i (j + 1) in
      let c = idx (i + 1) (j + 1) and d = idx (i + 1) j in
      faces := (a, b, c) :: (a, c, d) :: !faces
    done
  done;
  Glb.write path (List.rev !verts) !faces

(* One bunny at scene (x,y), facing [dir] along y (-1 front
   row, +1 back row). Part names <prefix>_<piece>.glb. *)
let bunny prefix x y dir =
  let p name = prefix ^ "_" ^ name ^ ".glb" in
  write_ellipsoid (p "body") (x, y, 0.17) (0.115, 0.15, 0.17) 36 24;
  write_ellipsoid (p "head")
    (x, y +. dir *. 0.13, 0.36) (0.095, 0.095, 0.10) 36 24;
  write_ellipsoid (p "ear_l")
    (x -. 0.045, y +. dir *. 0.09, 0.53) (0.032, 0.038, 0.12) 24 18;
  write_ellipsoid (p "ear_r")
    (x +. 0.045, y +. dir *. 0.09, 0.53) (0.032, 0.038, 0.12) 24 18;
  write_ellipsoid (p "tail")
    (x, y -. dir *. 0.16, 0.20) (0.055, 0.055, 0.055) 24 18

let () =
  Glb.write_box "floor.glb" (0., 0., -0.01) (5., 5., 0.02) 0.;
  for i = 0 to 4 do
    let x = float_of_int (i - 2) /. 2. in
    bunny (Printf.sprintf "front%d" i) x 0.3 (-1.);
    bunny (Printf.sprintf "back%d" i) x (-0.3) 1.
  done;
  print_endline "meshlet: 51 glb parts written"
