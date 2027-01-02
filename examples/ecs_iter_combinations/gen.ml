(* Bevy examples/ecs/iter_combinations.rs semantic copy (MIT/Apache upstream).
   N-body gravity: iter_combinations pairs every body with
   every other (Mass/Acceleration/LastPos), integrate on
   FixedUpdate, camera looks at the Star. Star centre,
   humanoc form: no-picture ECS example visualised as a 3D
   scene -- entity = box/sphere, component = colour/size,
   system = layout/bone-swing motion (rig=custom clip "ecs",
   cosine swing there-and-back over the 5 s video). Parts are
   GLB via hb_geometry (tools/hb_geometry.ml -> hb_cli
   geometry cuboid/sphere-uv; default GLB, not OBJ);
   generated .glb are
   gitignored and regenerated on render. This gen.ml is the
   source of truth: it writes the .glb parts AND iter_combinations.humanoc.
   Run with cwd = this directory: ocaml gen.ml
   BLOCKED / approximation (registered, not faked):
   - Pairwise force integration: pair links + orbit only;
   - camera look_at_star: fixed camera;
   - No live ECS runtime in the offline bob render: systems/queries/
   - observers are encoded as layout, colour and bone-swing motion
   - (entity=box/sphere, component=colour/size, system=motion),
   - not executed. Swing eases there-and-back over the 5 s video
   - instead of continuous per-frame updates. Text/console output
   - of the upstream example has no bob surface (no UI/text). *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;

let dir = Filename.dirname Sys.argv.(0)

(* (label, shape, x, y, z, sx, sy, sz, r, g, b, motion, angle):
   motion 's' static on root, 'z' spin in place, 'x' nod,
   'o' orbit about the scene centre (carrier bone). *)
let entities =
  [ ("floor", "box", 0.000, -0.425, -0.060, 7.850, 8.700, 0.120, 0.300, 0.420, 0.340, 's', 0.0);
    ("star", "sphere", 0.000, 0.000, 1.100, 1.400, 1.400, 1.400, 0.950, 0.850, 0.200, 'z', 30.0);
    ("pair_link_a", "box", 0.000, 0.000, 0.550, 5.400, 0.160, 0.160, 0.200, 0.800, 0.850, 's', 0.0);
    ("pair_link_b", "box", 0.000, 0.000, 0.550, 0.160, 5.400, 0.160, 0.200, 0.800, 0.850, 's', 0.0);
    ("body_0", "sphere", 2.900, 0.000, 0.750, 0.650, 0.650, 0.650, 0.250, 0.450, 0.950, 'o', 45.0);
    ("body_1", "sphere", 2.051, 2.051, 0.750, 0.650, 0.650, 0.650, 0.200, 0.750, 0.300, 'o', 45.0);
    ("body_2", "sphere", 0.000, 2.900, 0.750, 0.650, 0.650, 0.650, 0.950, 0.550, 0.150, 'o', 45.0);
    ("body_3", "sphere", -2.051, 2.051, 0.750, 0.650, 0.650, 0.650, 0.950, 0.450, 0.700, 'o', 45.0);
    ("body_4", "sphere", -2.900, 0.000, 0.750, 0.650, 0.650, 0.650, 0.250, 0.450, 0.950, 'o', 45.0);
    ("body_5", "sphere", -2.051, -2.051, 0.750, 0.650, 0.650, 0.650, 0.200, 0.750, 0.300, 'o', 45.0);
    ("body_6", "sphere", -0.000, -2.900, 0.750, 0.650, 0.650, 0.650, 0.950, 0.550, 0.150, 'o', 45.0);
    ("body_7", "sphere", 2.051, -2.051, 0.750, 0.650, 0.650, 0.650, 0.950, 0.450, 0.700, 'o', 45.0) ]

let f = Printf.sprintf "%.4g"

let () =
  let oc = open_out (Filename.concat dir "iter_combinations.humanoc") in
  let p fmt = Printf.fprintf oc fmt in
  p "# Bevy examples/ecs/iter_combinations.rs (MIT/Apache upstream),\n";
  p "# semantic copy visualised in 3D (see gen.ml header for\n";
  p "# semantics + blocked/approximation register). Generated\n";
  p "# by gen.ml; edit gen.ml, not this file.\n";
  p "# Run (480p, 5 s video):\n";
  p "#   ocaml tools/humanoc.ml render --project examples/ecs_iter_combinations/iter_combinations.humanoc \\\n";
  p "#     --out build/examples/ecs_iter_combinations --fast --size 854x480 \\\n";
  p "#     --frames 150 --fps 30 --render iter_combinations.gif\n";
  p "schema=humanoc-project/1\n";
  p "character_id=228\n";
  p "topology=bevy-ecs-iter_combinations/1\n";
  p "params_hash=ecs_iter_combinations\n";
  p "height=1\nrig=custom\nground=false\n";
  p "bone=root:-:0,0,0:0,0,1\n";
  List.iter (fun (label, _, x, y, z, _, _, _, _, _, _, motion, ang) ->
    match motion with
    | 'z' | 'x' ->
        p "bone=b_%s:root:%s,%s,%s:%s,%s,%s\n" label (f x) (f y)
          (f (z -. 0.5)) (f x) (f y) (f (z +. 0.5));
        ignore ang
    | 'o' -> p "bone=b_%s:root:0,0,0:0,0,1\n" label
    | _ -> ()) entities;
  p "clip=ecs\nclipdecl=ecs:5\n";
  List.iter (fun (label, _, _, _, _, _, _, _, _, _, _, motion, ang) ->
    match motion with
    | 'z' | 'o' ->
        p "clippose=ecs:b_%s:0,0,%s:0,0,%s\n" label (f (-.ang)) (f ang)
    | 'x' ->
        p "clippose=ecs:b_%s:%s,0,0:%s,0,0\n" label (f (-.ang)) (f ang)
    | _ -> ()) entities;
  p "camera=0,-10.002,6.537:0,-0.65,0.926:45\n";
  p "light=point:4,-4,8:1,1,1:2600:0\n";
  p "light=area:-3,-6,5:0,0,0:1,1,1:150:5,3\n";
  List.iter (fun (label, shape, x, y, z, sx, sy, sz, r, g, b, motion, _) ->
    let file = label ^ ".glb" in
    if shape = "sphere" then
      Hb_geometry.sphere_scene (Filename.concat dir file)
        (x, y, z) (sx /. 2.) 20 14
    else
      Hb_geometry.box_scene (Filename.concat dir file)
        (x, y, z) (sx, sy, sz) 0.;
    let bone = if motion = 's' then "root" else "b_" ^ label in
    p "part=%s:%s:matte:%s,%s,%s:%s\n" label file (f r) (f g) (f b) bone)
    entities;
  (* Similarity redo (line3 ecs B): stroke caption naming the
     mechanism + count, breaking the unlabeled-block-array
     composition cap (docs/SIMILARITY.md ecs caliber); floor
     shrunk to subject bbox + caption strip, camera pulled in
     so the subject fills the frame width. *)
  Stroke_scene.text "label" (-2.295, -4.405, 0.140) (0.300, 0., 0.)
    (0., 0., 0.480) 0.032 "8 BODY PAIRS";
  for i = 1 to Stroke_scene.count () do
    p "part=label_%d:label_%d.glb:matte:0.95,0.95,0.95:root\n" i i
  done;
  close_out oc;
  Printf.printf "ecs_iter_combinations: %d parts\n" (List.length entities)
