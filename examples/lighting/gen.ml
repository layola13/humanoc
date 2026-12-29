(* Bevy examples/3d/lighting.rs -> OBJ parts (MIT/Apache upstream).
   Semantics copied (see lighting.humanoc for lights/camera and the
   blocked spot/ambient/emissive/texture approximations): white
   10x10 ground, two indigo 5x5 walls 0.15 thick, deep-pink unit
   cube, limegreen sphere r=0.5, bevy-logo plate, and r=0.1 marker
   spheres at the red/green/blue light positions. Bevy Y-up is
   mapped to humanoc Z-up, (x,y,z) -> (x,-z,y); the coordinates
   below are the resulting humanoc (Z-up) centres/sizes, baked
   into the OBJ parts. Flat ground/walls/plate get a small
   thickness so every part is a closed solid (verify: volume > 0).
   Run: ocaml examples/lighting/gen.ml  (writes OBJs beside itself;
   tools/humanoc.ml also runs it automatically on every render) *)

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

(* quad faces of an 8-corner box, corners ordered
   (-,-,-) (+,-,-) (+,+,-) (-,+,-) (-,-,+) (+,-,+) (+,+,+) (-,+,+)
   in the box's own axes; wound outward (positive signed volume) *)
let box_faces =
  [ [ 1; 4; 3; 2 ]; [ 5; 6; 7; 8 ]; [ 1; 2; 6; 5 ];
    [ 2; 3; 7; 6 ]; [ 3; 4; 8; 7 ]; [ 4; 1; 5; 8 ] ]

(* axis-aligned box, centre + full size, humanoc Z-up coords *)
let box name cx cy cz sx sy sz =
  let x0 = cx -. sx /. 2. and x1 = cx +. sx /. 2. in
  let y0 = cy -. sy /. 2. and y1 = cy +. sy /. 2. in
  let z0 = cz -. sz /. 2. and z1 = cz +. sz /. 2. in
  write_obj name
    [ (x0, y0, z0); (x1, y0, z0); (x1, y1, z0); (x0, y1, z0);
      (x0, y0, z1); (x1, y0, z1); (x1, y1, z1); (x0, y1, z1) ]
    box_faces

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

(* bevy-logo plate: 2.0 long x 0.5 high x 0.02 thick, centre
   (-2.2,-1,0.5), yawed pi/8 about Z (long axis
   (cos pi/8, sin pi/8, 0)); the alpha-mask logo texture itself
   is blocked, this is the plain plate (see lighting.humanoc).
   Corners are grouped by thickness side, hence its own order. *)
let logo_plate () =
  let cx = -2.2 and cy = -1. and cz = 0.5 in
  let ux = cos (pi /. 8.) and uy = sin (pi /. 8.) in
  (* thickness axis, perpendicular to the long axis *)
  let tx = uy and ty = -.ux in
  let corner su st sz =
    ( cx +. su *. ux +. st *. 0.01 *. tx,
      cy +. su *. uy +. st *. 0.01 *. ty,
      cz +. sz *. 0.25 )
  in
  write_obj "logo_plate.obj"
    [ corner (-1.) (-1.) (-1.); corner 1. (-1.) (-1.);
      corner 1. (-1.) 1.; corner (-1.) (-1.) 1.;
      corner (-1.) 1. (-1.); corner 1. 1. (-1.);
      corner 1. 1. 1.; corner (-1.) 1. 1. ]
    box_faces

let () =
  (* ground slab: top face at z=0, 0.05 thick below it *)
  box "ground.obj" 0. 0. (-0.025) 10. 10. 0.05;
  (* indigo walls, 5 wide x 5 high (z 0..5), 0.15 thick *)
  box "wall_left.obj" 2.5 0. 2.5 0.15 5. 5.;
  box "wall_back.obj" 0. 2.5 2.5 5. 0.15 5.;
  logo_plate ();
  box "cube.obj" 0. 0. 0.5 1. 1. 1.;
  sphere "sphere.obj" 1.5 (-1.5) 1. 0.5 24 16;
  (* marker spheres at the light positions (the lights in
     lighting.humanoc sit 0.2 toward the camera, y=-0.2, so the
     marker geometry does not occlude the light centre) *)
  sphere "marker_red.obj" 1. 0. 2. 0.1 16 12;
  sphere "marker_green.obj" (-1.) 0. 2. 0.1 16 12;
  sphere "marker_blue.obj" 0. 0. 4. 0.1 16 12;
  print_endline "lighting: 9 obj parts written"
