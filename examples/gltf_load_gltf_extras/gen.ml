(* Bevy examples/gltf/load_gltf_extras.rs semantic copy
   (MIT/Apache upstream): loads models/extras/
   gltf_extras.glb Scene0 -- a barebones scene containing
   one of each glTF extras type (scene / node / mesh /
   material extras) -- Camera3d (2,2,2) -> origin,
   DirectionalLight shadows_enabled; a UI Text node
   (absolute, top/left 12px, 15px font) displays the
   extras values queried from the spawned scene.

   humanoc form: five procedural carriers on pedestals,
   one per extras kind, colour-coded and gently bobbing
   in sequence (custom bones + clip, bob pose()/bind()):
   scene extras (big cube, centre back), node extras
   (sphere), mesh extras (cube), material extras
   (sphere), primitive extras (cone-like stack). The
   extras payloads themselves are registered in this
   header (below) since there is no text surface.
   Bevy Y-up -> bob Z-up (x,y,z)->(x,-z,y), camera
   (2.6,-2.6,2.6) -> origin-ish. Parts GLB via
   tools/glb.ml, generated .glb gitignored, cwd = here.

   Extras payloads (authored stand-ins, upstream asset
   values not vendored): scene {"name":"extras_scene"},
   node {"node_extra":1}, mesh {"mesh_extra":2},
   material {"material_extra":3}, primitive
   {"primitive_extra":4}.

   BLOCKED / approximation (registered, not faked):
   - gltf_extras.glb asset + GltfExtras/GltfMeshExtras/
     GltfMaterialExtras/GltfSceneExtras components and
     their query: no extras surface offline; carriers
     are procedural, payloads documented above only.
   - UI Text display of extras: UI excluded per
     AGENTS.md, not implemented. *)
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
# Bevy examples/gltf/load_gltf_extras.rs (MIT/Apache
# upstream): gltf_extras.glb Scene0, one of each extras
# type (scene/node/mesh/material), Camera3d (2,2,2),
# DirectionalLight shadows, UI Text shows extras values.
# humanoc form: five colour-coded procedural carriers
# (scene cube back-centre, node sphere, mesh cube,
# material sphere, primitive stack) on pedestals,
# bobbing in sequence (custom bones+clip, bob
# pose()/bind()). Bevy Y-up -> bob Z-up (x,y,z)->(x,-z,y).
# Extras payloads (authored stand-ins): scene
# {"name":"extras_scene"}, node {"node_extra":1}, mesh
# {"mesh_extra":2}, material {"material_extra":3},
# primitive {"primitive_extra":4}.
# BLOCKED: extras asset/components/query (no surface;
# payloads documented only), UI Text (UI excluded).
# Regenerate: (cd examples/gltf_load_gltf_extras && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/gltf_load_gltf_extras/gltf_load_gltf_extras.humanoc \
#     --out build/examples/gltf_load_gltf_extras --fast --size 854x480 \
#     --frames 150 --fps 30 --render gltf_load_gltf_extras.gif
|}

let () =
  (* carriers: (name, x, y) ; pedestal + shape per kind *)
  let carriers =
    [ ("scene", 0., 0.85); ("node", -1.55, -0.15);
      ("mesh", -0.55, -0.35); ("material", 0.55, -0.35);
      ("primitive", 1.55, -0.15) ]
  in
  List.iter
    (fun (name, x, y) ->
       Glb.write_box (path ("ped_" ^ name ^ ".glb"))
         (x, y, 0.18) (0.62, 0.62, 0.36) 0.)
    carriers;
  Glb.write_box (path "scene_cube.glb") (0., 0.85, 0.95)
    (0.95, 0.95, 0.95) 18.;
  write_segment "node_sphere.glb"
    (-1.55, -0.15, 0.78) (-1.55, -0.15, 0.78) 0.40;
  Glb.write_box (path "mesh_cube.glb") (-0.55, -0.35, 0.76)
    (0.72, 0.72, 0.72) (-14.);
  write_segment "material_sphere.glb"
    (0.55, -0.35, 0.78) (0.55, -0.35, 0.78) 0.40;
  (* primitive: stacked shrinking boxes (cone-like) *)
  Glb.write_box (path "prim_0.glb") (1.55, -0.15, 0.52)
    (0.72, 0.72, 0.30) 0.;
  Glb.write_box (path "prim_1.glb") (1.55, -0.15, 0.82)
    (0.50, 0.50, 0.30) 22.;
  Glb.write_box (path "prim_2.glb") (1.55, -0.15, 1.12)
    (0.28, 0.28, 0.30) 45.;
  Glb.write_box (path "floor.glb") (0., 0.2, -0.05)
    (4.6, 3.0, 0.10) 0.;
  let oc = open_out (path "gltf_load_gltf_extras.humanoc") in
  output_string oc (String.sub header 1 (String.length header - 1));
  let line s = output_string oc (s ^ "\n") in
  List.iter line
    [ "schema=humanoc-project/1";
      "character_id=615";
      "topology=bevy-gltf-load-gltf-extras/1";
      "params_hash=gltf_load_gltf_extras";
      "height=1";
      "rig=custom";
      "ground=false";
      "background=0.12,0.12,0.14:0.5";
      "bone=root:-:0,0,0:0,0,1";
      "bone=b_scene:root:0,0.85,0.3:0,0.85,1.3";
      "bone=b_node:root:-1.55,-0.15,0.3:-1.55,-0.15,1.3";
      "bone=b_mesh:root:-0.55,-0.35,0.3:-0.55,-0.35,1.3";
      "bone=b_material:root:0.55,-0.35,0.3:0.55,-0.35,1.3";
      "bone=b_primitive:root:1.55,-0.15,0.3:1.55,-0.15,1.3";
      "clip=extras";
      "clipdecl=extras:5";
      "clippose=extras:b_scene:0,0,-20:0,0,20";
      "clippose=extras:b_node:0,0,25:0,0,-25";
      "clippose=extras:b_mesh:0,0,-25:0,0,25";
      "clippose=extras:b_material:0,0,25:0,0,-25";
      "clippose=extras:b_primitive:0,0,-25:0,0,25";
      "camera=2.4,-3.9,2.5:0,0.1,0.55:45";
      "light=sun:0.45,0.75,-0.6:1,1,1:2.2";
      "light=area:0,-3.4,2.6:0,0,0.5:1,1,1:240:5,3";
      "part=floor:floor.glb:matte:0.32,0.34,0.38:root";
      "part=ped_scene:ped_scene.glb:matte:0.45,0.47,0.52:root";
      "part=ped_node:ped_node.glb:matte:0.45,0.47,0.52:root";
      "part=ped_mesh:ped_mesh.glb:matte:0.45,0.47,0.52:root";
      "part=ped_material:ped_material.glb:matte:0.45,0.47,0.52:root";
      "part=ped_primitive:ped_primitive.glb:matte:0.45,0.47,0.52:root";
      "part=scene_cube:scene_cube.glb:plastic:0.90,0.75,0.25:b_scene";
      "part=node_sphere:node_sphere.glb:plastic:0.30,0.65,0.95:b_node";
      "part=mesh_cube:mesh_cube.glb:plastic:0.35,0.85,0.45:b_mesh";
      "part=material_sphere:material_sphere.glb:ceramic:0.95,0.45,0.35:b_material";
      "part=prim_0:prim_0.glb:plastic:0.70,0.40,0.95:b_primitive";
      "part=prim_1:prim_1.glb:plastic:0.78,0.50,0.98:b_primitive";
      "part=prim_2:prim_2.glb:plastic:0.86,0.62,1.00:b_primitive" ];
  close_out oc;
  print_endline "gltf_load_gltf_extras: parts + humanoc written"
