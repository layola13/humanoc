(* Bevy examples/gltf/custom_gltf_vertex_attribute.rs
   semantic copy (MIT/Apache upstream): GltfPlugin maps the
   glTF custom attribute __BARYCENTRIC (registered as
   _BARYCENTRIC) to a MeshVertexAttribute; a Material2d
   shader (shaders/custom_gltf_2d.wesl) reads barycentric
   coords + vertex colour and shades a white border around
   each triangle of models/barycentric/barycentric.gltf,
   border thickness animated by global time; mesh scaled
   150x, GlobalAmbientLight white brightness 1/5.

   humanoc form: upstream renders in 2D (Material2d), which
   AGENTS.md excludes; per line task this example is still
   rendered, as a bob 3D equivalent: a triangulated disc
   (12 wedge primitives, vertex-colour-like hues) facing
   the camera, white border strips baked as geometry along
   every triangle edge, slowly swinging about the view
   axis via a custom bone + clip (bob pose()/bind()).
   Bevy Y-up -> bob Z-up (x,y,z)->(x,-z,y); disc lies in
   the XZ plane, normal -Y toward camera.
   Parts are GLB via tools/glb.ml; generated .glb are
   gitignored. Run with cwd = this directory.

   BLOCKED / approximation (registered, not faked):
   - Custom vertex attribute (__BARYCENTRIC) + Material2d
     shader: no custom-attribute/shader surface in bob or
     project form; barycentric borders are baked white
     edge geometry, thickness fixed (no time animation).
   - 2D rendering (Camera2d/Material2d): excluded surface;
     shown as a 3D disc facing camera instead.
   - barycentric.gltf asset + vertex colours: not
     vendored; procedural wedges with authored hues. *)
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
  if l < 1e-12 then failwith "degenerate vector"
  else scale (1. /. l) v

(* Thin triangular prism in the XZ plane (thickness along
   Y), CCW seen from -Y (camera side). *)
let write_wedge file a b c thick =
  let off = (0., thick /. 2., 0.) in
  let a1 = sub a off and b1 = sub b off and c1 = sub c off in
  let a2 = add a off and b2 = add b off and c2 = add c off in
  let n_front = (0., -1., 0.) and n_back = (0., 1., 0.) in
  let side p q =
    norm (cross (sub q p) (0., 1., 0.))
  in
  let vertices =
    [ (a1, n_front); (c1, n_front); (b1, n_front);
      (a2, n_back); (b2, n_back); (c2, n_back);
      (a1, side a b); (b1, side a b); (b2, side a b); (a2, side a b);
      (b1, side b c); (c1, side b c); (c2, side b c); (b2, side b c);
      (c1, side c a); (a1, side c a); (a2, side c a); (c2, side c a) ]
  in
  let triangles =
    [ (0, 1, 2); (3, 4, 5);
      (6, 7, 8); (6, 8, 9);
      (10, 11, 12); (10, 12, 13);
      (14, 15, 16); (14, 16, 17) ]
  in
  Glb.write (path file) vertices triangles

let header = {|
# Bevy examples/gltf/custom_gltf_vertex_attribute.rs
# (MIT/Apache upstream): __BARYCENTRIC custom glTF vertex
# attribute + Material2d shader shades white borders
# around each triangle (thickness animated by time) on
# models/barycentric/barycentric.gltf scaled 150x.
# humanoc form: upstream 2D surface is excluded per
# AGENTS.md; rendered here as bob 3D equivalent per line
# task: triangulated disc of 12 coloured wedge primitives
# facing camera, white borders baked as edge geometry,
# swinging about the view axis (custom bone + clip, bob
# pose()/bind()). Bevy Y-up -> bob Z-up (x,y,z)->(x,-z,y).
# BLOCKED: custom vertex attribute + shader (no surface;
# borders baked, fixed thickness), Camera2d/Material2d
# (2D excluded), barycentric.gltf asset/vertex colours
# (procedural wedges, authored hues).
# Regenerate: (cd examples/gltf_custom_gltf_vertex_attribute && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/gltf_custom_gltf_vertex_attribute/gltf_custom_gltf_vertex_attribute.humanoc \
#     --out build/examples/gltf_custom_gltf_vertex_attribute --fast --size 854x480 \
#     --frames 150 --fps 30 --render gltf_custom_gltf_vertex_attribute.gif
|}

let hues =
  [ (0.90, 0.25, 0.25); (0.95, 0.55, 0.20); (0.95, 0.85, 0.25);
    (0.55, 0.85, 0.30); (0.25, 0.80, 0.45); (0.20, 0.75, 0.75);
    (0.25, 0.55, 0.95); (0.35, 0.35, 0.95); (0.60, 0.30, 0.90);
    (0.85, 0.30, 0.75); (0.95, 0.35, 0.50); (0.90, 0.45, 0.35) ]

let () =
  let n = 12 in
  let r = 1.9 in
  let centre = (0., 0., 0.) in
  let rim i =
    let t = 2. *. pi *. float i /. float n in
    (r *. cos t, 0., r *. sin t)
  in
  let parts = ref [] in
  for i = 0 to n - 1 do
    let name = Printf.sprintf "wedge_%d" i in
    (* rim order swapped vs edges: positive signed volume *)
    write_wedge (name ^ ".glb") centre (rim (i + 1)) (rim i) 0.08;
    let (cr, cg, cb) = List.nth hues i in
    parts :=
      Printf.sprintf "part=%s:%s.glb:matte:%.3f,%.3f,%.3f:spin"
        name name cr cg cb :: !parts;
    (* white border: radial edge centre->rim i, two tris *)
    let e1 = Printf.sprintf "edge_r%d_a" i in
    let e2 = Printf.sprintf "edge_r%d_b" i in
    let p = centre and q = rim i in
    let d = norm (sub q p) in
    let perp = cross (0., 1., 0.) d in
    let h = scale 0.035 perp in
    let p' = add p (scale 0.03 d) and q' = sub q (scale 0.03 d) in
    write_wedge (e1 ^ ".glb") (add p' h) (sub p' h) (add q' h) 0.11;
    write_wedge (e2 ^ ".glb") (sub p' h) (sub q' h) (add q' h) 0.11;
    parts :=
      Printf.sprintf "part=%s:%s.glb:neon:1,1,1:spin" e1 e1
      :: Printf.sprintf "part=%s:%s.glb:neon:1,1,1:spin" e2 e2
      :: !parts;
    (* white border: rim edge rim i -> rim (i+1) *)
    let f1 = Printf.sprintf "edge_c%d_a" i in
    let f2 = Printf.sprintf "edge_c%d_b" i in
    let p = rim i and q = rim (i + 1) in
    let d = norm (sub q p) in
    let perp = cross (0., 1., 0.) d in
    let h = scale 0.035 perp in
    write_wedge (f1 ^ ".glb") (add p h) (sub p h) (add q h) 0.11;
    write_wedge (f2 ^ ".glb") (sub p h) (sub q h) (add q h) 0.11;
    parts :=
      Printf.sprintf "part=%s:%s.glb:neon:1,1,1:spin" f1 f1
      :: Printf.sprintf "part=%s:%s.glb:neon:1,1,1:spin" f2 f2
      :: !parts
  done;
  let oc =
    open_out (path "gltf_custom_gltf_vertex_attribute.humanoc")
  in
  output_string oc (String.sub header 1 (String.length header - 1));
  let line s = output_string oc (s ^ "\n") in
  List.iter line
    [ "schema=humanoc-project/1";
      "character_id=610";
      "topology=bevy-gltf-custom-gltf-vertex-attribute/1";
      "params_hash=gltf_custom_gltf_vertex_attribute";
      "height=1";
      "rig=custom";
      "ground=false";
      "background=0.10,0.11,0.14:0.5";
      "bone=spin:-:0,-0.5,0:0,0.5,0";
      "clip=bary";
      "clipdecl=bary:5";
      "clippose=bary:spin:0,-35,0:0,35,0";
      "camera=0,-6.2,0.7:0,0,0:45";
      "light=area:0,-5,2.5:0,0,0:1,1,1:260:5,3.5";
      "light=sun:0.3,0.8,-0.5:1,1,1:1.2" ];
  List.iter line (List.rev !parts);
  close_out oc;
  print_endline "gltf_custom_gltf_vertex_attribute: parts + humanoc written"
