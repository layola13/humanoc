(* Generator for examples/sheen_subsurface: wiring proof for the
   project mat= sheen= / subsurface= / sss_radius= keys (bob
   mat(sheen=, subsurface=, sss_radius=), spec @materials).
   Three r=0.55 spheres on a backdrop: velvet (fabric preset,
   roughness 0.92, sheen 1), wax (plain, roughness 0.55,
   subsurface 0.95, sss_radius 0.06 m) and its plain twin as
   control (same colour/roughness, no subsurface). A back point
   light makes the wax scatter glow against the control.
   Probed bob 1.3.3 facts registered in the .humanoc header:
   sheen is a single scalar (no sheen-roughness/colour channel),
   subsurface amount alone is pixel-inert (plain parts need
   sss_radius; presets ignore the amount override).
   Parts are GLB (AGENTS.md default), written via tools/glb.ml;
   run with cwd = this directory:
     (cd examples/sheen_subsurface && ocaml gen.ml) *)
#use "../../tools/glb.ml";;

let pi = acos (-1.)

type vec = float * float * float

let sub (a, b, c) (d, e, f) : vec = (a -. d, b -. e, c -. f)

let cross (a, b, c) (d, e, f) : vec =
  ((b *. f) -. (c *. e), (c *. d) -. (a *. f), (a *. e) -. (b *. d))

(* Write a triangulated mesh with per-vertex averaged normals. *)
let write_mesh path verts faces =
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
    faces;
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
  Glb.write path vertices faces

(* UV sphere centred (cx, 0, cz), radius r. *)
let sphere cx cz r segs rings =
  let verts = ref [] in
  for j = 0 to rings do
    let phi = pi *. float_of_int j /. float_of_int rings in
    for i = 0 to segs - 1 do
      let th = 2. *. pi *. float_of_int i /. float_of_int segs in
      let nx = sin phi *. cos th and ny = sin phi *. sin th in
      let nz = cos phi in
      verts := (cx +. (r *. nx), r *. ny, cz +. (r *. nz)) :: !verts
    done
  done;
  let verts = Array.of_list (List.rev !verts) in
  let idx i j = (j * segs) + (i mod segs) in
  let faces = ref [] in
  for j = 0 to rings - 1 do
    for i = 0 to segs - 1 do
      let a = idx i j and b = idx i (j + 1) in
      let c = idx (i + 1) (j + 1) and d = idx (i + 1) j in
      faces := (a, b, c) :: (a, c, d) :: !faces
    done
  done;
  (verts, List.rev !faces)

(* Backdrop: thin closed box (watertight) at y=2.2 facing -Y. *)
let backdrop () =
  let verts =
    [|
      (-4., 2.2, -1.); (4., 2.2, -1.); (4., 2.2, 3.); (-4., 2.2, 3.);
      (-4., 2.4, -1.); (4., 2.4, -1.); (4., 2.4, 3.); (-4., 2.4, 3.);
    |]
  in
  ( verts,
    [
      (0, 1, 2); (0, 2, 3); (4, 6, 5); (4, 7, 6); (0, 5, 1); (0, 4, 5);
      (3, 6, 7); (3, 2, 6); (0, 7, 4); (0, 3, 7); (1, 6, 2); (1, 5, 6);
    ] )

let project =
  "# sheen/subsurface wiring proof (line 7): project mat= keys\n\
   # sheen= / subsurface= / sss_radius= -> bob mat(sheen=,\n\
   # subsurface=, sss_radius=) via snapshot + pipe_writer.\n\
   # velvet: fabric preset, roughness 0.92, sheen 1 (grazing\n\
   # velvet lobe). wax: plain, roughness 0.55, subsurface 0.95,\n\
   # sss_radius 0.06 m. control: wax twin without subsurface.\n\
   # Back point light makes the wax scatter against control.\n\
   # Blocked / probed (bob 1.3.3, registered not faked):\n\
   # - sheen is one scalar: no sheen-roughness/colour channel\n\
   #   (sheen_roughness= is an unknown keyword, loud error);\n\
   #   bevy/KHR sheen colour+roughness lower to strength only.\n\
   # - subsurface amount alone is pixel-inert: plain parts need\n\
   #   sss_radius, presets (skin/ceramic/marble/leaf) ignore the\n\
   #   amount override (0 vs 1 pixel-equal, probed). sss_color=\n\
   #   and the (r,g,b) radius triple are not project keys yet.\n\
   # Regenerate: (cd examples/sheen_subsurface && ocaml gen.ml)\n\
   # Run (480p, 5 s video):\n\
   #   ocaml tools/humanoc.ml render --project examples/sheen_subsurface/sheen_subsurface.humanoc \\\n\
   #     --out build/examples/sheen_subsurface --fast --size 854x480 \\\n\
   #     --frames 150 --fps 30 --render sheen_subsurface.gif\n\
   schema=humanoc-project/1\n\
   character_id=71\n\
   topology=sheen-subsurface/1\n\
   params_hash=sheen_subsurface\n\
   rig=none\n\
   camera=0,-3.6,1:0,0,0.55:38\n\
   light=area:-2,-2.5,2.5:0,0,0.55:1,0.98,0.94:120:1.5,1.5\n\
   light=point:0,1.6,1.4:1,0.85,0.7:25:0\n\
   light=area:2.5,-2,1.5:0,0,0.55:0.9,0.93,1:40:1.2,1.2\n\
   part=backdrop:backdrop.glb:matte:0.32,0.34,0.4\n\
   part=velvet:velvet.glb:fabric:0.72,0.22,0.28\n\
   part=wax:wax.glb::0.88,0.58,0.46\n\
   part=control:control.glb::0.88,0.58,0.46\n\
   mat=velvet;roughness=0.92;sheen=1\n\
   mat=wax;roughness=0.55;subsurface=0.95;sss_radius=0.06\n\
   mat=control;roughness=0.55\n"

let () =
  let dir = Filename.dirname Sys.argv.(0) in
  let write name cx =
    let verts, faces = sphere cx 0.55 0.55 64 40 in
    write_mesh (dir ^ "/" ^ name) verts faces
  in
  write "velvet.glb" (-1.3);
  write "wax.glb" 0.;
  write "control.glb" 1.3;
  let verts, faces = backdrop () in
  write_mesh (dir ^ "/backdrop.glb") verts faces;
  let oc = open_out (dir ^ "/sheen_subsurface.humanoc") in
  output_string oc project;
  close_out oc;
  Printf.printf
    "sheen_subsurface: 3 spheres + backdrop + sheen_subsurface.humanoc written\n"
