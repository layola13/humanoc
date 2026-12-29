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
   icon texture not copied (plain white cube); spin
   animation + status text + radio UI blocked/excluded,
   t=0 snapshot (large cube axis-aligned); dark backdrop
   sphere approximates the default clear colour.
   Run: (cd examples/occlusion_culling && ocaml gen.ml)
   Parts are GLB via tools/glb.ml (AGENTS.md default). *)
#use "../../tools/glb.ml";;

type vec = float * float * float
let sub (a, b, c) (d, e, f) : vec = (a -. d, b -. e, c -. f)
let cross (a, b, c) (d, e, f) : vec =
  ((b *. f) -. (c *. e), (c *. d) -. (a *. f), (a *. e) -. (b *. d))

type mesh = { mutable verts : vec list; mutable faces : (int * int * int) list }
let new_mesh () = { verts = []; faces = [] }
let add_solid m (verts, faces) =
  let base = List.length m.verts in
  m.verts <- m.verts @ verts;
  m.faces <-
    m.faces @ List.map (fun (a, b, c) -> (a + base, b + base, c + base)) faces

let box (cx, cy, cz) (sx, sy, sz) =
  let x0 = cx -. sx /. 2. and x1 = cx +. sx /. 2. in
  let y0 = cy -. sy /. 2. and y1 = cy +. sy /. 2. in
  let z0 = cz -. sz /. 2. and z1 = cz +. sz /. 2. in
  ( [ (x0, y0, z0); (x1, y0, z0); (x1, y1, z0); (x0, y1, z0);
      (x0, y0, z1); (x1, y0, z1); (x1, y1, z1); (x0, y1, z1) ],
    [ (0, 2, 1); (0, 3, 2); (4, 5, 6); (4, 6, 7); (0, 1, 5); (0, 5, 4);
      (2, 3, 7); (2, 7, 6); (0, 4, 7); (0, 7, 3); (1, 2, 6); (1, 6, 5) ] )

(* ico-sphere vertices (Bevy Sphere::ico), subdiv 2 *)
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

let write_mesh path m =
  let verts = Array.of_list m.verts in
  let nv = Array.length verts in
  let normals = Array.make nv (0., 0., 0.) in
  List.iter
    (fun (a, b, c) ->
      let n = cross (sub verts.(b) verts.(a)) (sub verts.(c) verts.(a)) in
      List.iter
        (fun i ->
          let x, y, z = normals.(i) in
          let nx, ny, nz = n in
          normals.(i) <- (x +. nx, y +. ny, z +. nz))
        [ a; b; c ])
    m.faces;
  let vertices =
    Array.to_list
      (Array.mapi
         (fun i p ->
           let x, y, z = normals.(i) in
           let l = sqrt ((x *. x) +. (y *. y) +. (z *. z)) in
           let l = if l < 1e-12 then 1. else l in
           (p, (x /. l, y /. l, z /. l)))
         verts)
  in
  Glb.write path vertices m.faces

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
# radius/size/colour); icon texture not copied (plain
# white); spin + status text + UI blocked/excluded,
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
camera=0,-9,0:0,0,0:45
light=sun:-0.4,0.3,-0.85:1,1,1:3
light=area:0,-8,4:0,0,0:1,0.98,0.95:350:10,6
|}

let () =
  let dir = Filename.dirname Sys.argv.(0) in
  let parts = ref [] in
  let emit name preset colour solid =
    let m = new_mesh () in
    add_solid m solid;
    write_mesh (dir ^ "/" ^ name ^ ".glb") m;
    parts := Printf.sprintf "part=%s:%s.glb:%s:%s\n" name name preset colour
             :: !parts
  in
  emit "large_cube" "plastic" "1,1,1" (box (0., 0., 0.) (2., 2., 2.));
  let vs = ico_verts 3. in
  Array.iteri
    (fun i (x, y, z) ->
       emit (Printf.sprintf "cube_%03d" i) "plastic" "0.75,0.75,0.75"
         (box (x, -.z, y) (0.1, 0.1, 0.1)))
    vs;
  (* backdrop: big box shell approximated by inverted-scale
     sphere substitute -- plain large sphere, matte dark *)
  let pi = acos (-1.) in
  let sphere (cx, cy, cz) r segs rings =
    let verts = ref [] in
    for j = 0 to rings do
      let phi = pi *. float_of_int j /. float_of_int rings in
      for i = 0 to segs - 1 do
        let th = 2. *. pi *. float_of_int i /. float_of_int segs in
        verts := (cx +. (r *. sin phi *. cos th),
                  cy +. (r *. sin phi *. sin th),
                  cz +. (r *. cos phi)) :: !verts
      done
    done;
    let idx i j = (j * segs) + (i mod segs) in
    let faces = ref [] in
    for j = 0 to rings - 1 do
      for i = 0 to segs - 1 do
        let a = idx i j and b = idx i (j + 1) in
        let c = idx (i + 1) (j + 1) and d = idx (i + 1) j in
        faces := (a, b, c) :: (a, c, d) :: !faces
      done
    done;
    (List.rev !verts, List.rev !faces)
  in
  emit "backdrop" "matte" "0.16,0.17,0.2" (sphere (0., 0., 0.) 25. 40 28);
  let oc = open_out (dir ^ "/occlusion_culling.humanoc") in
  output_string oc (String.sub header 1 (String.length header - 1));
  List.iter (output_string oc) (List.rev !parts);
  close_out oc;
  Printf.printf "occlusion_culling: %d parts (%d small cubes) + .humanoc written\n"
    (List.length !parts) (Array.length vs)
