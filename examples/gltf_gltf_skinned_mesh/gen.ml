(* Bevy examples/gltf/gltf_skinned_mesh.rs semantic copy
   (MIT/Apache upstream): skinned mesh + joints loaded
   from models/SimpleSkin/SimpleSkin.gltf Scene0; a
   system walks the scene hierarchy (mesh node -> first
   joint -> second joint) and sets the second joint's
   rotation to Quat::from_rotation_z(FRAC_PI_2 *
   sin(elapsed)) every frame. Camera3d (-2,2.5,5) ->
   (0,1,0).

   humanoc form: procedural SimpleSkin equivalent -- a
   1-wide, 2-tall segmented strip (4 two-tone segments so
   skinning bend is visible) bound to a two-bone custom
   skeleton (joint1 at z=0..1, joint2 at z=1..2); clip
   swings joint2 -90..+90 deg, bob automatic weights
   grade the bend across the joint (pose()/bind() really
   skin the strip). Joint spheres mark the hierarchy.
   Bevy Y-up -> bob Z-up (x,y,z)->(x,-z,y): upstream
   rotation about Bevy Z becomes rotation about bob -Y,
   camera (-2,-5,2.5) -> (0,0,1). Parts GLB via
   hb_geometry, generated .glb gitignored, cwd = here.

   BLOCKED / approximation (registered, not faked):
   - SimpleSkin.gltf asset (exact mesh/weights/IBM): not
     vendored; procedural strip, bob automatic weights
     instead of authored JOINTS_0/WEIGHTS_0.
   - Hierarchy query (ChildOf/Children/SkinnedMesh) to
     find the joint: no ECS surface offline; joint2 is
     named directly in clippose.
   - sin(elapsed) timing: 5 s cosine clip swing, same
     -90..+90 deg range, period stretched to the video. *)
#use "../../tools/hb_geometry.ml";;

let dir = Filename.dirname Sys.argv.(0)
let pi = 4.0 *. atan 1.0
let path f = Filename.concat dir f

type vec = float * float * float

let sub (a, b, c) (d, e, f) : vec = (a -. d, b -. e, c -. f)
let add (a, b, c) (d, e, f) : vec = (a +. d, b +. e, c +. f)
let scale s (a, b, c) : vec = (s *. a, s *. b, s *. c)
let dot (a, b, c) (d, e, f) = a *. d +. b *. e +. c *. f
let cross (a, b, c) (d, e, f) : vec =
  (b *. f -. c *. e, c *. d -. a *. f, a *. e -. b *. d)
let norm v =
  let l = sqrt (dot v v) in
  if l < 1e-12 then failwith "degenerate segment axis"
  else scale (1. /. l) v
let mid a b = scale 0.5 (add a b)

(* Ellipsoid segment a->b radius r via hb_geometry
   (sphere-uv scaled under the axis basis). *)
let write_segment file a b r =
  Hb_geometry.segment_scene (path file) a b r 28 18

let header = {|
# Bevy examples/gltf/gltf_skinned_mesh.rs (MIT/Apache
# upstream): SimpleSkin.gltf Scene0; system finds second
# joint via hierarchy and rotates it FRAC_PI_2*sin(t)
# about Bevy Z. Camera3d (-2,2.5,5)->(0,1,0).
# humanoc form: procedural 1x2 segmented strip bound to
# joint1+joint2 custom skeleton, clip swings joint2
# -90..+90 deg, bob weights grade the bend (pose()/bind()
# really skin it). Bevy Y-up -> bob Z-up (x,y,z)->(x,-z,y):
# rotation axis Bevy Z -> bob -Y, camera (-2,-5,2.5).
# BLOCKED: SimpleSkin asset/exact weights (procedural,
# bob automatic weights), hierarchy query (joint named
# directly), sin timing (5 s cosine clip, same range).
# Regenerate: (cd examples/gltf_gltf_skinned_mesh && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/gltf_gltf_skinned_mesh/gltf_gltf_skinned_mesh.humanoc \
#     --out build/examples/gltf_gltf_skinned_mesh --fast --size 854x480 \
#     --frames 150 --fps 30 --render gltf_gltf_skinned_mesh.gif
|}

let () =
  (* 8 thin segments, alternating colours, z = 0..2 *)
  let parts = ref [] in
  for i = 0 to 7 do
    let name = Printf.sprintf "seg_%d" i in
    let zc = 0.125 +. 0.25 *. float i in
    Hb_geometry.box_scene (path (name ^ ".glb")) (0., 0., zc)
      (1.0, 0.10, 0.24) 0.;
    let colour =
      if i mod 2 = 0 then "0.85,0.45,0.20" else "0.25,0.55,0.85"
    in
    parts :=
      Printf.sprintf "part=%s:%s.glb:matte:%s:joint1+joint2"
        name name colour :: !parts
  done;
  write_segment "joint1_ball.glb" (0., -0.10, 0.) (0., -0.10, 0.) 0.11;
  write_segment "joint2_ball.glb" (0., -0.10, 1.) (0., -0.10, 1.) 0.11;
  Hb_geometry.box_scene (path "base.glb") (0., 0., -0.06) (1.6, 0.9, 0.12) 0.;
  let oc = open_out (path "gltf_gltf_skinned_mesh.humanoc") in
  output_string oc (String.sub header 1 (String.length header - 1));
  let line s = output_string oc (s ^ "\n") in
  List.iter line
    [ "schema=humanoc-project/1";
      "character_id=613";
      "topology=bevy-gltf-gltf-skinned-mesh/1";
      "params_hash=gltf_gltf_skinned_mesh";
      "height=1";
      "rig=custom";
      "ground=false";
      "background=0.12,0.12,0.14:0.5";
      "bone=root:-:0,0,-0.2:0,0,0";
      "bone=joint1:root:0,0,0:0,0,1";
      "bone=joint2:joint1:0,0,1:0,0,2";
      "clip=joint";
      "clipdecl=joint:5";
      "clippose=joint:joint2:0,90,0:0,-90,0";
      "camera=-2,-5,2.5:0,0,1:45";
      "light=sun:0.4,0.8,-0.55:1,1,1:2.0";
      "light=area:-1.5,-4,3:0,0,1:1,1,1:240:4,3" ];
  List.iter line (List.rev !parts);
  List.iter line
    [ "part=joint1_ball:joint1_ball.glb:neon:0.95,0.85,0.25:joint1";
      "part=joint2_ball:joint2_ball.glb:neon:0.95,0.35,0.35:joint2";
      "part=base:base.glb:matte:0.35,0.37,0.40:root" ];
  close_out oc;
  print_endline "gltf_gltf_skinned_mesh: parts + humanoc written"
