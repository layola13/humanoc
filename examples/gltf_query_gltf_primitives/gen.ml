(* Bevy examples/gltf/query_gltf_primitives.rs semantic
   copy (MIT/Apache upstream): spawns Scene0 of
   models/GltfPrimitives/gltf_primitives.glb, Camera3d
   (4,4,12) -> (0,0,0.5), DirectionalLight rotated
   Euler ZYX (0,1,-PI/4); a system queries
   (MeshMaterial3d<StandardMaterial>, Mesh3d,
   GltfMaterialName) over the spawned primitives, finds
   the material by name ("Top"), and rotates its base
   colour hue by 100 deg/s (initialising it to
   Hsla(0,0.9,0.7) if not already Hsla).

   humanoc form: 3x3 grid of procedural primitives
   (cubes / spheres / stacks, one per glTF primitive)
   with distinct materials; the top row is the queried
   "Top" material, its hue baked as a gradient across
   the row (the hue-rotation sequence frozen), and the
   top row gently swings on custom bones (bob
   pose()/bind()) to mark it as the queried set. Other
   rows keep static authored colours. Bevy Y-up -> bob
   Z-up (x,y,z)->(x,-z,y), camera (3.2,-8.5,3.2).
   Parts GLB via tools/glb.ml, generated .glb
   gitignored, cwd = this directory.

   BLOCKED / approximation (registered, not faked):
   - gltf_primitives.glb asset + primitive/material
     name query: no scene-query surface offline; the
     "Top" set is authored directly.
   - Per-frame hue rotation of a live material: no
     material-animation surface; hue gradient baked,
     motion shown by the swing instead. *)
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

(* Hsla(h,0.9,0.7) -> rgb, for the baked "Top" gradient. *)
let hsla_rgb h =
  let s = 0.9 and l = 0.7 in
  let c = (1. -. abs_float (2. *. l -. 1.)) *. s in
  let h' = mod_float h 360. /. 60. in
  let x = c *. (1. -. abs_float (mod_float h' 2. -. 1.)) in
  let m = l -. c /. 2. in
  let (r, g, b) =
    if h' < 1. then (c, x, 0.)
    else if h' < 2. then (x, c, 0.)
    else if h' < 3. then (0., c, x)
    else if h' < 4. then (0., x, c)
    else if h' < 5. then (x, 0., c)
    else (c, 0., x)
  in
  (r +. m, g +. m, b +. m)

let header = {|
# Bevy examples/gltf/query_gltf_primitives.rs (MIT/Apache
# upstream): gltf_primitives.glb Scene0, Camera3d
# (4,4,12)->(0,0,0.5), DirectionalLight Euler ZYX
# (0,1,-PI/4); system queries primitives by
# GltfMaterialName, finds "Top", rotates its hue
# 100 deg/s from Hsla(0,0.9,0.7).
# humanoc form: 3x3 procedural primitive grid; top row
# is the queried "Top" material with hue gradient baked
# (rotation sequence frozen), swinging on custom bones
# (bob pose()/bind()); other rows static colours.
# Bevy Y-up -> bob Z-up (x,y,z)->(x,-z,y).
# BLOCKED: asset + name query (Top set authored), live
# hue rotation (gradient baked, no material-anim surface).
# Regenerate: (cd examples/gltf_query_gltf_primitives && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/gltf_query_gltf_primitives/gltf_query_gltf_primitives.humanoc \
#     --out build/examples/gltf_query_gltf_primitives --fast --size 854x480 \
#     --frames 150 --fps 30 --render gltf_query_gltf_primitives.gif
|}

let () =
  let parts = ref [] in
  (* rows: z = 2.2 (Top), 1.1, 0.0 ; cols x = -1.6, 0, 1.6 *)
  for row = 0 to 2 do
    for col = 0 to 2 do
      let x = -1.6 +. 1.6 *. float col in
      let z = 2.2 -. 1.1 *. float row in
      let name = Printf.sprintf "prim_r%d_c%d" row col in
      (match (row + col) mod 3 with
       | 0 ->
           Glb.write_box (path (name ^ ".glb")) (x, 0., z)
             (0.78, 0.78, 0.78) (float (col * 15 - 15))
       | 1 -> write_segment (name ^ ".glb") (x, 0., z) (x, 0., z) 0.44
       | _ ->
           write_segment (name ^ ".glb")
             (x, 0., z -. 0.38) (x, 0., z +. 0.38) 0.30);
      let (mat, colour, bone) =
        if row = 0 then
          (* "Top": hue 0/120/240 of the 100 deg/s rotation *)
          let (r, g, b) = hsla_rgb (120. *. float col) in
          ("neon", Printf.sprintf "%.3f,%.3f,%.3f" r g b,
           Printf.sprintf "top_%d" col)
        else
          let palette =
            [| "0.55,0.58,0.62"; "0.72,0.55,0.25"; "0.40,0.62,0.55";
               "0.62,0.45,0.40"; "0.45,0.50,0.72"; "0.58,0.62,0.45" |]
          in
          ("matte", palette.((row - 1) * 3 + col), "root")
      in
      parts :=
        Printf.sprintf "part=%s:%s.glb:%s:%s:%s"
          name name mat colour bone :: !parts
    done
  done;
  Glb.write_box (path "floor.glb") (0., 0., -0.62) (5.2, 2.2, 0.12) 0.;
  let oc = open_out (path "gltf_query_gltf_primitives.humanoc") in
  output_string oc (String.sub header 1 (String.length header - 1));
  let line s = output_string oc (s ^ "\n") in
  List.iter line
    [ "schema=humanoc-project/1";
      "character_id=616";
      "topology=bevy-gltf-query-gltf-primitives/1";
      "params_hash=gltf_query_gltf_primitives";
      "height=1";
      "rig=custom";
      "ground=false";
      "background=0.12,0.12,0.14:0.5";
      "bone=root:-:0,0,-0.6:0,0,0.4";
      "bone=top_0:root:-1.6,0,1.7:-1.6,0,2.7";
      "bone=top_1:root:0,0,1.7:0,0,2.7";
      "bone=top_2:root:1.6,0,1.7:1.6,0,2.7";
      "clip=top";
      "clipdecl=top:5";
      "clippose=top:top_0:0,0,-28:0,0,28";
      "clippose=top:top_1:0,0,28:0,0,-28";
      "clippose=top:top_2:0,0,-28:0,0,28";
      "camera=3.0,-8.2,3.4:0,0,1.0:45";
      "light=sun:-0.55,0.65,-0.52:1,1,1:2.2";
      "light=area:0,-5,4.5:0,0,1:1,1,1:320:6,3.5";
      "part=floor:floor.glb:matte:0.32,0.34,0.38:root" ];
  List.iter line (List.rev !parts);
  close_out oc;
  print_endline "gltf_query_gltf_primitives: parts + humanoc written"
