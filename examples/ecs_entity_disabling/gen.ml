(* Bevy examples/ecs/entity_disabling.rs semantic copy (MIT/Apache upstream).
   Disabled entities are hidden from queries/rendering
   without despawn: click disables (DisableOnClick),
   space re-enables; named entities listed incl. disabled
   via allow(disabled). Grey sunk cubes = disabled;
   humanoc form: no-picture ECS example visualised as a 3D
   scene -- entity = box/sphere, component = colour/size,
   system = layout/bone-swing motion (rig=custom clip "ecs",
   cosine swing there-and-back over the 5 s video). Parts are
   GLB via hb_geometry (tools/hb_geometry.ml -> hb_cli
   geometry cuboid/sphere-uv; default GLB, not OBJ);
   generated .glb are
   gitignored and regenerated on render. This gen.ml is the
   source of truth: it writes the .glb parts AND entity_disabling.humanoc.
   Run with cwd = this directory: ocaml gen.ml
   BLOCKED / approximation (registered, not faked):
   - 2D sprites/text list (excluded): 3D cubes stand in;
   - click/space input: no surface;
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
  [ ("floor", "box", 0.000, -1.100, -0.060, 8.600, 6.200, 0.120, 0.300, 0.420, 0.340, 's', 0.0);
    ("named_0", "box", -3.375, 0.400, 0.750, 1.000, 1.000, 1.000, 0.200, 0.750, 0.300, 'z', 45.0);
    ("named_1", "box", -2.025, 0.400, 0.300, 0.600, 0.600, 0.600, 0.450, 0.450, 0.480, 's', 45.0);
    ("named_2", "box", -0.675, 0.400, 0.750, 1.000, 1.000, 1.000, 0.200, 0.750, 0.300, 'z', 45.0);
    ("named_3", "box", 0.675, 0.400, 0.300, 0.600, 0.600, 0.600, 0.450, 0.450, 0.480, 's', 45.0);
    ("named_4", "box", 2.025, 0.400, 0.750, 1.000, 1.000, 1.000, 0.200, 0.750, 0.300, 'z', 45.0);
    ("named_5", "box", 3.375, 0.400, 0.300, 0.600, 0.600, 0.600, 0.450, 0.450, 0.480, 's', 45.0);
    ("reenable", "sphere", 0.000, -2.400, 0.800, 0.700, 0.700, 0.700, 0.200, 0.800, 0.850, 'x', 35.0) ]

let f = Printf.sprintf "%.4g"

let () =
  let oc = open_out (Filename.concat dir "entity_disabling.humanoc") in
  let p fmt = Printf.fprintf oc fmt in
  p "# Bevy examples/ecs/entity_disabling.rs (MIT/Apache upstream),\n";
  p "# semantic copy visualised in 3D (see gen.ml header for\n";
  p "# semantics + blocked/approximation register). Generated\n";
  p "# by gen.ml; edit gen.ml, not this file.\n";
  p "# Run (480p, 5 s video):\n";
  p "#   ocaml tools/humanoc.ml render --project examples/ecs_entity_disabling/entity_disabling.humanoc \\\n";
  p "#     --out build/examples/ecs_entity_disabling --fast --size 854x480 \\\n";
  p "#     --frames 150 --fps 30 --render entity_disabling.gif\n";
  p "schema=humanoc-project/1\n";
  p "character_id=219\n";
  p "topology=bevy-ecs-entity_disabling/1\n";
  p "params_hash=ecs_entity_disabling\n";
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
  p "camera=0,-8.6,5.6:0,-1,0.5:45\n";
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
  (* Detail review batch G (line7): stroke caption naming the
     enabled/disabled split (this example predated the caption
     standard and had no semantic label at all); floor extended
     front for the caption strip, camera pulled in. *)
  Stroke_scene.text "label" (-2.880, -3.750, 0.140) (0.300, 0., 0.)
    (0., 0., 0.480) 0.032 "ENABLED 3 OFF 3";
  for i = 1 to Stroke_scene.count () do
    p "part=label_%d:label_%d.glb:matte:0.95,0.95,0.95:root\n" i i
  done;
  close_out oc;
  Printf.printf "ecs_entity_disabling: %d parts\n" (List.length entities)
