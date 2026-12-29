(* Generator for examples/transparency_3d: Bevy
   examples/3d/transparency_3d.rs semantic copy
   (MIT/Apache-2.0 bevy). Upstream scene: opaque 6x6 plane
   srgb(0.3,0.5,0.3); r=0.5 sphere srgba(0.2,0.7,0.1,alpha)
   AlphaMode::Mask(0.5) at (1,0.5,-1.5); same sphere unlit
   Mask(0.1) at (-1,0.5,-1.5); unit cube srgba(0.5,0.5,1,
   alpha) AlphaMode::Blend (implicit via colour conversion)
   at (0,0.5,0); unit cube srgba(0.5,1,0.5,alpha)
   AlphaMode::AlphaToCoverage at (-1.5,0.5,0); opaque r=0.5
   sphere srgb(0.7,0.2,0.1) at (0,0.5,-1.5). PointLight
   (shadows on) at (4,8,4), camera (-2,3,5) looking at the
   origin. An Update system fades every material's alpha as
   sin(t)/2+0.5: Opaque ignores it, Mask pops at its
   threshold, Blend fades smoothly, AlphaToCoverage steps
   with MSAA sample count.
   Bevy Y-up (x,y,z) -> humanoc Z-up (x,-z,y): plane z=0,
   mask spheres (1,1.5,0.5) / (-1,1.5,0.5), blend cube
   (0,0,0.5), coverage cube (-1.5,0,0.5), opaque sphere
   (0,1.5,0.5), light (4,-4,8), camera (-2,-5,3).
   Static frame baked at alpha = 0.65 (mid-fade): both Mask
   spheres are above threshold, hence fully opaque upstream.
   Blocked / approximated (static rig=none project):
   - ALPHA BLOCKED: bob project form is preset+colour only,
     no alpha surface (bob mat alpha= exists but pipe_writer
     / .humanoc cannot express it), so true Mask/Blend/
     AlphaToCoverage compositing is blocked, not faked.
     Blend cube -> glass preset tinted its base colour
     (real see-through, but refraction instead of alpha
     compositing); AlphaToCoverage cube -> paler glass
     (stepped MSAA coverage not reproduced, no dither);
     Mask spheres -> plastic (lit) / neon (unlit) at full
     base colour, exact for the baked alpha above both
     thresholds; the pop-in below threshold is not shown.
   - fade_transparency animation: static project, one
     alpha baked; no per-frame material mutation surface.
   - PointLight default intensity -> bob watts tuned for
     this scale; default ambient -> weak frontal area.
     Transparency not affecting shadows upstream is moot
     here (glass casts bob path-traced shadow).
   Run: (cd examples/transparency_3d && ocaml gen.ml)
   Parts are GLB via tools/glb.ml (AGENTS.md default). *)
#use "../../tools/glb.ml";;

let pi = acos (-1.)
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

let sphere (cx, cy, cz) r segs rings =
  let verts = ref [] in
  for j = 0 to rings do
    let phi = pi *. float_of_int j /. float_of_int rings in
    for i = 0 to segs - 1 do
      let th = 2. *. pi *. float_of_int i /. float_of_int segs in
      verts :=
        ( cx +. (r *. sin phi *. cos th),
          cy +. (r *. sin phi *. sin th),
          cz +. (r *. cos phi) )
        :: !verts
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

let () =
  let dir = Filename.dirname Sys.argv.(0) in
  let write name m = write_mesh (dir ^ "/" ^ name) m in
  let one name solid =
    let m = new_mesh () in
    add_solid m solid;
    write name m
  in
  (* bevy (x,y,z) -> humanoc (x,-z,y) *)
  one "plane.glb" (box (0., 0., -0.025) (6., 6., 0.05));
  one "sphere_mask.glb" (sphere (1., 1.5, 0.5) 0.5 48 32);
  one "sphere_mask_unlit.glb" (sphere (-1., 1.5, 0.5) 0.5 48 32);
  one "cube_blend.glb" (box (0., 0., 0.5) (1., 1., 1.));
  one "cube_coverage.glb" (box (-1.5, 0., 0.5) (1., 1., 1.));
  one "sphere_opaque.glb" (sphere (0., 1.5, 0.5) 0.5 48 32);
  let oc = open_out (dir ^ "/transparency_3d.humanoc") in
  output_string oc
    "# Bevy examples/3d/transparency_3d.rs semantic copy\n\
     # (MIT/Apache-2.0 bevy): opaque 6x6 plane srgb(0.3,0.5,0.3);\n\
     # r=0.5 sphere srgba(0.2,0.7,0.1,a) Mask(0.5) at bevy\n\
     # (1,0.5,-1.5), same unlit Mask(0.1) at (-1,0.5,-1.5);\n\
     # unit cube srgba(0.5,0.5,1,a) Blend at (0,0.5,0); unit\n\
     # cube srgba(0.5,1,0.5,a) AlphaToCoverage at (-1.5,0.5,0);\n\
     # opaque sphere srgb(0.7,0.2,0.1) at (0,0.5,-1.5);\n\
     # PointLight shadows at (4,8,4), camera (-2,3,5)->origin;\n\
     # alpha fades sin(t)/2+0.5 on all materials. Bevy Y-up ->\n\
     # humanoc Z-up (x,-z,y). Static frame baked at alpha=0.65\n\
     # (both Mask spheres above threshold, fully opaque).\n\
     # Approximations / blocked:\n\
     # - ALPHA BLOCKED: no alpha surface in bob project form\n\
     #   (preset+colour only); Mask/Blend/AlphaToCoverage\n\
     #   compositing not reproduced. Blend cube -> glass tinted\n\
     #   base colour (real see-through, refraction not alpha\n\
     #   blend); coverage cube -> paler glass (no MSAA-stepped\n\
     #   coverage/dither); Mask spheres -> plastic/neon full\n\
     #   colour (exact above threshold; pop-in not shown).\n\
     # - fade animation: static project, one alpha baked.\n\
     # - PointLight intensity -> bob watts; ambient -> weak\n\
     #   frontal area. Glass casts bob shadow (upstream alpha\n\
     #   does not affect shadows).\n\
     # Regenerate: (cd examples/transparency_3d && ocaml gen.ml)\n\
     # Run (480p, 5 s video):\n\
     #   ocaml tools/humanoc.ml render --project examples/transparency_3d/transparency_3d.humanoc \\\n\
     #     --out build/examples/transparency_3d --fast --size 854x480 \\\n\
     #     --frames 150 --fps 30 --render transparency_3d.gif\n\
     schema=humanoc-project/1\n\
     character_id=15\n\
     topology=bevy-transparency-3d/1\n\
     params_hash=transparency_3d\n\
     rig=none\n\
     camera=-2,-5,3:0,0,0:45\n\
     light=point:4,-4,8:1,1,1:1200:0\n\
     light=area:0,-7,5:0,0,0.5:1,1,1:220:10,5\n\
     part=plane:plane.glb:matte:0.3,0.5,0.3\n\
     part=sphere_mask:sphere_mask.glb:plastic:0.2,0.7,0.1\n\
     part=sphere_mask_unlit:sphere_mask_unlit.glb:neon:0.2,0.7,0.1\n\
     part=cube_blend:cube_blend.glb:glass:0.5,0.5,1\n\
     part=cube_coverage:cube_coverage.glb:glass:0.65,1,0.65\n\
     part=sphere_opaque:sphere_opaque.glb:plastic:0.7,0.2,0.1\n";
  close_out oc;
  Printf.printf "transparency_3d: plane + 3 spheres + 2 cubes + .humanoc written\n"
