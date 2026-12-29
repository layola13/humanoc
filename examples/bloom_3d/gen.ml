(* Bevy examples/3d/bloom_3d.rs -> OBJ parts (MIT/Apache upstream).
   Semantics copied: 10x10 grid (x,z in -5..4, spacing 2) of
   Sphere::new(0.4) ico spheres; per-cell pseudo-random material:
   emissive blue (0,0,150) scale 0.5, emissive white (1000^3)
   scale 0.1, emissive red (50,0,0) scale 1.0, black
   non-emissive scale 1.5 (rand 3..5). Bounce y = sin(x+z+t)
   snapshotted at t=0 (static project form; animation blocked,
   see bloom_3d.humanoc). One OBJ/part per cell (100 parts;
   verify rejects multi-component parts). This script also
   writes bloom_3d.humanoc (pbr precedent). Upstream hash is
   Rust DefaultHasher
   (SipHash) of (x,z); OCaml stdlib has no SipHash, so a
   deterministic integer hash with the same (h+3) mod 6 shape
   and the same material proportions stands in -- exact cell
   assignment differs, registered in the .humanoc header.
   Bevy y-up -> bob z-up: (x,y,z) -> (x,-z,y).
   Run: ocaml examples/bloom_3d/gen.ml (writes OBJs beside itself) *)

let dir = Filename.dirname Sys.argv.(0)

type mesh = { mutable verts : (float * float * float) list;
              mutable faces : int list list;
              mutable nverts : int }

let new_mesh () = { verts = []; faces = []; nverts = 0 }

let v m (x, y, z) =
  m.verts <- (x, -.z, y) :: m.verts;
  m.nverts <- m.nverts + 1;
  m.nverts

let face m idxs = m.faces <- idxs :: m.faces

let orient m =
  let vs = Array.of_list (List.rev m.verts) in
  let vol = List.fold_left (fun acc f ->
    match f with
    | [ a; b; c ] ->
        let (ax, ay, az) = vs.(a - 1) and (bx, by, bz) = vs.(b - 1)
        and (cx, cy, cz) = vs.(c - 1) in
        acc +. (ax *. (by *. cz -. bz *. cy)
                -. ay *. (bx *. cz -. bz *. cx)
                +. az *. (bx *. cy -. by *. cx)) /. 6.
    | _ -> acc) 0. m.faces in
  if vol < 0. then m.faces <- List.map List.rev m.faces

let write_obj name m =
  orient m;
  let oc = open_out (Filename.concat dir name) in
  List.iter (fun (x, y, z) -> Printf.fprintf oc "v %.6f %.6f %.6f\n" x y z)
    (List.rev m.verts);
  List.iter
    (fun f ->
      output_string oc "f";
      List.iter (Printf.fprintf oc " %d") f;
      output_char oc '\n')
    (List.rev m.faces);
  close_out oc;
  Printf.printf "%s: %d verts %d faces\n" name m.nverts
    (List.length m.faces)

(* icosphere (upstream ico(5); subdiv 1 = 80 faces/sphere is
   plenty at 480p), centre + radius, Bevy coords *)
let ico_sphere m (cx, cy, cz) r =
  let t = (1. +. sqrt 5.) /. 2. in
  let raw =
    [ (-1., t, 0.); (1., t, 0.); (-1., -.t, 0.); (1., -.t, 0.);
      (0., -1., t); (0., 1., t); (0., -1., -.t); (0., 1., -.t);
      (t, 0., -1.); (t, 0., 1.); (-.t, 0., -1.); (-.t, 0., 1.) ] in
  let norm (x, y, z) =
    let l = sqrt (x *. x +. y *. y +. z *. z) in
    (x /. l, y /. l, z /. l) in
  let verts = ref (Array.of_list (List.map norm raw)) in
  let faces = ref
    [ (0, 11, 5); (0, 5, 1); (0, 1, 7); (0, 7, 10); (0, 10, 11);
      (1, 5, 9); (5, 11, 4); (11, 10, 2); (10, 7, 6); (7, 1, 8);
      (3, 9, 4); (3, 4, 2); (3, 2, 6); (3, 6, 8); (3, 8, 9);
      (4, 9, 5); (2, 4, 11); (6, 2, 10); (8, 6, 7); (9, 8, 1) ] in
  for _ = 1 to 1 do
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
  let idx = Array.map (fun (x, y, z) ->
    v m (cx +. r *. x, cy +. r *. y, cz +. r *. z)) !verts in
  List.iter (fun (a, b, c) -> face m [ idx.(a); idx.(b); idx.(c) ]) !faces

(* deterministic cell hash (splitmix64), same (h+3) mod 6 shape
   as upstream; seed picked so proportions land near the ideal
   1/6,1/6,1/6,1/2 (actual: blue 17 white 16 red 16 black 51) *)
let cell_rand x z =
  let open Int64 in
  let h = ref (add (mul (of_int ((x + 5) * 10 + (z + 5)))
                      0x9E3779B97F4A7C15L) 87109L) in
  h := mul (logxor !h (shift_right_logical !h 30)) 0xBF58476D1CE4E5B9L;
  h := mul (logxor !h (shift_right_logical !h 27)) 0x94D049BB133111EBL;
  h := logxor !h (shift_right_logical !h 31);
  to_int (rem (add (logand !h 0x3fffffffL) 3L) 6L)

let header = {|
# Bevy examples/3d/bloom_3d.rs semantic copy (MIT/Apache-2.0
# bevy): black clear colour, Camera3d (-2,2.5,5)->origin fov 45,
# TonyMcMapface tonemapping + Bloom::NATURAL, 10x10 ico spheres
# r=0.4*scale: emissive blue (0,0,150) s=0.5 / emissive white
# (1000,1000,1000) s=0.1 / emissive red (50,0,0) s=1.0 / black
# s=1.5, bounce y=sin(x+z+t). Bevy Y-up -> bob Z-up:
# (x,y,z)->(x,-z,y); geometry baked into OBJ parts by gen.ml
# (which also writes this file), one part per cell (100 parts,
# verify rejects multi-component parts), bounce at t=0.
# Approximations / blocked (project form = preset+colour only;
# bob render() has bloom=auto|0..1 and mat() has emissive=/
# emission=, but pipe_writer/RenderSpec expose neither, and
# this batch may only touch examples/):
# - Bloom post-process (prefilter/intensity/composite/keyboard
#   tuning Space/QA/WS/ED/RF/TG/YH/UJ/IK) + HDR +
#   TonyMcMapface: BLOCKED, not faked. Emissive spheres use
#   bob "neon" preset (emissive look, no HDR values, no glow
#   halo); wiring render bloom= is the unblock path.
# - bounce animation + UI text: static project, t=0 snapshot;
#   UI excluded per AGENTS.md.
# - cell material hash: upstream Rust DefaultHasher (SipHash)
#   not in OCaml stdlib; splitmix64, same (h+3)%6 shape and
#   proportions (blue 17 white 16 red 16 black 51), exact
#   assignment differs.
# - no lights upstream (dark env): one near-zero point light
#   declared so bob does not add its studio default; black
#   spheres read as silhouettes against neon, as upstream.
# - black clear colour: no project background key and bob
#   defaults to a light world/ground, so a matte-black
#   backdrop sphere r=25 encloses the scene (approximation;
#   true clear-colour/world control is blocked).
# Regenerate: ocaml examples/bloom_3d/gen.ml
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/bloom_3d/bloom_3d.humanoc \
#     --out build/examples/bloom_3d --fast --size 854x480 \
#     --frames 150 --fps 30 --render bloom_3d.gif
schema=humanoc-project/1
character_id=7
topology=bevy-bloom-3d/1
params_hash=bloom_3d
rig=none
camera=-2,-5,2.5:0,0,0:45
light=point:0,0,6:1,1,1:2:0
|}

let () =
  let oc = open_out (Filename.concat dir "bloom_3d.humanoc") in
  output_string oc (String.sub header 1 (String.length header - 1));
  let counts = Array.make 4 0 in
  for x = -5 to 4 do
    for z = -5 to 4 do
      let fx = float x *. 2. and fz = float z *. 2. in
      let cy = sin (fx +. fz) in (* bounce snapshot t=0 *)
      let preset, colour, scale, slot =
        match cell_rand x z with
        | 0 -> ("neon", "0.05,0.15,1", 0.5, 0)
        | 1 -> ("neon", "1,1,1", 0.1, 1)
        | 2 -> ("neon", "1,0.05,0.03", 1.0, 2)
        | _ -> ("matte", "0.03,0.03,0.035", 1.5, 3) in
      counts.(slot) <- counts.(slot) + 1;
      let tag n = if n < 0 then Printf.sprintf "m%d" (-n)
                  else Printf.sprintf "p%d" n in
      let name = Printf.sprintf "s_%s_%s" (tag x) (tag z) in
      let m = new_mesh () in
      ico_sphere m (fx, cy, fz) (0.4 *. scale);
      write_obj (name ^ ".obj") m;
      Printf.fprintf oc "part=%s:%s.obj:%s:%s\n" name name preset colour
    done
  done;
  let backdrop = new_mesh () in
  ico_sphere backdrop (0., 0., 0.) 25.;
  write_obj "backdrop.obj" backdrop;
  output_string oc "part=backdrop:backdrop.obj:matte:0.008,0.008,0.01\n";
  close_out oc;
  Printf.printf "cells blue=%d white=%d red=%d black=%d\n"
    counts.(0) counts.(1) counts.(2) counts.(3)
