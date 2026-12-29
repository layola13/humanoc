(* Bevy examples/3d/vertex_colors.rs -> OBJ parts (MIT/Apache
   upstream). Semantics copied: Plane3d 5x5 srgb(0.3,0.5,0.3),
   Cuboid::default() (1x1x1) at (0,0.5,0) with ATTRIBUTE_COLOR
   per vertex [(1-r)/2,(1-g)/2,(1-b)/2,1] from local position
   (r,g,b), base material white so vertex colors show unscaled;
   PointLight (4,5,4) shadows on and Camera3d (-2,2.5,5) looking
   at origin live in vertex_colors.humanoc.
   BLOCKED / approximation: the .humanoc project form and bob
   mat() carry one colour per part, no per-vertex colour surface
   (load() + mat(color=) overrides), so continuous vertex-colour
   interpolation cannot be driven. The cube is decomposed into
   4x4x4 sub-cubes, each matte-coloured by the exact upstream
   formula sampled at its centre: a 4-step-per-axis staircase of
   the true gradient (channel values 0.6875/0.5625/0.4375/0.3125
   for local centres -0.375/-0.125/0.125/0.375), silhouette and
   gradient direction exact, interpolation smoothness not faked.
   Bevy y-up -> bob z-up: (x,y,z) -> (x,-z,y). Plane gets 0.02
   thickness so bob sees a closed solid, top at y=0.
   Run: ocaml examples/vertex_colors/gen.ml (OBJs beside itself) *)

let dir = Filename.dirname Sys.argv.(0)

type mesh = { mutable verts : (float * float * float) list;
              mutable faces : int list list }

let new_mesh () = { verts = []; faces = [] }

(* add a Bevy-space vertex, stored mapped to bob space; 1-based idx *)
let v m (x, y, z) =
  m.verts <- (x, -.z, y) :: m.verts;
  List.length m.verts

let face m idxs = m.faces <- idxs :: m.faces
let quad m a b c d = face m [ a; b; c ]; face m [ a; c; d ]

(* closed solids must wind outward (bob verify: volume > 0);
   flip all faces if the signed volume says otherwise *)
let orient m =
  let vs = Array.of_list (List.rev m.verts) in
  let vol = List.fold_left (fun acc f ->
    match f with
    | [ a; b; c ] ->
        let (ax, ay, az) = vs.(a - 1) and (bx, by, bz) = vs.(b - 1)
        and (cx, cy, cz) = vs.(c - 1) in
        acc +. (ax *. (by *. cz -. bz *. cy)
                -. ay *. (bx *. cz -. bz *. cx)
                +. az *. (bx *. cy -. by *. cx)) /. 6.
    | _ -> acc) 0. m.faces in
  if vol < 0. then m.faces <- List.map List.rev m.faces

let write_obj name m =
  orient m;
  let oc = open_out (Filename.concat dir name) in
  List.iter (fun (x, y, z) -> Printf.fprintf oc "v %.6f %.6f %.6f\n" x y z)
    (List.rev m.verts);
  List.iter
    (fun f ->
      output_string oc "f";
      List.iter (Printf.fprintf oc " %d") f;
      output_char oc '\n')
    (List.rev m.faces);
  close_out oc;
  Printf.printf "%s: %d verts %d faces\n" name
    (List.length m.verts) (List.length m.faces)

(* axis-aligned box, centre + full size, Bevy coords *)
let box cx cy cz sx sy sz =
  let m = new_mesh () in
  let x0 = cx -. sx /. 2. and x1 = cx +. sx /. 2. in
  let y0 = cy -. sy /. 2. and y1 = cy +. sy /. 2. in
  let z0 = cz -. sz /. 2. and z1 = cz +. sz /. 2. in
  let a = v m (x0, y0, z0) and b = v m (x1, y0, z0) in
  let c = v m (x1, y0, z1) and d = v m (x0, y0, z1) in
  let e = v m (x0, y1, z0) and f = v m (x1, y1, z0) in
  let g = v m (x1, y1, z1) and h = v m (x0, y1, z1) in
  quad m e f g h; quad m b a d c; quad m a b f e;
  quad m c d h g; quad m b c g f; quad m d a e h;
  m

let () =
  write_obj "plane.obj" (box 0. (-0.01) 0. 5. 0.02 5.);
  (* 4x4x4 sub-cubes; cell_i_j_k, i/j/k = x/y/z step 0..3.
     Centre local coord -0.375+0.25*step, world y offset +0.5.
     Colour per cell lives in vertex_colors.humanoc:
     channel(step) = (1 - (-0.375+0.25*step)) / 2. *)
  for i = 0 to 3 do
    for j = 0 to 3 do
      for k = 0 to 3 do
        let c s = -0.375 +. 0.25 *. float s in
        write_obj
          (Printf.sprintf "cell_%d_%d_%d.obj" i j k)
          (box (c i) (0.5 +. c j) (c k) 0.25 0.25 0.25)
      done
    done
  done
