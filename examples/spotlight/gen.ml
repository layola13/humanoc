(* Bevy examples/3d/spotlight.rs -> OBJ parts (MIT/Apache upstream).
   Semantics copied (see spotlight.humanoc for the 16 lights/camera
   and the blocked spot-cone/sway/ambient/emissive approximations):
   white 100x100 ground, 40 blue 0.5 cubes scattered over
   x[-5,5] height[0,3] z[-5,5], and a 4x4 grid of marker spheres
   (red r=0.05 over maroon r=0.1) at the SpotLight positions.
   Bevy Y-up is mapped to humanoc Z-up, (x,y,z) -> (x,-z,y); the
   coordinates below are the resulting humanoc (Z-up) centres,
   baked into the OBJ parts. The ground gets a small thickness so
   every part is a closed solid (verify: volume > 0).
   Cube scatter: upstream uses ChaCha8 seeded 19878367467713,
   which OCaml stdlib has not; a deterministic MMIX LCG with the
   same seed and the same ranges stands in (exact ChaCha8
   sequence not reproduced, as spotlight.humanoc records).
   Run: ocaml examples/spotlight/gen.ml  (writes OBJs beside
   itself; tools/humanoc.ml also runs it on every render) *)

let pi = acos (-1.)
let dir = Filename.dirname Sys.argv.(0)

let write_obj name verts faces =
  let oc = open_out (Filename.concat dir name) in
  List.iter
    (fun (x, y, z) -> Printf.fprintf oc "v %.6f %.6f %.6f\n" x y z)
    verts;
  List.iter
    (fun f ->
      output_string oc "f";
      List.iter (Printf.fprintf oc " %d") f;
      output_char oc '\n')
    faces;
  close_out oc

(* axis-aligned box, centre + full size, humanoc Z-up coords;
   corners (-,-,-) (+,-,-) (+,+,-) (-,+,-) (-,-,+) (+,-,+)
   (+,+,+) (-,+,+), faces wound outward (positive volume) *)
let box name cx cy cz sx sy sz =
  let x0 = cx -. sx /. 2. and x1 = cx +. sx /. 2. in
  let y0 = cy -. sy /. 2. and y1 = cy +. sy /. 2. in
  let z0 = cz -. sz /. 2. and z1 = cz +. sz /. 2. in
  write_obj name
    [ (x0, y0, z0); (x1, y0, z0); (x1, y1, z0); (x0, y1, z0);
      (x0, y0, z1); (x1, y0, z1); (x1, y1, z1); (x0, y1, z1) ]
    [ [ 1; 4; 3; 2 ]; [ 5; 6; 7; 8 ]; [ 1; 2; 6; 5 ];
      [ 2; 3; 7; 6 ]; [ 3; 4; 8; 7 ]; [ 4; 1; 5; 8 ] ]

(* UV sphere: [segs] around Z, [rings] pole to pole, pole vertex
   duplicated per segment, seam wrapped in the faces *)
let sphere name cx cy cz r segs rings =
  let verts = ref [] in
  for j = 0 to rings do
    let phi = pi *. float_of_int j /. float_of_int rings in
    for i = 0 to segs - 1 do
      let th = 2. *. pi *. float_of_int i /. float_of_int segs in
      verts :=
        ( cx +. r *. sin phi *. cos th,
          cy +. r *. sin phi *. sin th,
          cz +. r *. cos phi )
        :: !verts
    done
  done;
  let faces = ref [] in
  for j = 0 to rings - 1 do
    for i = 0 to segs - 1 do
      let a = j * segs + i + 1 in
      let a' = j * segs + ((i + 1) mod segs) + 1 in
      faces := [ a; a + segs; a' + segs; a' ] :: !faces
    done
  done;
  write_obj name (List.rev !verts) (List.rev !faces)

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
  box "ground.obj" 0. 0. (-0.025) 100. 100. 0.05;
  (* 40 scattered 0.5 cubes; draws in bevy order x, height, z,
     mapped to humanoc (x, -z, height) *)
  for _ = 1 to 40 do
    let x = -5. +. 10. *. rand () in
    let height = 3. *. rand () in
    let z = -5. +. 10. *. rand () in
    let name =
      Printf.sprintf "cube_x%s_y%s_z%s.obj" (tag x) (tag (-.z))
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
        (Printf.sprintf "marker_red_x%s_y%s.obj" (tag x) (tag y))
        x y 2. 0.05 12 8;
      sphere
        (Printf.sprintf "marker_maroon_x%s_y%s.obj" (tag x) (tag y))
        x y 1.9 0.1 12 8
    done
  done;
  print_endline "spotlight: 73 obj parts written"
