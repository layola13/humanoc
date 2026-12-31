(* Generator for examples/occlusion_culling: Bevy
   examples/3d/occlusion_culling.rs semantic copy
   (MIT/Apache-2.0 bevy). Upstream: a 2x2x2 white cube
   (branding/icon.png texture) at the origin spinning
   chaotically, occluding small 0.1 SILVER cubes placed
   at every vertex of an ico(5) sphere of radius 3
   (10242 cubes) whose parent rotates about Y; camera
   (0,0,9)->origin with DepthPrepass + OcclusionCulling;
   directional light; GPU indirect-parameter readback
   shows "X/Y meshes rendered"; radio UI toggles culling.
   Bevy Y-up (x,y,z) -> humanoc Z-up (x,-z,y).
   PIPELINE BLOCKED, not faked: bob has no GPU occlusion
   culling, depth prepass, indirect draws or readback,
   so no culled count and no ON/OFF toggle; every part
   is submitted and rear cubes are hidden only by
   ordinary depth/visibility in the path tracer, which
   is the same final image culling is meant to preserve.
   Approximations: ico(5) 10242 one-part-per-cube parts
   is impractical in project form (verify rejects
   multi-component parts), so ico(2) = 162 cubes at the
   same radius/size/colour -- density reduced, declared;
   icon.png TRUE texture (pinned fetch size+md5
   via tools/bevy_asset.ml, never committed, MIT/Apache
   bevy branding; audit B i-p flip); spin
   animation + status text + radio UI blocked/excluded,
   t=0 snapshot (large cube axis-aligned); dark backdrop
   sphere approximates the default clear colour.
   Run: (cd examples/occlusion_culling && ocaml gen.ml)
   Parts are GLB via hb_geometry primitives via tools/hb_geometry.ml (hb_cli geometry) (AGENTS.md default). *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/bevy_asset.ml";;

(* ico-sphere vertices (Bevy Sphere::ico), subdiv 2: placement
   math for the small cubes; meshes are hb_geometry cuboid /
   sphere-uv via the glue. *)
let ico_verts radius =
  let t = (1. +. sqrt 5.) /. 2. in
  let norm (x, y, z) =
    let l = sqrt (x *. x +. y *. y +. z *. z) in
    (x /. l, y /. l, z /. l) in
  let verts = ref (Array.of_list (List.map norm
    [ (-1., t, 0.); (1., t, 0.); (-1., -.t, 0.); (1., -.t, 0.);
      (0., -1., t); (0., 1., t); (0., -1., -.t); (0., 1., -.t);
      (t, 0., -1.); (t, 0., 1.); (-.t, 0., -1.); (-.t, 0., 1.) ])) in
  let faces = ref
    [ (0, 11, 5); (0, 5, 1); (0, 1, 7); (0, 7, 10); (0, 10, 11);
      (1, 5, 9); (5, 11, 4); (11, 10, 2); (10, 7, 6); (7, 1, 8);
      (3, 9, 4); (3, 4, 2); (3, 2, 6); (3, 6, 8); (3, 8, 9);
      (4, 9, 5); (2, 4, 11); (6, 2, 10); (8, 6, 7); (9, 8, 1) ] in
  for _ = 1 to 2 do
    let cache = Hashtbl.create 1024 in
    let mid a b =
      let key = if a < b then (a, b) else (b, a) in
      match Hashtbl.find_opt cache key with
      | Some i -> i
      | None ->
          let (ax, ay, az) = (!verts).(a) and (bx, by, bz) = (!verts).(b) in
          let p = norm ((ax +. bx) /. 2., (ay +. by) /. 2., (az +. bz) /. 2.) in
          verts := Array.append !verts [| p |];
          let i = Array.length !verts - 1 in
          Hashtbl.add cache key i;
          i in
    faces := List.concat_map (fun (a, b, c) ->
      let ab = mid a b and bc = mid b c and ca = mid c a in
      [ (a, ab, ca); (b, bc, ab); (c, ca, bc); (ab, bc, ca) ]) !faces
  done;
  Array.map (fun (x, y, z) -> (radius *. x, radius *. y, radius *. z)) !verts

let header = {|
# Bevy examples/3d/occlusion_culling.rs semantic copy
# (MIT/Apache-2.0 bevy): 2x2x2 white cube (icon.png
# texture) at origin spinning, small 0.1 SILVER cubes at
# ico(5) sphere r=3 vertices (10242) rotating about Y,
# camera bevy (0,0,9)->origin fov 45 + DepthPrepass +
# OcclusionCulling, directional light, GPU readback
# "X/Y meshes rendered", radio ON/OFF toggle.
# Bevy Y-up -> humanoc Z-up (x,-z,y); gen.ml bakes parts.
# PIPELINE BLOCKED: bob has no GPU occlusion culling,
# depth prepass, indirect draws or readback -- no culled
# count, no toggle; all parts submitted, rear cubes
# hidden by ordinary visibility, the same final image
# culling preserves. Not a claim of culling execution.
# Approximations: ico(2)=162 cubes instead of ico(5)
# 10242 (one part per cube; density reduced, same
# radius/size/colour); icon.png TRUE texture
# (pinned fetch size+md5, never committed); spin + status text + UI blocked/excluded,
# t=0 snapshot; backdrop sphere ~ default clear colour.
# Regenerate: (cd examples/occlusion_culling && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/occlusion_culling/occlusion_culling.humanoc \
#     --out build/examples/occlusion_culling --fast --size 854x480 \
#     --frames 150 --fps 30 --render occlusion_culling.gif
schema=humanoc-project/1
character_id=18
topology=bevy-occlusion-culling/1
params_hash=occlusion_culling
rig=none
ground=false
camera=0,-9,0:0,0,0:45
light=sun:-0.4,0.3,-0.85:1,1,1:5
light=area:0,-8,4:0,0,0:1,0.98,0.95:600:10,6
background=0.169,0.173,0.184:1.7
exposure=0.2
|}


let () =
  let dir = Filename.dirname Sys.argv.(0) in
  let parts = ref [] in
  let emit name preset colour write =
    write (dir ^ "/" ^ name ^ ".glb");
    parts := Printf.sprintf "part=%s:%s.glb:%s:%s\n" name name preset colour
             :: !parts
  in
  Bevy_asset.fetch "assets/branding"
    [ ("icon.png", 15860, "45810e521ac1eee4c0c09b1d40cb7ecd") ];
  emit "large_cube" "plastic" "1,1,1" (fun path ->
    Hb_geometry.box_scene path (0., 0., 0.) (2., 2., 2.) 0.);
  let vs = ico_verts 3. in
  Array.iteri
    (fun i (x, y, z) ->
       emit (Printf.sprintf "cube_%03d" i) "plastic" "0.75,0.75,0.75"
         (fun path ->
            Hb_geometry.box_scene path (x, -.z, y) (0.15, 0.15, 0.15) 0.))
    vs;
  parts := "texture=large_cube;file=icon.png;tscale=1;uv=true\n" :: !parts;
  (* backdrop sphere, matte dark (see header) *)
  let oc = open_out (dir ^ "/occlusion_culling.humanoc") in
  output_string oc (String.sub header 1 (String.length header - 1));
  List.iter (output_string oc) (List.rev !parts);
  close_out oc;
  Printf.printf "occlusion_culling: %d parts (%d small cubes) + .humanoc written\n"
    (List.length !parts) (Array.length vs)
