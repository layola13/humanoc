(* Bevy examples/3d/shadow_caster_receiver.rs -> GLB parts
   (MIT/Apache upstream). Semantics copied (see
   shadow_caster_receiver.humanoc for lights/camera and the
   blocked NotShadowCaster / NotShadowReceiver concept gap):
   red sphere r=0.25 (initially a shadow caster) and blue
   sphere r=0.25 (NotShadowCaster), both floating at height 2;
   lime 20x20 floating plane at height 1, offset to the far
   side (NotShadowCaster + NotShadowReceiver); white 20x20
   ground plane (shadow receiver). Bevy Y-up is mapped to
   humanoc Z-up, (x,y,z) -> (x,-z,y); the coordinates below
   are the resulting humanoc (Z-up) centres/sizes, baked into
   the GLB parts. Flat planes get a small thickness so every
   part is a closed solid (verify: volume > 0), top face at
   the Bevy plane height. Default part format is GLB, not OBJ
   (AGENTS.md), via tools/glb.ml; run with cwd = this
   directory (tools/humanoc.ml does that on every
   build/render); generated .glb parts are gitignored and
   regenerated each run. *)
#use "../../tools/glb.ml";;

let pi = acos (-1.)

(* UV sphere, scene Z-up centre + radius, smooth outward
   normals; [segs] around Z, [rings] pole to pole, seam
   wrapped. *)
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
  (* red sphere, bevy (-1,2,0): initially casts a shadow *)
  write_sphere "sphere_red.glb" (-1., 0., 2.) 0.25 24 16;
  (* blue sphere, bevy (1,2,0): NotShadowCaster upstream;
     bob has no such switch, it casts here (blocked, see
     shadow_caster_receiver.humanoc) *)
  write_sphere "sphere_blue.glb" (1., 0., 2.) 0.25 24 16;
  (* lime floating plane, bevy centre (0,1,-10) size 20x20:
     humanoc centre (0,10,1), slab top at z=1, 0.05 thick;
     NotShadowCaster + NotShadowReceiver upstream, both
     blocked in bob (it casts onto and receives from the
     ground/spheres here) *)
  Glb.write_box "plane_lime.glb" (0., 10., 0.975) (20., 20., 0.05) 0.;
  (* white ground plane, bevy origin size 20x20: slab top
     at z=0, the shadow receiver in both renderers *)
  Glb.write_box "ground.glb" (0., 0., -0.025) (20., 20., 0.05) 0.;
  print_endline "shadow_caster_receiver: 4 glb parts written"
