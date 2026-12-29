(* Bevy examples/ecs/delayed_commands.rs semantic copy (MIT/Apache upstream).
   Clicking a BlinkySquare (2D grid upstream) queues
   delayed commands: ripples toggle squares after a delay
   proportional to distance. 5x5 grid, height/colour =
   ripple delay ring around the clicked centre;
   humanoc form: no-picture ECS example visualised as a 3D
   scene -- entity = box/sphere, component = colour/size,
   system = layout/bone-swing motion (rig=custom clip "ecs",
   cosine swing there-and-back over the 5 s video). Parts are
   GLB via tools/glb.ml (default, not OBJ); generated .glb are
   gitignored and regenerated on render. This gen.ml is the
   source of truth: it writes the .glb parts AND delayed_commands.humanoc.
   Run with cwd = this directory: ocaml gen.ml
   BLOCKED / approximation (registered, not faked):
   - Pointer picking / 2D sprites (excluded): 3D grid stands in;
   - real delayed command queue timing: baked as rings;
   - No live ECS runtime in the offline bob render: systems/queries/
   - observers are encoded as layout, colour and bone-swing motion
   - (entity=box/sphere, component=colour/size, system=motion),
   - not executed. Swing eases there-and-back over the 5 s video
   - instead of continuous per-frame updates. Text/console output
   - of the upstream example has no bob surface (no UI/text). *)
#use "../../tools/glb.ml";;

let dir = Filename.dirname Sys.argv.(0)
let pi = 4.0 *. atan 1.0

(* (label, shape, x, y, z, sx, sy, sz, r, g, b, motion, angle):
   motion 's' static on root, 'z' spin in place, 'x' nod,
   'o' orbit about the scene centre (carrier bone). *)
let entities =
  [ ("floor", "box", 0.000, 0.000, -0.060, 9.500, 9.500, 0.120, 0.300, 0.420, 0.340, 's', 0.0);
    ("square_0_0", "box", -2.500, -2.500, 0.575, 0.950, 0.950, 1.150, 0.950, 0.850, 0.200, 's', 0.0);
    ("square_1_0", "box", -1.250, -2.500, 0.575, 0.950, 0.950, 1.150, 0.950, 0.850, 0.200, 's', 0.0);
    ("square_2_0", "box", 0.000, -2.500, 0.575, 0.950, 0.950, 1.150, 0.950, 0.850, 0.200, 's', 0.0);
    ("square_3_0", "box", 1.250, -2.500, 0.575, 0.950, 0.950, 1.150, 0.950, 0.850, 0.200, 's', 0.0);
    ("square_4_0", "box", 2.500, -2.500, 0.575, 0.950, 0.950, 1.150, 0.950, 0.850, 0.200, 's', 0.0);
    ("square_0_1", "box", -2.500, -1.250, 0.575, 0.950, 0.950, 1.150, 0.950, 0.850, 0.200, 's', 0.0);
    ("square_1_1", "box", -1.250, -1.250, 0.375, 0.950, 0.950, 0.750, 0.950, 0.550, 0.150, 's', 0.0);
    ("square_2_1", "box", 0.000, -1.250, 0.375, 0.950, 0.950, 0.750, 0.950, 0.550, 0.150, 's', 0.0);
    ("square_3_1", "box", 1.250, -1.250, 0.375, 0.950, 0.950, 0.750, 0.950, 0.550, 0.150, 's', 0.0);
    ("square_4_1", "box", 2.500, -1.250, 0.575, 0.950, 0.950, 1.150, 0.950, 0.850, 0.200, 's', 0.0);
    ("square_0_2", "box", -2.500, 0.000, 0.575, 0.950, 0.950, 1.150, 0.950, 0.850, 0.200, 's', 0.0);
    ("square_1_2", "box", -1.250, 0.000, 0.375, 0.950, 0.950, 0.750, 0.950, 0.550, 0.150, 's', 0.0);
    ("square_2_2", "box", 0.000, 0.000, 0.175, 0.950, 0.950, 0.350, 0.860, 0.150, 0.150, 's', 0.0);
    ("square_3_2", "box", 1.250, 0.000, 0.375, 0.950, 0.950, 0.750, 0.950, 0.550, 0.150, 's', 0.0);
    ("square_4_2", "box", 2.500, 0.000, 0.575, 0.950, 0.950, 1.150, 0.950, 0.850, 0.200, 's', 0.0);
    ("square_0_3", "box", -2.500, 1.250, 0.575, 0.950, 0.950, 1.150, 0.950, 0.850, 0.200, 's', 0.0);
    ("square_1_3", "box", -1.250, 1.250, 0.375, 0.950, 0.950, 0.750, 0.950, 0.550, 0.150, 's', 0.0);
    ("square_2_3", "box", 0.000, 1.250, 0.375, 0.950, 0.950, 0.750, 0.950, 0.550, 0.150, 's', 0.0);
    ("square_3_3", "box", 1.250, 1.250, 0.375, 0.950, 0.950, 0.750, 0.950, 0.550, 0.150, 's', 0.0);
    ("square_4_3", "box", 2.500, 1.250, 0.575, 0.950, 0.950, 1.150, 0.950, 0.850, 0.200, 's', 0.0);
    ("square_0_4", "box", -2.500, 2.500, 0.575, 0.950, 0.950, 1.150, 0.950, 0.850, 0.200, 's', 0.0);
    ("square_1_4", "box", -1.250, 2.500, 0.575, 0.950, 0.950, 1.150, 0.950, 0.850, 0.200, 's', 0.0);
    ("square_2_4", "box", 0.000, 2.500, 0.575, 0.950, 0.950, 1.150, 0.950, 0.850, 0.200, 's', 0.0);
    ("square_3_4", "box", 1.250, 2.500, 0.575, 0.950, 0.950, 1.150, 0.950, 0.850, 0.200, 's', 0.0);
    ("square_4_4", "box", 2.500, 2.500, 0.575, 0.950, 0.950, 1.150, 0.950, 0.850, 0.200, 's', 0.0);
    ("click", "sphere", 0.000, 0.000, 1.500, 0.550, 0.550, 0.550, 0.920, 0.920, 0.900, 'x', 30.0) ]

let write_sphere file (cx, cy, cz) r =
  let rings = 14 and segs = 20 in
  let vertex i j =
    let t = pi *. float i /. float rings in
    let s = 2. *. pi *. float j /. float segs in
    let n = (sin t *. cos s, sin t *. sin s, cos t) in
    let (nx, ny, nz) = n in
    ((cx +. r *. nx, cy +. r *. ny, cz +. r *. nz), n) in
  let vertices =
    List.concat_map (fun i -> List.init segs (fun j -> vertex i j))
      (List.init (rings + 1) (fun i -> i)) in
  let idx i j = i * segs + (j mod segs) in
  let triangles =
    List.concat_map (fun i ->
      List.concat_map (fun j ->
        [ (idx i j, idx (i + 1) j, idx (i + 1) (j + 1));
          (idx i j, idx (i + 1) (j + 1), idx i (j + 1)) ])
        (List.init segs (fun j -> j)))
      (List.init rings (fun i -> i)) in
  Glb.write (Filename.concat dir file) vertices triangles

let f = Printf.sprintf "%.4g"

let () =
  let oc = open_out (Filename.concat dir "delayed_commands.humanoc") in
  let p fmt = Printf.fprintf oc fmt in
  p "# Bevy examples/ecs/delayed_commands.rs (MIT/Apache upstream),\n";
  p "# semantic copy visualised in 3D (see gen.ml header for\n";
  p "# semantics + blocked/approximation register). Generated\n";
  p "# by gen.ml; edit gen.ml, not this file.\n";
  p "# Run (480p, 5 s video):\n";
  p "#   ocaml tools/humanoc.ml render --project examples/ecs_delayed_commands/delayed_commands.humanoc \\\n";
  p "#     --out build/examples/ecs_delayed_commands --fast --size 854x480 \\\n";
  p "#     --frames 150 --fps 30 --render delayed_commands.gif\n";
  p "schema=humanoc-project/1\n";
  p "character_id=216\n";
  p "topology=bevy-ecs-delayed_commands/1\n";
  p "params_hash=ecs_delayed_commands\n";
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
  p "camera=0,-11.5,7.5:0,0,0.7:45\n";
  p "light=point:4,-4,8:1,1,1:2600:0\n";
  p "light=area:-3,-6,5:0,0,0:1,1,1:150:5,3\n";
  List.iter (fun (label, shape, x, y, z, sx, sy, sz, r, g, b, motion, _) ->
    let file = label ^ ".glb" in
    if shape = "sphere" then write_sphere file (x, y, z) (sx /. 2.)
    else Glb.write_box (Filename.concat dir file) (x, y, z) (sx, sy, sz) 0.;
    let bone = if motion = 's' then "root" else "b_" ^ label in
    p "part=%s:%s:matte:%s,%s,%s:%s\n" label file (f r) (f g) (f b) bone)
    entities;
  close_out oc;
  Printf.printf "ecs_delayed_commands: %d parts\n" (List.length entities)
