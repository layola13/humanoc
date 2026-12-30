(* Bevy examples/gltf/edit_material_on_gltf.rs semantic
   copy (MIT/Apache upstream): three FlightHelmet scenes
   (models/FlightHelmet/FlightHelmet.gltf Scene0) at x =
   -1.25 / 0 / +1.25; an observer on WorldInstanceReady
   walks descendants, finds GltfMaterialName ==
   "LeatherPartsMat" and, where the root carries a
   ColorOverride component, clones that material with
   base_color replaced: left RED_300, right GREEN_300,
   centre keeps original materials. Camera3d (0,1,2.5)
   -> (0,0.25,0).

   humanoc form: procedural flight helmet (dome, glass
   visor, oxygen mask + hose, ear cups, leather chin
   strap) instanced three times; the leather parts carry
   exactly the upstream override colours (tailwind
   RED_300 #fca5a5, GREEN_300 #86efac, centre original
   brown), all other parts identical -- the material edit
   is baked into part colours. Gentle yaw swing per
   helmet (custom bones + clip, bob pose()/bind()) so
   the 5 s video shows the tint from several angles;
   upstream is static. Bevy Y-up -> bob Z-up
   (x,y,z)->(x,-z,y). Parts GLB via tools/glb.ml,
   generated .glb gitignored, cwd = this directory.

   BLOCKED / approximation (registered, not faked):
   - FlightHelmet.gltf asset/textures: not vendored;
     procedural helmet, flat colours, no PBR maps.
   - WorldInstanceReady observer / GltfMaterialName query
     / material clone at runtime: no scene-instance or
     material-edit surface offline; override result baked.
   - Static upstream scene: yaw swing added for video. *)
#use "../../tools/glb.ml";;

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

(* Ellipsoid segment a->b radius r (a = b gives a sphere). *)
let write_segment file a b r =
  let centre = mid a b in
  let axis = sub b a in
  let half = sqrt (dot axis axis) /. 2. in
  let u = if half < 1e-9 then (0., 0., 1.) else norm axis in
  let seed =
    if abs_float (dot u (0., 0., 1.)) > 0.9 then (1., 0., 0.)
    else (0., 0., 1.)
  in
  let v = norm (cross seed u) in
  let w = cross u v in
  let axial = if half < 1e-9 then r else half +. r *. 0.7 in
  let rings = 16 and segs = 24 in
  let vertex i j =
    let t = pi *. float i /. float rings in
    let s = 2. *. pi *. float j /. float segs in
    let radial = add (scale (cos s) v) (scale (sin s) w) in
    let pos =
      add centre
        (add (scale (cos t *. axial) u) (scale (sin t *. r) radial))
    in
    let normal =
      norm
        (add (scale (cos t /. axial) u) (scale (sin t /. r) radial))
    in
    (pos, normal)
  in
  let vertices =
    List.concat_map
      (fun i -> List.init segs (fun j -> vertex i j))
      (List.init (rings + 1) (fun i -> i))
  in
  let idx i j = i * segs + (j mod segs) in
  let triangles =
    List.concat_map
      (fun i ->
         List.concat_map
           (fun j ->
              [ (idx i j, idx (i + 1) j, idx (i + 1) (j + 1));
                (idx i j, idx (i + 1) (j + 1), idx i (j + 1)) ])
           (List.init segs (fun j -> j)))
      (List.init rings (fun i -> i))
  in
  Glb.write (path file) vertices triangles

let header = {|
# Bevy examples/gltf/edit_material_on_gltf.rs
# (MIT/Apache upstream): three FlightHelmet scenes at
# x=-1.25/0/+1.25; WorldInstanceReady observer replaces
# LeatherPartsMat base_color where ColorOverride present:
# left RED_300, right GREEN_300, centre original.
# Camera3d (0,1,2.5)->(0,0.25,0).
# humanoc form: procedural helmet x3, leather parts carry
# the exact override colours (baked), rest identical;
# gentle yaw swing (custom bones+clip, bob pose()/bind())
# for the video, upstream static. Bevy Y-up -> bob Z-up
# (x,y,z)->(x,-z,y).
# BLOCKED: FlightHelmet asset/textures (procedural, flat
# colours), runtime material edit/observer/name query
# (result baked, no such surface offline).
# Regenerate: (cd examples/gltf_edit_material_on_gltf && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/gltf_edit_material_on_gltf/gltf_edit_material_on_gltf.humanoc \
#     --out build/examples/gltf_edit_material_on_gltf --fast --size 854x480 \
#     --frames 150 --fps 30 --render gltf_edit_material_on_gltf.gif
|}

(* One helmet centred at x; leather colour (lr,lg,lb);
   returns part= lines bound to bone [bone]. *)
let helmet prefix x bone (lr, lg, lb) =
  let part name mat colour =
    Printf.sprintf "part=%s_%s:%s_%s.glb:%s:%s:%s"
      prefix name prefix name mat colour bone
  in
  write_segment (prefix ^ "_dome.glb")
    (x, 0., 0.30) (x, 0., 0.62) 0.36;
  write_segment (prefix ^ "_mask.glb")
    (x, -0.30, 0.20) (x, -0.30, 0.20) 0.17;
  write_segment (prefix ^ "_ear_l.glb")
    (x -. 0.36, 0., 0.42) (x -. 0.36, 0., 0.42) 0.14;
  write_segment (prefix ^ "_ear_r.glb")
    (x +. 0.36, 0., 0.42) (x +. 0.36, 0., 0.42) 0.14;
  write_segment (prefix ^ "_hose1.glb")
    (x +. 0.14, -0.34, 0.10) (x +. 0.14, -0.34, 0.10) 0.07;
  write_segment (prefix ^ "_hose2.glb")
    (x +. 0.26, -0.28, -0.04) (x +. 0.26, -0.28, -0.04) 0.07;
  write_segment (prefix ^ "_hose3.glb")
    (x +. 0.34, -0.16, -0.16) (x +. 0.34, -0.16, -0.16) 0.07;
  Glb.write_box (path (prefix ^ "_visor.glb"))
    (x, -0.30, 0.58) (0.46, 0.16, 0.30) 0.;
  Glb.write_box (path (prefix ^ "_strap.glb"))
    (x, -0.10, 0.06) (0.56, 0.42, 0.10) 0.;
  Glb.write_box (path (prefix ^ "_ridge.glb"))
    (x, 0.02, 0.94) (0.16, 0.52, 0.10) 0.;
  let leather = Printf.sprintf "%.3f,%.3f,%.3f" lr lg lb in
  [ part "dome" "plastic" "0.42,0.45,0.38";
    part "visor" "glass" "0.10,0.16,0.22";
    part "mask" "rubber" "0.25,0.26,0.27";
    part "ear_l" "leather" leather;
    part "ear_r" "leather" leather;
    part "strap" "leather" leather;
    part "ridge" "leather" leather;
    part "hose1" "rubber" "0.20,0.20,0.21";
    part "hose2" "rubber" "0.20,0.20,0.21";
    part "hose3" "rubber" "0.20,0.20,0.21" ]

let () =
  (* tailwind RED_300 #fca5a5, GREEN_300 #86efac *)
  let left = helmet "hl" (-1.25) "helm_l" (0.988, 0.647, 0.647) in
  let centre = helmet "hc" 0. "helm_c" (0.45, 0.30, 0.18) in
  let right = helmet "hr" 1.25 "helm_r" (0.525, 0.937, 0.675) in
  let oc = open_out (path "gltf_edit_material_on_gltf.humanoc") in
  output_string oc (String.sub header 1 (String.length header - 1));
  let line s = output_string oc (s ^ "\n") in
  List.iter line
    [ "schema=humanoc-project/1";
      "character_id=611";
      "topology=bevy-gltf-edit-material-on-gltf/1";
      "params_hash=gltf_edit_material_on_gltf";
      "height=1";
      "rig=custom";
      "ground=false";
      "background=0.12,0.12,0.14:0.5";
      "bone=root:-:0,0,-0.3:0,0,0.7";
      "bone=helm_l:root:-1.25,0,-0.3:-1.25,0,0.7";
      "bone=helm_c:root:0,0,-0.3:0,0,0.7";
      "bone=helm_r:root:1.25,0,-0.3:1.25,0,0.7";
      "clip=tint";
      "clipdecl=tint:5";
      "clippose=tint:helm_l:0,0,-16:0,0,16";
      "clippose=tint:helm_c:0,0,16:0,0,-16";
      "clippose=tint:helm_r:0,0,-16:0,0,16";
      "camera=0,-4.4,1.15:0,0,0.35:45";
      "light=sun:0.45,0.75,-0.6:1,1,1:2.2";
      "light=area:0,-3.6,2.2:0,0,0.3:1,1,1:220:5,3" ];
  List.iter line (left @ centre @ right);
  close_out oc;
  print_endline "gltf_edit_material_on_gltf: parts + humanoc written"
