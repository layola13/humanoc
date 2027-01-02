(* Bevy examples/3d/bloom_3d.rs -> GLB parts (MIT/Apache upstream).
   Semantics copied: 10x10 grid (x,z in -5..4, spacing 2) of
   Sphere::new(0.4) ico spheres; per-cell pseudo-random material:
   emissive blue (0,0,150) scale 0.5, emissive white (1000^3)
   scale 0.1, emissive red (50,0,0) scale 1.0, black
   non-emissive scale 1.5 (rand 3..5). Bounce y = sin(x+z+t)
   snapshotted at t=0 (static project form; animation blocked,
   see bloom_3d.humanoc). One GLB/part per cell (100 parts;
   verify rejects multi-component parts). This script also
   writes bloom_3d.humanoc (pbr precedent). Upstream hash is
   Rust DefaultHasher
   (SipHash) of (x,z); OCaml stdlib has no SipHash, so a
   deterministic integer hash with the same (h+3) mod 6 shape
   and the same material proportions stands in -- exact cell
   assignment differs, registered in the .humanoc header.
   Bevy y-up -> bob z-up: (x,y,z) -> (x,-z,y).
   Parts are GLB (AGENTS.md default, not OBJ) via tools/glb.ml;
   run with cwd = this directory: (cd examples/bloom_3d && ocaml gen.ml)
   Generated .glb parts are gitignored, regenerated every render. *)
#use "../../tools/glb.ml";;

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

(* GLB part via tools/glb.ml: same verts/faces the OBJ writer
   emitted, with normals averaged across faces meeting at <60
   degrees (smooth curved surfaces) and split at sharper creases
   (flat box/prism faces); degenerate faces (sphere poles, cone
   tip) fall back to the centroid direction for their normal. *)
let write_glb name m =
  orient m;
  let vs = Array.of_list (List.rev m.verts) in
  let nv = Array.length vs in
  let (cx, cy, cz) =
    let (sx, sy, sz) =
      Array.fold_left
        (fun (ax, ay, az) (x, y, z) -> (ax +. x, ay +. y, az +. z))
        (0., 0., 0.) vs in
    (sx /. float nv, sy /. float nv, sz /. float nv) in
  let sub (a, b, c) (d, e, f) = (a -. d, b -. e, c -. f) in
  let add (a, b, c) (d, e, f) = (a +. d, b +. e, c +. f) in
  let cross (a, b, c) (d, e, f) =
    (b *. f -. c *. e, c *. d -. a *. f, a *. e -. b *. d) in
  let dot (a, b, c) (d, e, f) = a *. d +. b *. e +. c *. f in
  let norm_or fallback v =
    let l = sqrt (dot v v) in
    if l < 1e-12 then fallback
    else let (x, y, z) = v in (x /. l, y /. l, z /. l) in
  let emitted = ref [] in (* (id, src idx, pos, normal sum), reversed *)
  let next_id = ref 0 in
  let corner idx fn =
    let rec find = function
      | [] ->
          let e = (!next_id, idx, vs.(idx - 1), ref fn) in
          incr next_id; emitted := e :: !emitted; e
      | ((_, i, _, sum) as e) :: _ when i = idx
          && dot (norm_or fn !sum) fn > 0.5 ->
          sum := add !sum fn; e
      | _ :: rest -> find rest in
    let (id, _, _, _) = find !emitted in id in
  let triangles =
    List.map
      (fun f -> match f with
         | [ a; b; c ] ->
             let fn =
               norm_or
                 (norm_or (0., 0., 1.) (sub vs.(a - 1) (cx, cy, cz)))
                 (cross (sub vs.(b - 1) vs.(a - 1))
                    (sub vs.(c - 1) vs.(a - 1))) in
             (corner a fn, corner b fn, corner c fn)
         | _ -> failwith ("write_glb " ^ name ^ ": non-triangle face"))
      (List.rev m.faces) in
  let vertices =
    List.map
      (fun (_, _, pos, sum) ->
         (pos, norm_or (norm_or (0., 0., 1.) (sub pos (cx, cy, cz))) !sum))
      (List.rev !emitted) in
  Glb.write (Filename.concat dir name) vertices triangles;
  Printf.printf "%s: %d verts %d faces\n" name nv (List.length m.faces)

(* icosphere (upstream ico(5); subdiv 2 = 320 faces/sphere (detail pool B: subdiv 1 read faceted on black silhouettes),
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
# (x,y,z)->(x,-z,y); geometry baked into GLB parts by gen.ml
# (which also writes this file), one part per cell (100 parts,
# verify rejects multi-component parts), bounce at t=0.
# Bloom: WIRED, calibrated 2026-12-30
# (docs/BLOOM_CALIBRATION.md). bloom=0.3 below is Bloom::NATURAL
# lowered by k = 2*intensity (hb_post_process::bob_bloom) to
# bob render(bloom=0.3); HDR emissive goes through mat=
# overrides at bevy's Karis firefly-capped effective strength
# E/(1+luma(E)/4): blue 150 -> 40.5, white 1000 -> 4, red
# 50 -> 13.7, base colour black as upstream. bob's blur
# support (<= ~42px) cannot reproduce bevy's wide mip wash:
# blocked, registered in the calibration doc. Near-black
# preview fix (2026-12-30 hard-flaw line4): an interim tuning
# (bloom=0.38, emission red 7 / blue 18, exposure=0.2) read
# near-black (mean luma 4.4/255, 7.9% pixels >16); restored
# Karis emission + k=0.30 and exposure=1.0 (registered +1
# stop compensation for the missing wide wash / ACES vs
# TonyMcMapface) -> mean 7.0, 13.6% >16, cores defined.
# TonyMcMapface
# tonemapping + HDR + keyboard
# tuning (Space/QA/WS/ED/RF/TG/YH/UJ/IK): blocked, not faked.
# - bounce animation + UI text: static project, t=0 snapshot;
#   UI excluded per AGENTS.md.
# - cell material hash: upstream Rust DefaultHasher (SipHash)
#   not in OCaml stdlib; splitmix64, same (h+3)%6 shape and
#   proportions (blue 17 white 16 red 16 black 51), exact
#   assignment differs.
# - no lights upstream (dark env): one near-zero point light
#   declared so bob does not add its studio default; black
#   spheres read as silhouettes against emissive, as upstream.
# - black clear colour: no project background key and bob
#   defaults to a light world/ground, so a matte-black
#   backdrop sphere r=25 encloses the scene (approximation;
#   true clear-colour/world control is blocked).
# Regenerate: (cd examples/bloom_3d && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/bloom_3d/bloom_3d.humanoc \
#     --out build/examples/bloom_3d --fast --size 854x480 \
#     --frames 150 --fps 30 --render bloom_3d.gif
schema=humanoc-project/1
character_id=7
topology=bevy-bloom-3d/1
params_hash=bloom_3d
rig=none
ground=false
camera=-2,-5,2.5:0,0,0:45
light=point:0,0,6:1,1,1:2:0
bloom=0.3
background=0,0,0
exposure=1.0
|}

let () =
  let oc = open_out (Filename.concat dir "bloom_3d.humanoc") in
  output_string oc (String.sub header 1 (String.length header - 1));
  let counts = Array.make 4 0 in
  for x = -5 to 4 do
    for z = -5 to 4 do
      let fx = float x *. 2. and fz = float z *. 2. in
      let cy = sin (fx +. fz) in (* bounce snapshot t=0 *)
      (* Karis-effective emission, see header; black base *)
      let mat, scale, slot =
        match cell_rand x z with
        | 0 -> (Some "emissive=0,0,1;emission=40.5", 0.5, 0)
        | 1 -> (Some "emissive=1,1,1;emission=4", 0.1, 1)
        | 2 -> (Some "emissive=1,0,0;emission=13.7", 1.0, 2)
        | _ -> (None, 1.5, 3) in
      counts.(slot) <- counts.(slot) + 1;
      let tag n = if n < 0 then Printf.sprintf "m%d" (-n)
                  else Printf.sprintf "p%d" n in
      let name = Printf.sprintf "s_%s_%s" (tag x) (tag z) in
      let m = new_mesh () in
      ico_sphere m (fx, cy, fz) (0.4 *. scale);
      write_glb (name ^ ".glb") m;
      Printf.fprintf oc "part=%s:%s.glb:matte:0,0,0\n" name name;
      (match mat with
       | Some fields -> Printf.fprintf oc "mat=%s;%s\n" name fields
       | None -> ())
    done
  done;
  let backdrop = new_mesh () in
  ico_sphere backdrop (0., 0., 0.) 25.;
  write_glb "backdrop.glb" backdrop;
  output_string oc "part=backdrop:backdrop.glb:matte:0,0,0\n";
  close_out oc;
  Printf.printf "cells blue=%d white=%d red=%d black=%d\n"
    counts.(0) counts.(1) counts.(2) counts.(3)
