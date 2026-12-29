(* Generator for examples/billboard: Bevy examples/3d/
   billboard.rs semantic copy (MIT/Apache-2.0 bevy). Upstream:
   18 BillboardMaterial 1x1 quads (9 per row, spacing 1.5,
   rows z=-2/+2, y=1) cycling 3 alpha-masked textures
   (branding/icon.png, branding/bevy_bird_dark.png,
   textures/rpg/chars/hat-guy/hat-guy.png nearest), always
   facing the auto-orbiting camera (0,5,12)->(0,1,0); 20x20
   green ground, 12x3x0.2 red-brown wall at y=1.5 splitting
   the rows, floating 3x0.2x2 blue slab at (1.5,4,5) casting
   the warm SpotLight (0,7,8)->(0,0,2), inner 0.4/outer 0.5,
   intensity 3e6, srgb(1,0.7,0.4) shadow across the middle
   billboards; DirectionalLight illuminance 1000 from
   (4,8,2). Bevy Y-up (x,y,z) -> humanoc Z-up (x,-z,y).
   Blocked / approximated (static rig=none project, preset+
   colour only, no textures / custom material / UI):
   - BillboardMaterial camera-facing + lock_y / alpha-mask /
     blend / unlit / receive-shadows toggles: no project form;
     quads are fixed facing the fixed camera (the t=0 frame),
     auto-orbit and radio UI excluded.
   - The 3 PNG textures: texture blocked; each quad is a pale
     card with a raised emblem cycling disc (icon) / diamond
     (bird) / hat+head (hat-guy) in the same x%3 order.
   - SpotLight cone: no spot form; warm point light at the
     spot position, slab shadow falls from it; cone angles
     blocked. Directional 1000 -> calibrated bob sun.
   Run: (cd examples/billboard && ocaml gen.ml)
   Parts are GLB via tools/glb.ml (AGENTS.md default). *)
#use "../../tools/glb.ml";;

let pi = acos (-1.)
type vec = float * float * float
let sub (a, b, c) (d, e, f) : vec = (a -. d, b -. e, c -. f)
let cross (a, b, c) (d, e, f) : vec =
  ((b *. f) -. (c *. e), (c *. d) -. (a *. f), (a *. e) -. (b *. d))

(* Accumulating mesh builder: several solids in one part. *)
type mesh = { mutable verts : vec list; mutable faces : (int * int * int) list }
let new_mesh () = { verts = []; faces = [] }
let add_solid m verts faces =
  let base = List.length m.verts in
  m.verts <- m.verts @ verts;
  m.faces <-
    m.faces @ List.map (fun (a, b, c) -> (a + base, b + base, c + base)) faces

let box (cx, cy, cz) (sx, sy, sz) =
  let x0 = cx -. sx /. 2. and x1 = cx +. sx /. 2. in
  let y0 = cy -. sy /. 2. and y1 = cy +. sy /. 2. in
  let z0 = cz -. sz /. 2. and z1 = cz +. sz /. 2. in
  let v =
    [ (x0, y0, z0); (x1, y0, z0); (x1, y1, z0); (x0, y1, z0);
      (x0, y0, z1); (x1, y0, z1); (x1, y1, z1); (x0, y1, z1) ]
  in
  let f =
    [ (0, 2, 1); (0, 3, 2); (4, 5, 6); (4, 6, 7); (0, 1, 5); (0, 5, 4);
      (2, 3, 7); (2, 7, 6); (0, 4, 7); (0, 7, 3); (1, 2, 6); (1, 6, 5) ]
  in
  (v, f)

(* Flat disc facing -Y (toward camera), thickness t. *)
let disc (cx, cy, cz) r t segs =
  let ring y =
    List.init segs (fun i ->
        let th = 2. *. pi *. float_of_int i /. float_of_int segs in
        (cx +. r *. cos th, y, cz +. r *. sin th))
  in
  let front = ring (cy -. t /. 2.) and back = ring (cy +. t /. 2.) in
  let verts = front @ back @ [ (cx, cy -. t /. 2., cz); (cx, cy +. t /. 2., cz) ] in
  let cf = 2 * segs and cb = (2 * segs) + 1 in
  let faces = ref [] in
  for i = 0 to segs - 1 do
    let j = (i + 1) mod segs in
    faces := (cf, i, j) :: (cb, segs + j, segs + i) :: !faces;
    faces := (i, segs + j, j) :: (i, segs + i, segs + j) :: !faces
  done;
  (verts, !faces)

(* Diamond prism facing -Y: bird emblem. *)
let diamond (cx, cy, cz) w h t =
  let y0 = cy -. t /. 2. and y1 = cy +. t /. 2. in
  let pts y =
    [ (cx, y, cz +. h); (cx +. w, y, cz); (cx, y, cz -. h); (cx -. w, y, cz) ]
  in
  let verts = pts y0 @ pts y1 in
  let faces =
    [ (0, 2, 1); (0, 3, 2); (4, 5, 6); (4, 6, 7);
      (0, 1, 5); (0, 5, 4); (1, 2, 6); (1, 6, 5);
      (2, 3, 7); (2, 7, 6); (3, 0, 4); (3, 4, 7) ]
  in
  (verts, faces)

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
  let one name (v, f) =
    let m = new_mesh () in
    add_solid m v f;
    write name m
  in
  one "ground.glb" (box (0., 0., -0.05) (20., 20., 0.1));
  one "wall.glb" (box (0., 0., 1.5) (12., 0.2, 3.));
  (* bevy slab (1.5,4,5) size 3x0.2x2 -> humanoc (1.5,-5,4) 3x2x0.2 *)
  one "slab.glb" (box (1.5, -5., 4.) (3., 2., 0.2));
  let panel_colours =
    [| "0.93,0.93,0.90"; "0.78,0.86,0.96"; "0.96,0.90,0.78" |]
  in
  let emblem_colours =
    [| "0.10,0.10,0.13"; "0.06,0.22,0.48"; "0.45,0.26,0.11" |]
  in
  let parts = Buffer.create 4096 in
  Buffer.add_string parts
    "part=ground:ground.glb:matte:0.3,0.5,0.3\n\
     part=wall:wall.glb:matte:0.6,0.3,0.3\n\
     part=slab:slab.glb:matte:0.3,0.3,0.6\n";
  (* rows bevy z=-2/+2 -> humanoc y=+2 (behind wall) / y=-2 (front) *)
  List.iter
    (fun (row, y) ->
      for x = 0 to 8 do
        let cx = (float_of_int x *. 1.5) -. 6. in
        let kind = x mod 3 in
        let card = Printf.sprintf "card_r%d_%d" row x in
        let emblem = Printf.sprintf "emblem_r%d_%d" row x in
        one (card ^ ".glb") (box (cx, y, 1.) (1., 0.04, 1.));
        (* one solid per part: verify requires single-piece parts,
           so the hat emblem is head / brim / crown parts *)
        let emblem_parts =
          match kind with
          | 0 -> [ (emblem, disc (cx, y -. 0.05, 1.) 0.32 0.05 40) ]
          | 1 -> [ (emblem, diamond (cx, y -. 0.05, 1.) 0.34 0.40 0.05) ]
          | _ ->
              [ (emblem ^ "_head", disc (cx, y -. 0.05, 0.88) 0.24 0.05 32);
                (emblem ^ "_brim", box (cx, y -. 0.05, 1.16) (0.72, 0.05, 0.10));
                (emblem ^ "_crown", box (cx, y -. 0.05, 1.30) (0.40, 0.05, 0.20)) ]
        in
        List.iter (fun (name, solid) -> one (name ^ ".glb") solid) emblem_parts;
        Buffer.add_string parts
          (Printf.sprintf "part=%s:%s.glb:matte:%s\n" card card
             panel_colours.(kind));
        List.iter
          (fun (name, _) ->
            Buffer.add_string parts
              (Printf.sprintf "part=%s:%s.glb:matte:%s\n" name name
                 emblem_colours.(kind)))
          emblem_parts
      done)
    [ (0, -2.); (1, 2.) ];
  let oc = open_out (dir ^ "/billboard.humanoc") in
  output_string oc
    "# Bevy examples/3d/billboard.rs semantic copy (MIT/Apache-2.0\n\
     # bevy): 18 BillboardMaterial 1x1 quads, 9 per row spacing\n\
     # 1.5, rows bevy z=-2/+2 at y=1, cycling icon / bevy_bird_dark\n\
     # / hat-guy alpha-masked textures; 20x20 ground srgb(0.3,0.5,\n\
     # 0.3), 12x3x0.2 wall srgb(0.6,0.3,0.3) splitting the rows,\n\
     # floating 3x0.2x2 slab srgb(0.3,0.3,0.6) at bevy (1.5,4,5)\n\
     # shadowing the warm SpotLight (0,7,8)->(0,0,2) srgb(1,0.7,\n\
     # 0.4) inner 0.4 outer 0.5 intensity 3e6; DirectionalLight\n\
     # illuminance 1000 from (4,8,2); camera (0,5,12)->(0,1,0).\n\
     # Bevy Y-up (x,y,z) -> humanoc Z-up (x,-z,y), t=0 frame.\n\
     # Approximations / blocked (preset+colour project form):\n\
     # - BillboardMaterial camera-facing, lock_y, alpha mask/blend,\n\
     #   unlit, receive-shadows toggles + auto-orbit + radio UI:\n\
     #   no project form / excluded; cards fixed facing camera.\n\
     # - 3 PNG textures: blocked; pale card + raised emblem cycling\n\
     #   disc/diamond/hat+head in upstream x%3 order.\n\
     # - SpotLight cone: no spot form, warm point at spot position\n\
     #   (slab shadow real, cone angles blocked); directional\n\
     #   1000 calibrated to bob sun.\n\
     # Regenerate: (cd examples/billboard && ocaml gen.ml)\n\
     # Run (480p, 5 s video):\n\
     #   ocaml tools/humanoc.ml render --project examples/billboard/billboard.humanoc \\\n\
     #     --out build/examples/billboard --fast --size 854x480 \\\n\
     #     --frames 150 --fps 30 --render billboard.gif\n\
     schema=humanoc-project/1\n\
     character_id=11\n\
     topology=bevy-billboard/1\n\
     params_hash=billboard\n\
     rig=none\n\
     camera=0,-12,5:0,0,1:45\n\
     light=sun:-0.436,0.218,-0.873:1,1,1:1.0\n\
     light=point:0,-8,7:1,0.7,0.4:2600:0\n\
     light=area:0,-10,6:0,0,1:0.9,0.95,1:500:14,6\n";
  output_string oc (Buffer.contents parts);
  close_out oc;
  Printf.printf "billboard: 18 cards + wall/slab/ground + billboard.humanoc written\n"
