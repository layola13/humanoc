(* Bevy examples/3d/spotlight.rs -> GLB parts (MIT/Apache upstream).
   Semantics copied (see spotlight.humanoc for the 16 lights/camera
   and the blocked spot-cone/sway/ambient/emissive approximations):
   white 100x100 ground, 40 blue 0.5 cubes scattered over
   x[-5,5] height[0,3] z[-5,5], and a 4x4 grid of marker spheres
   (red r=0.05 over maroon r=0.1) at the SpotLight positions.
   Bevy Y-up is mapped to humanoc Z-up, (x,y,z) -> (x,-z,y); the
   coordinates below are the resulting humanoc (Z-up) centres,
   baked into the GLB parts. The ground gets a small thickness so
   every part is a closed solid (verify: volume > 0).
   Cube scatter: upstream uses ChaCha8 seeded 19878367467713,
   which OCaml stdlib has not; a deterministic MMIX LCG with the
   same seed and the same ranges stands in (exact ChaCha8
   sequence not reproduced, as spotlight.humanoc records).
   Parts are GLB (AGENTS.md default), written via tools/glb.ml;
   run with cwd = this directory:
   (cd examples/spotlight && ocaml gen.ml)
   (tools/humanoc.ml also runs it on every render) *)
#use "../../tools/glb.ml";;

let pi = acos (-1.)
let dir = Filename.dirname Sys.argv.(0)

(* Flat-shaded GLB from 1-based polygon faces: fan-triangulated
   with duplicated vertices carrying the face normal, same
   verts/winding as the old OBJ parts. Scene Z-up coordinates
   (glb.ml converts to glTF Y-up). *)
type vec = float * float * float

let sub (a, b, c) (d, e, f) : vec = (a -. d, b -. e, c -. f)

let cross (a, b, c) (d, e, f) : vec =
  ((b *. f) -. (c *. e), (c *. d) -. (a *. f), (a *. e) -. (b *. d))

let write_mesh name verts faces =
  let va = Array.of_list verts in
  let out = ref [] and tris = ref [] and next = ref 0 in
  List.iter
    (fun face ->
      match face with
      | a :: rest ->
          let rec fan = function
            | b :: c :: tl ->
                let pa = va.(a - 1) and pb = va.(b - 1) in
                let pc = va.(c - 1) in
                let nx, ny, nz = cross (sub pb pa) (sub pc pa) in
                let l = sqrt ((nx *. nx) +. (ny *. ny) +. (nz *. nz)) in
                let l = if l < 1e-12 then 1. else l in
                let n = (nx /. l, ny /. l, nz /. l) in
                List.iter (fun p -> out := (p, n) :: !out) [ pa; pb; pc ];
                tris := (!next, !next + 1, !next + 2) :: !tris;
                next := !next + 3;
                fan (c :: tl)
            | _ -> ()
          in
          fan rest
      | [] -> failwith ("spotlight gen: empty face in " ^ name))
    faces;
  Glb.write (Filename.concat dir name) (List.rev !out)
    (List.rev !tris)

(* axis-aligned box, centre + full size, humanoc Z-up coords;
   corners (-,-,-) (+,-,-) (+,+,-) (-,+,-) (-,-,+) (+,-,+)
   (+,+,+) (-,+,+), faces wound outward (positive volume) *)
let box name cx cy cz sx sy sz =
  let x0 = cx -. sx /. 2. and x1 = cx +. sx /. 2. in
  let y0 = cy -. sy /. 2. and y1 = cy +. sy /. 2. in
  let z0 = cz -. sz /. 2. and z1 = cz +. sz /. 2. in
  write_mesh name
    [ (x0, y0, z0); (x1, y0, z0); (x1, y1, z0); (x0, y1, z0);
      (x0, y0, z1); (x1, y0, z1); (x1, y1, z1); (x0, y1, z1) ]
    [ [ 1; 4; 3; 2 ]; [ 5; 6; 7; 8 ]; [ 1; 2; 6; 5 ];
      [ 2; 3; 7; 6 ]; [ 3; 4; 8; 7 ]; [ 4; 1; 5; 8 ] ]

(* UV sphere: [segs] around Z, [rings] pole to pole, pole vertex
   duplicated per segment, seam wrapped in the faces; smooth
   analytic normals *)
let sphere name cx cy cz r segs rings =
  let verts = ref [] in
  for j = 0 to rings do
    let phi = pi *. float_of_int j /. float_of_int rings in
    for i = 0 to segs - 1 do
      let th = 2. *. pi *. float_of_int i /. float_of_int segs in
      let nx = sin phi *. cos th and ny = sin phi *. sin th in
      let nz = cos phi in
      verts :=
        ((cx +. r *. nx, cy +. r *. ny, cz +. r *. nz), (nx, ny, nz))
        :: !verts
    done
  done;
  let tris = ref [] in
  for j = 0 to rings - 1 do
    for i = 0 to segs - 1 do
      let a = j * segs + i in
      let a' = j * segs + ((i + 1) mod segs) in
      tris :=
        (a, a' + segs, a') :: (a, a + segs, a' + segs) :: !tris
    done
  done;
  Glb.write (Filename.concat dir name) (List.rev !verts)
    (List.rev !tris)

(* MMIX LCG, seeded with upstream's ChaCha8 seed; each draw takes
   the top 24 bits of the 64-bit state as a float in [0,1) *)
let lcg_state = ref 19878367467713L

let rand () =
  let open Int64 in
  lcg_state :=
    add (mul !lcg_state 6364136223846793005L) 1442695040888963407L;
  float_of_int (to_int (shift_right_logical !lcg_state 40))
  /. 16777216.

(* part-name coordinate tag: sign + round(|v| * 10), with the sign
   taken from the rounded value (so -0.002 tags as p0, not m0);
   this is the naming spotlight.humanoc's part list uses *)
let tag v =
  let n = int_of_float (Float.round (v *. 10.)) in
  Printf.sprintf "%c%d" (if n < 0 then 'm' else 'p') (abs n)

let () =
  (* ground slab: top face at z=0, 0.05 thick below it *)
  box "ground.glb" 0. 0. (-0.025) 100. 100. 0.05;
  (* 40 scattered 0.5 cubes; draws in bevy order x, height, z,
     mapped to humanoc (x, -z, height) *)
  for _ = 1 to 40 do
    let x = -5. +. 10. *. rand () in
    let height = 3. *. rand () in
    let z = -5. +. 10. *. rand () in
    let name =
      Printf.sprintf "cube_x%s_y%s_z%s.glb" (tag x) (tag (-.z))
        (tag height)
    in
    box name x (-.z) height 0.5 0.5 0.5
  done;
  (* 4x4 SpotLight marker grid: bevy (1+x, 2, z) for x,z in
     -2..1 maps to humanoc (1+x, -z, 2), so x in -1..2 and
     y in -1..2; red r=0.05 sphere at the light, maroon r=0.1
     just below *)
  for gx = -2 to 1 do
    for gz = -2 to 1 do
      let x = 1. +. float_of_int gx and y = -.float_of_int gz in
      sphere
        (Printf.sprintf "marker_red_x%s_y%s.glb" (tag x) (tag y))
        x y 2. 0.05 12 8;
      sphere
        (Printf.sprintf "marker_maroon_x%s_y%s.glb" (tag x) (tag y))
        x y 1.9 0.1 12 8
    done
  done;
  print_endline "spotlight: 73 glb parts written"
