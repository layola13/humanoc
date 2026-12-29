(* Bevy examples/animation/morph_targets.rs -> GLB parts
   (MIT/Apache upstream). Semantics copied: load
   models/animated/MorphStressTest.gltf scene 0, play its
   animation 2 repeat (morph target weights), print morph
   target names as mesh assets load (name_morphs);
   GlobalAmbientLight brightness 150; DirectionalLight
   rotated Quat Z 90 deg; Camera3d (3,2.1,10.2)->origin.
   Bevy y-up -> bob z-up: (x,y,z)->(x,-z,y).
   BLOCKED / approximation (registered, not faked):
   - MorphStressTest.gltf asset is not in this repo and
     bob/project form has no morph-target weight surface
     (GLB parts are static geometry, clippose swings bone
     rotations): a procedural subdivided sphere (radius
     1.9, substitute scale) with two
     substitute morph fields baked at mid weight
     (equator bulge, z twist; names printed by this
     script like name_morphs) is bound to five stacked
     slice bones whose alternating swings wobble it,
     approximating morph-weight oscillation. Eyes/nose
     ride the upper slice bones.
   - Exact morph names/weights/clip timing of the asset,
     AssetEvent name printing at runtime: not available.
   - Ambient 150 / directional rotation: bob area fill +
     sun from the side stand in.
   Parts are GLB via tools/glb.ml; run with cwd = this
   directory; generated .glb parts are gitignored. This
   script also writes morph_targets.humanoc. *)
#use "../../tools/glb.ml";;

let dir = Filename.dirname Sys.argv.(0)
let pi = 4.0 *. atan 1.0
let radius = 1.9

(* sphere with substitute morph fields baked at weight 0.5:
   bulge: r *= 1 + 0.5*0.32*sin(phi)^2 (equator swell)
   twist: rotate xy by 0.5*0.6*(z/radius) radians *)
let write_morph_sphere file =
  let rings = 24 and segs = 32 in
  let vertex i j =
    let phi = pi *. float i /. float rings in (* from +z *)
    let theta = 2. *. pi *. float j /. float segs in
    let bulge = 1. +. 0.16 *. (sin phi *. sin phi) in
    let r = radius *. bulge in
    let x = r *. sin phi *. cos theta in
    let y = r *. sin phi *. sin theta in
    let z = radius *. cos phi in
    let twist = 0.3 *. (z /. radius) in
    let (x, y) = (x *. cos twist -. y *. sin twist,
                  x *. sin twist +. y *. cos twist) in
    let n_len = sqrt (x *. x +. y *. y +. z *. z) in
    ((x, y, z), (x /. n_len, y /. n_len, z /. n_len)) in
  let vertices =
    List.concat_map (fun i -> List.init segs (vertex i))
      (List.init (rings + 1) (fun i -> i)) in
  let idx i j = i * segs + (j mod segs) in
  let triangles =
    List.concat_map
      (fun i -> List.concat_map
          (fun j -> [ (idx i j, idx (i + 1) j, idx (i + 1) (j + 1));
                      (idx i j, idx (i + 1) (j + 1), idx i (j + 1)) ])
          (List.init segs (fun j -> j)))
      (List.init rings (fun i -> i)) in
  Glb.write (Filename.concat dir file) vertices triangles

(* small ellipsoid blob (eyes/nose), blend_graph form *)
type vec = float * float * float
let add (a, b, c) (d, e, f) : vec = (a +. d, b +. e, c +. f)
let scale k (a, b, c) : vec = (k *. a, k *. b, k *. c)

let write_blob file centre r =
  let rings = 10 and segs = 14 in
  let vertex i j =
    let phi = pi *. float i /. float rings in
    let theta = 2. *. pi *. float j /. float segs in
    let dirv = (sin phi *. cos theta, sin phi *. sin theta,
                cos phi) in
    (add centre (scale r dirv), dirv) in
  let vertices =
    List.concat_map (fun i -> List.init segs (vertex i))
      (List.init (rings + 1) (fun i -> i)) in
  let idx i j = i * segs + (j mod segs) in
  let triangles =
    List.concat_map
      (fun i -> List.concat_map
          (fun j -> [ (idx i j, idx (i + 1) j, idx (i + 1) (j + 1));
                      (idx i j, idx (i + 1) (j + 1), idx i (j + 1)) ])
          (List.init segs (fun j -> j)))
      (List.init rings (fun i -> i)) in
  Glb.write (Filename.concat dir file) vertices triangles

let header = {|
# Bevy examples/animation/morph_targets.rs semantic copy
# (MIT/Apache bevy): MorphStressTest.gltf scene 0,
# animation 2 repeat (morph weights), morph names
# printed on mesh load; ambient 150; DirectionalLight
# rot Z 90 deg; Camera3d (3,2.1,10.2)->origin.
# Bevy Y-up -> bob Z-up (x,y,z)->(x,-z,y).
# BLOCKED: asset absent + no morph-weight surface in
# bob/project form: procedural sphere with substitute
# morph fields (equator bulge, z twist) baked at mid
# weight, bound to five slice bones whose alternating
# swings approximate weight oscillation; gen.ml prints
# the morph names. Exact names/weights/timing blocked.
# Regenerate: (cd examples/morph_targets && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/morph_targets/morph_targets.humanoc \
#     --out build/examples/morph_targets --fast --size 854x480 \
#     --frames 150 --fps 30 --render morph_targets.gif
schema=humanoc-project/1
character_id=86
topology=bevy-morph-targets/1
params_hash=morph_targets
rig=custom
bone=root:-:0,0,-2.6:0,0,-1.9
bone=slice0:root:0,0,-1.9:0,0,-1.14
bone=slice1:slice0:0,0,-1.14:0,0,-0.38
bone=slice2:slice1:0,0,-0.38:0,0,0.38
bone=slice3:slice2:0,0,0.38:0,0,1.14
bone=slice4:slice3:0,0,1.14:0,0,1.9
clip=morph
clipdecl=morph:5
clippose=morph:slice0:-4,0,-3:4,0,3
clippose=morph:slice1:4,0,3:-4,0,-3
clippose=morph:slice2:-4,0,-3:4,0,3
clippose=morph:slice3:4,0,3:-4,0,-3
clippose=morph:slice4:-4,0,-3:4,0,3
ground=false
camera=3,-10.2,2.1:0,0,0:45
light=sun:1,-0.2,-0.3:1,1,1:2.2
light=area:0,-7,3:0,0,0:1,1,1:350:8,5
part=body:body.glb:matte:0.75,0.55,0.85:slice0+slice1+slice2+slice3+slice4
part=eye_l:eye_l.glb:eye:0.07,0.07,0.07:slice3
part=eye_r:eye_r.glb:eye:0.07,0.07,0.07:slice3
part=nose:nose.glb:matte:0.9,0.5,0.55:slice2
|}

let () =
  write_morph_sphere "body.glb";
  write_blob "eye_l.glb" (0.66, -1.76, 0.66) 0.17;
  write_blob "eye_r.glb" (-0.66, -1.76, 0.66) 0.17;
  write_blob "nose.glb" (0., -2.04, 0.03) 0.24;
  let oc = open_out (Filename.concat dir "morph_targets.humanoc") in
  output_string oc (String.sub header 1 (String.length header - 1));
  close_out oc;
  print_endline "Morph target names for morph_targets/body.glb:";
  print_endline "  equator_bulge";
  print_endline "  z_twist";
  print_endline "morph_targets: 4 glb parts + humanoc written"
