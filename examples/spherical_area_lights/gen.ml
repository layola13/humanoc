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
   (AGENTS.md), via tools/glb.ml; run with cwd = this
   directory (tools/humanoc.ml does that on every
   build/render); generated .glb parts are gitignored. *)
#use "../../tools/glb.ml";;

let pi = acos (-1.)

let write_sphere path (cx, cy, cz) r segs rings =
  let verts = ref [] in
  for j = 0 to rings do
    let phi = pi *. float_of_int j /. float_of_int rings in
    for i = 0 to segs - 1 do
      let th = 2. *. pi *. float_of_int i /. float_of_int segs in
      let nx = sin phi *. cos th and ny = sin phi *. sin th
      and nz = cos phi in
      verts :=
        ((cx +. r *. nx, cy +. r *. ny, cz +. r *. nz), (nx, ny, nz))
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

let () =
  Glb.write_box "floor.glb" (0., 0., -0.05) (30., 30., 0.1) 0.;
  for i = 1 to 5 do
    let percent = float_of_int i /. 6. in
    let x = -2. +. percent *. 4. in
    let radius = percent *. 0.4 in
    write_sphere
      (Printf.sprintf "sphere%d.glb" i)
      (x, 0., 0.3) radius 48 32
  done;
  print_endline "spherical_area_lights: 6 glb parts written"
