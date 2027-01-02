(* Bevy examples/3d/3d_viewport_to_world.rs -> GLB parts
   (MIT/Apache upstream, attribution retained). Semantics
   copied: Plane3d 20x20 srgb(0.3,0.5,0.3) ground at y=0;
   gizmo circle radius 0.2, Color::WHITE, drawn 0.01 above
   the ground at the Camera::viewport_to_world cursor ray's
   plane intersection. Bevy y-up -> bob z-up (x,y,z)->(x,-z,y):
   plane is a thin box centred (0,0,-0.01) size (20,20,0.02);
   the circle is a flat torus (R=0.2 true upstream radius,
   tube 0.02) at z=0.01. The frozen cursor state is a
   foreground representative hit point (7,-9) (any cursor
   position is a valid upstream state; foreground keeps the
   r=0.2 ring legible as a ring, not a white dot). Live cursor input,
   viewport_to_world per-frame raycast and gizmo line width
   are blocked (registered in 3d_viewport_to_world.humanoc);
   the ring is neon = unlit white like the gizmo colour.
   Default part format is GLB, not OBJ (AGENTS.md), via
   tools/glb.ml; run with cwd = this directory
   (tools/humanoc.ml does that on every build/render);
   generated .glb parts are gitignored. *)
#use "../../tools/glb.ml";;

let pi = acos (-1.)

(* Flat torus in the scene XY plane, centre (cx,cy,cz), ring
   radius [r], tube radius [tube]; smooth outward normals. *)
let write_ring path (cx, cy, cz) r tube segs sides =
  let verts = ref [] in
  for i = 0 to segs - 1 do
    let th = 2. *. pi *. float_of_int i /. float_of_int segs in
    let dx = cos th and dy = sin th in
    for j = 0 to sides - 1 do
      let ph = 2. *. pi *. float_of_int j /. float_of_int sides in
      let nx = cos ph *. dx and ny = cos ph *. dy and nz = sin ph in
      verts :=
        ( ( cx +. ((r +. (tube *. cos ph)) *. dx),
            cy +. ((r +. (tube *. cos ph)) *. dy),
            cz +. (tube *. sin ph) ),
          (nx, ny, nz) )
        :: !verts
    done
  done;
  let verts = List.rev !verts in
  let idx i j = ((i mod segs) * sides) + (j mod sides) in
  let faces = ref [] in
  for i = 0 to segs - 1 do
    for j = 0 to sides - 1 do
      let a = idx i j and b = idx (i + 1) j in
      let c = idx (i + 1) (j + 1) and d = idx i (j + 1) in
      faces := (a, b, c) :: (a, c, d) :: !faces
    done
  done;
  Glb.write path verts !faces

let () =
  Glb.write_box "plane.glb" (0., 0., -0.01) (20., 20., 0.02) 0.;
  write_ring "cursor_ring.glb" (7., -9., 0.01) 0.2 0.02 64 12;
  print_endline "3d_viewport_to_world: 2 glb parts written"
