(* Bevy examples/gltf/load_gltf.rs semantic copy
   (MIT/Apache upstream): loads and renders a glTF file
   as a scene -- SceneRoot(GltfAssetLabel::Scene(0) of
   models/FlightHelmet/FlightHelmet.gltf), Camera3d
   (0.7,0.7,1.0) -> (0,0.3,0) with EnvironmentMapLight
   (pisa diffuse/specular ktx2, intensity 250).

   humanoc form: procedural flight helmet (dome, glass
   visor, oxygen mask + hose, leather ear cups/strap/
   ridge, metal fittings) as GLB parts really loaded by
   bob load() -- the glTF-scene load path this example
   demonstrates -- slowly yaw-swinging on a custom bone
   (bob pose()/bind()) so the 5 s video shows the model
   from several angles; upstream is static. Camera
   direction preserved, distance scaled to the procedural
   helmet. Bevy Y-up -> bob Z-up (x,y,z)->(x,-z,y).
   Parts GLB via tools/glb.ml, generated .glb gitignored,
   cwd = this directory.

   BLOCKED / approximation (registered, not faked):
   - FlightHelmet.gltf asset + PBR textures: not
     vendored; procedural geometry, flat colours.
   - EnvironmentMapLight (pisa ktx2 IBL): no env-map
     surface; sun + area fill stand in.
   - AssetServer/GltfAssetLabel scene spawn: no asset
     surface offline; parts load directly via bob. *)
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
  let rings = 18 and segs = 28 in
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
# Bevy examples/gltf/load_gltf.rs (MIT/Apache upstream):
# SceneRoot(Scene(0) of FlightHelmet.gltf), Camera3d
# (0.7,0.7,1.0)->(0,0.3,0), EnvironmentMapLight pisa
# ktx2 intensity 250.
# humanoc form: procedural flight helmet as GLB parts
# really loaded by bob load() (the glTF load path),
# yaw-swinging on a custom bone (bob pose()/bind()) for
# the video; upstream static. Bevy Y-up -> bob Z-up
# (x,y,z)->(x,-z,y), camera direction kept, dist scaled.
# BLOCKED: FlightHelmet asset/PBR textures (procedural,
# flat colours), env-map IBL (sun+area stand in),
# AssetServer label spawn (direct bob load).
# Regenerate: (cd examples/gltf_load_gltf && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/gltf_load_gltf/gltf_load_gltf.humanoc \
#     --out build/examples/gltf_load_gltf --fast --size 854x480 \
#     --frames 150 --fps 30 --render gltf_load_gltf.gif
|}

let () =
  write_segment "dome.glb" (0., 0., 0.42) (0., 0., 0.88) 0.52;
  write_segment "mask.glb" (0., -0.44, 0.28) (0., -0.44, 0.28) 0.25;
  write_segment "ear_l.glb" (-0.52, 0., 0.60) (-0.52, 0., 0.60) 0.20;
  write_segment "ear_r.glb" (0.52, 0., 0.60) (0.52, 0., 0.60) 0.20;
  write_segment "hose1.glb" (0.20, -0.50, 0.14) (0.20, -0.50, 0.14) 0.10;
  write_segment "hose2.glb" (0.38, -0.42, -0.06) (0.38, -0.42, -0.06) 0.10;
  write_segment "hose3.glb" (0.50, -0.24, -0.24) (0.50, -0.24, -0.24) 0.10;
  write_segment "knob_l.glb" (-0.66, 0., 0.60) (-0.66, 0., 0.60) 0.08;
  write_segment "knob_r.glb" (0.66, 0., 0.60) (0.66, 0., 0.60) 0.08;
  Glb.write_box (path "visor.glb") (0., -0.44, 0.84) (0.66, 0.22, 0.42) 0.;
  Glb.write_box (path "strap.glb") (0., -0.14, 0.08) (0.80, 0.60, 0.14) 0.;
  Glb.write_box (path "ridge.glb") (0., 0.03, 1.34) (0.22, 0.74, 0.14) 0.;
  Glb.write_box (path "buckle.glb") (0., -0.46, 0.08) (0.20, 0.08, 0.16) 0.;
  let oc = open_out (path "gltf_load_gltf.humanoc") in
  output_string oc (String.sub header 1 (String.length header - 1));
  let line s = output_string oc (s ^ "\n") in
  List.iter line
    [ "schema=humanoc-project/1";
      "character_id=614";
      "topology=bevy-gltf-load-gltf/1";
      "params_hash=gltf_load_gltf";
      "height=1";
      "rig=custom";
      "ground=false";
      "background=0.12,0.12,0.14:0.5";
      "bone=helm:-:0,0,-0.4:0,0,1.0";
      "clip=show";
      "clipdecl=show:5";
      "clippose=show:helm:0,0,-32:0,0,32";
      "camera=1.35,-2.55,1.35:0,0,0.55:45";
      "light=sun:0.5,0.7,-0.55:1,0.98,0.94:2.4";
      "light=area:-1.6,-2.4,2.0:0,0,0.5:1,1,1:200:3.5,2.5";
      "part=dome:dome.glb:plastic:0.42,0.45,0.38:helm";
      "part=visor:visor.glb:glass:0.10,0.16,0.22:helm";
      "part=mask:mask.glb:rubber:0.25,0.26,0.27:helm";
      "part=ear_l:ear_l.glb:leather:0.45,0.30,0.18:helm";
      "part=ear_r:ear_r.glb:leather:0.45,0.30,0.18:helm";
      "part=strap:strap.glb:leather:0.45,0.30,0.18:helm";
      "part=ridge:ridge.glb:leather:0.38,0.25,0.15:helm";
      "part=hose1:hose1.glb:rubber:0.20,0.20,0.21:helm";
      "part=hose2:hose2.glb:rubber:0.20,0.20,0.21:helm";
      "part=hose3:hose3.glb:rubber:0.20,0.20,0.21:helm";
      "part=knob_l:knob_l.glb:brass:0.72,0.55,0.25:helm";
      "part=knob_r:knob_r.glb:brass:0.72,0.55,0.25:helm";
      "part=buckle:buckle.glb:brass:0.72,0.55,0.25:helm" ];
  close_out oc;
  print_endline "gltf_load_gltf: parts + humanoc written"
