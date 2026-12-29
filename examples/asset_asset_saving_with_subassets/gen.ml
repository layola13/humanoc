(* Bevy examples/asset semantic copy (MIT/Apache-2.0 bevy);
   scene semantics + blocked surfaces are documented in the
   .humanoc header this script writes. Parts are GLB via
   tools/glb.ml (AGENTS.md default, not OBJ); generated .glb/.png
   are gitignored and regenerated on every render.
   Run: (cd examples/<dir> && ocaml gen.ml) *)
#use "../../tools/glb.ml";;

let pi = acos (-1.)
type vec = float * float * float
let sub (a, b, c) (d, e, f) : vec = (a -. d, b -. e, c -. f)
let add (a, b, c) (d, e, f) : vec = (a +. d, b +. e, c +. f)
let cross (a, b, c) (d, e, f) : vec =
  ((b *. f) -. (c *. e), (c *. d) -. (a *. f), (a *. e) -. (b *. d))
let dot (a, b, c) (d, e, f) = (a *. d) +. (b *. e) +. (c *. f)

type mesh = { mutable verts : vec list; mutable faces : (int * int * int) list }
let new_mesh () = { verts = []; faces = [] }
let vert m p = m.verts <- m.verts @ [ p ]; List.length m.verts - 1
let tri m a b c = m.faces <- m.faces @ [ (a, b, c) ]
let quad m a b c d = tri m a b c; tri m a c d

let box cx cy cz sx sy sz =
  let m = new_mesh () in
  let x0 = cx -. sx /. 2. and x1 = cx +. sx /. 2. in
  let y0 = cy -. sy /. 2. and y1 = cy +. sy /. 2. in
  let z0 = cz -. sz /. 2. and z1 = cz +. sz /. 2. in
  let a = vert m (x0, y0, z0) and b = vert m (x1, y0, z0) in
  let c = vert m (x1, y1, z0) and d = vert m (x0, y1, z0) in
  let e = vert m (x0, y0, z1) and f = vert m (x1, y0, z1) in
  let g = vert m (x1, y1, z1) and h = vert m (x0, y1, z1) in
  quad m e f g h; quad m b a d c; quad m a b f e;
  quad m c d h g; quad m b c g f; quad m d a e h; m

let sphere cx cy cz r =
  let m = new_mesh () in
  let nu = 28 and nv = 18 in
  let idx = Array.make_matrix (nv + 1) nu 0 in
  for j = 0 to nv do
    let phi = pi *. float j /. float nv in
    for i = 0 to nu - 1 do
      let th = 2. *. pi *. float i /. float nu in
      idx.(j).(i) <-
        vert m
          ( cx +. (r *. sin phi *. cos th),
            cy +. (r *. sin phi *. sin th),
            cz +. (r *. cos phi) )
    done
  done;
  for j = 0 to nv - 1 do
    for i = 0 to nu - 1 do
      let i2 = (i + 1) mod nu in
      quad m idx.(j).(i) idx.(j).(i2) idx.(j + 1).(i2) idx.(j + 1).(i)
    done
  done; m

(* Torus ring in the XZ plane (axis Y, facing the camera). *)
let torus_y cx cy cz big_r small_r =
  let m = new_mesh () in
  let nu = 36 and nv = 16 in
  let idx = Array.make_matrix nu nv 0 in
  for i = 0 to nu - 1 do
    let u = 2. *. pi *. float i /. float nu in
    for j = 0 to nv - 1 do
      let v = 2. *. pi *. float j /. float nv in
      let ring = big_r +. (small_r *. cos v) in
      idx.(i).(j) <-
        vert m
          ( cx +. (ring *. cos u),
            cy +. (small_r *. sin v),
            cz +. (ring *. sin u) )
    done
  done;
  for i = 0 to nu - 1 do
    for j = 0 to nv - 1 do
      quad m idx.(i).(j) idx.((i + 1) mod nu).(j)
        idx.((i + 1) mod nu).((j + 1) mod nv) idx.(i).((j + 1) mod nv)
    done
  done; m

(* Torus ring in the XY plane (axis Z, lying flat). *)
let torus_z cx cy cz big_r small_r =
  let m = new_mesh () in
  let nu = 36 and nv = 16 in
  let idx = Array.make_matrix nu nv 0 in
  for i = 0 to nu - 1 do
    let u = 2. *. pi *. float i /. float nu in
    for j = 0 to nv - 1 do
      let v = 2. *. pi *. float j /. float nv in
      let ring = big_r +. (small_r *. cos v) in
      idx.(i).(j) <-
        vert m
          ( cx +. (ring *. cos u),
            cy +. (ring *. sin u),
            cz +. (small_r *. sin v) )
    done
  done;
  for i = 0 to nu - 1 do
    for j = 0 to nv - 1 do
      quad m idx.(i).(j) idx.((i + 1) mod nu).(j)
        idx.((i + 1) mod nu).((j + 1) mod nv) idx.(i).((j + 1) mod nv)
    done
  done; m

let cylinder cx cy cz r h =
  let m = new_mesh () in
  let n = 32 in
  let bot = Array.init n (fun i ->
    let a = 2. *. pi *. float i /. float n in
    vert m (cx +. (r *. cos a), cy +. (r *. sin a), cz -. h /. 2.)) in
  let top = Array.init n (fun i ->
    let a = 2. *. pi *. float i /. float n in
    vert m (cx +. (r *. cos a), cy +. (r *. sin a), cz +. h /. 2.)) in
  let cb = vert m (cx, cy, cz -. h /. 2.) in
  let ct = vert m (cx, cy, cz +. h /. 2.) in
  for i = 0 to n - 1 do
    let j = (i + 1) mod n in
    quad m bot.(i) bot.(j) top.(j) top.(i);
    tri m ct top.(i) top.(j);
    tri m cb bot.(j) bot.(i)
  done; m

let cone cx cy cz r h =
  let m = new_mesh () in
  let n = 32 in
  let bot = Array.init n (fun i ->
    let a = 2. *. pi *. float i /. float n in
    vert m (cx +. (r *. cos a), cy +. (r *. sin a), cz -. h /. 2.)) in
  let apex = vert m (cx, cy, cz +. h /. 2.) in
  let cb = vert m (cx, cy, cz -. h /. 2.) in
  for i = 0 to n - 1 do
    let j = (i + 1) mod n in
    tri m bot.(i) bot.(j) apex;
    tri m cb bot.(j) bot.(i)
  done; m

let disc cx cy cz r =
  let m = new_mesh () in
  let n = 48 and t = 0.04 in
  let top = Array.init n (fun i ->
    let a = 2. *. pi *. float i /. float n in
    vert m (cx +. (r *. cos a), cy +. (r *. sin a), cz)) in
  let bot = Array.init n (fun i ->
    let a = 2. *. pi *. float i /. float n in
    vert m (cx +. (r *. cos a), cy +. (r *. sin a), cz -. t)) in
  let ct = vert m (cx, cy, cz) and cb = vert m (cx, cy, cz -. t) in
  for i = 0 to n - 1 do
    let j = (i + 1) mod n in
    tri m ct top.(j) top.(i);
    tri m cb bot.(i) bot.(j);
    quad m top.(i) top.(j) bot.(j) bot.(i)
  done; m

(* Write GLB with outward winding (flip on negative signed
   volume) and normals smoothed across <60-degree creases. *)
let write_mesh path m =
  let vs = Array.of_list m.verts in
  let vol =
    List.fold_left
      (fun acc (a, b, c) ->
        let (ax, ay, az) = vs.(a) and (bx, by, bz) = vs.(b)
        and (cx, cy, cz) = vs.(c) in
        acc +. ((ax *. ((by *. cz) -. (bz *. cy)))
                -. (ay *. ((bx *. cz) -. (bz *. cx)))
                +. (az *. ((bx *. cy) -. (by *. cx)))) /. 6.)
      0. m.faces in
  let faces =
    if vol < 0. then List.map (fun (a, b, c) -> (a, c, b)) m.faces
    else m.faces in
  let nv = Array.length vs in
  let (cx, cy, cz) =
    let (sx, sy, sz) =
      Array.fold_left (fun (ax, ay, az) (x, y, z) ->
        (ax +. x, ay +. y, az +. z)) (0., 0., 0.) vs in
    (sx /. float nv, sy /. float nv, sz /. float nv) in
  let norm_or fallback v =
    let l = sqrt (dot v v) in
    if l < 1e-12 then fallback
    else let (x, y, z) = v in (x /. l, y /. l, z /. l) in
  let emitted = ref [] and next_id = ref 0 in
  let corner idx fn =
    let rec find = function
      | [] ->
          let e = (!next_id, idx, vs.(idx), ref fn) in
          incr next_id; emitted := e :: !emitted; e
      | ((_, i, _, sum) as e) :: _ when i = idx
          && dot (norm_or fn !sum) fn > 0.5 ->
          sum := add !sum fn; e
      | _ :: rest -> find rest in
    let (id, _, _, _) = find !emitted in id in
  let triangles =
    List.map
      (fun (a, b, c) ->
        let fn =
          norm_or
            (norm_or (0., 0., 1.) (sub vs.(a) (cx, cy, cz)))
            (cross (sub vs.(b) vs.(a)) (sub vs.(c) vs.(a))) in
        (corner a fn, corner b fn, corner c fn))
      faces in
  let vertices =
    List.map
      (fun (_, _, pos, sum) ->
        (pos, norm_or (norm_or (0., 0., 1.) (sub pos (cx, cy, cz))) !sum))
      (List.rev !emitted) in
  Glb.write path vertices triangles

(* Minimal PNG writer: RGB8, stored deflate blocks.
   Generated texture assets never enter the repo. *)
let crc_table =
  Array.init 256 (fun n ->
    let c = ref n in
    for _ = 1 to 8 do
      c := if !c land 1 <> 0 then 0xEDB88320 lxor (!c lsr 1) else !c lsr 1
    done; !c)
let crc32 s =
  let c = ref 0xFFFFFFFF in
  String.iter (fun ch ->
    c := crc_table.((!c lxor Char.code ch) land 0xFF) lxor (!c lsr 8)) s;
  !c lxor 0xFFFFFFFF
let adler32 s =
  let a = ref 1 and b = ref 0 in
  String.iter (fun ch ->
    a := (!a + Char.code ch) mod 65521;
    b := (!b + !a) mod 65521) s;
  (!b lsl 16) lor !a
let be32 n = String.init 4 (fun i -> Char.chr ((n lsr (24 - 8 * i)) land 0xFF))
let png_chunk oc typ data =
  output_string oc (be32 (String.length data));
  output_string oc typ;
  output_string oc data;
  output_string oc (be32 (crc32 (typ ^ data)))
let write_png path w h pixel =
  let raw = Buffer.create (h * (1 + 3 * w)) in
  for y = 0 to h - 1 do
    Buffer.add_char raw '\000';
    for x = 0 to w - 1 do
      let r, g, b = pixel x y in
      Buffer.add_char raw (Char.chr r);
      Buffer.add_char raw (Char.chr g);
      Buffer.add_char raw (Char.chr b)
    done
  done;
  let raw = Buffer.contents raw in
  let z = Buffer.create (String.length raw + 64) in
  Buffer.add_string z "\x78\x01";
  let n = String.length raw in
  let rec blocks i =
    let len = min 65535 (n - i) in
    Buffer.add_char z (if i + len >= n then '\001' else '\000');
    Buffer.add_char z (Char.chr (len land 0xFF));
    Buffer.add_char z (Char.chr ((len lsr 8) land 0xFF));
    let nlen = len lxor 0xFFFF in
    Buffer.add_char z (Char.chr (nlen land 0xFF));
    Buffer.add_char z (Char.chr ((nlen lsr 8) land 0xFF));
    Buffer.add_substring z raw i len;
    if i + len < n then blocks (i + len) in
  blocks 0;
  Buffer.add_string z (be32 (adler32 raw));
  let oc = open_out_bin path in
  output_string oc "\137PNG\r\n\026\n";
  png_chunk oc "IHDR" (be32 w ^ be32 h ^ "\008\002\000\000\000");
  png_chunk oc "IDAT" (Buffer.contents z);
  png_chunk oc "IEND" "";
  close_out oc

(* Deterministic hash noise in [0,255]. *)
let noise x y =
  let h = (x * 374761393 + y * 668265263) land 0x7fffffff in
  let h = (h lxor (h lsr 13)) * 1274126177 land 0x7fffffff in
  (h lsr 8) land 0xFF

(* 5x7 pixel glyphs for the digits in "42". *)
let glyph4 = [ "...#."; "..##."; ".#.#."; "#..#."; "#####"; "...#."; "...#." ]
let glyph2 = [ ".###."; "#...#"; "....#"; "...#."; "..#.."; ".#..."; "#####" ]

(* Generated picture stand-ins. Upstream artwork (bevy bird,
   panel border, sand photo) is not reproduced; each pattern
   keeps the semantic role (pixel icon / border / sand / paint)
   and aspect of the asset it stands in for. *)
let pattern kind w h x y =
  let fx = float x /. float w and fy = float y /. float h in
  match kind with
  | "checker" ->
      if (x / 32 + y / 32) mod 2 = 0 then (238, 238, 240) else (40, 44, 52)
  | "border" ->
      let m = 14 in
      if x < m || y < m || x >= w - m || y >= h - m then (146, 96, 44)
      else if x < m + 6 || y < m + 6 || x >= w - m - 6 || y >= h - m - 6
      then (222, 184, 110)
      else (96, 64, 36)
  | "pixel_dark" | "pixel_big" ->
      let cell = if kind = "pixel_big" then 32 else 12 in
      let cx = x / cell and cy = y / cell in
      let gw = w / cell and gh = h / cell in
      let dx = float (cx - gw / 2) /. float (max 1 (gw / 2)) in
      let dy = float (cy - gh / 2) /. float (max 1 (gh / 2)) in
      if dx *. dx +. dy *. dy < 0.45 then (32, 34, 40)
      else if noise cx cy > 200 then (70, 76, 88)
      else (236, 238, 242)
  | "pixel_light" ->
      let cell = 12 in
      let cx = x / cell and cy = y / cell in
      let gw = w / cell and gh = h / cell in
      let dx = float (cx - gw / 2) /. float (max 1 (gw / 2)) in
      let dy = float (cy - gh / 2) /. float (max 1 (gh / 2)) in
      if dx *. dx +. dy *. dy < 0.45 then (240, 242, 246)
      else if noise cx cy > 200 then (90, 100, 118)
      else (34, 38, 48)
  | "icon" ->
      let dx = fx -. 0.5 and dy = fy -. 0.45 in
      if dx *. dx +. dy *. dy < 0.09 then (238, 240, 244)
      else if fy > 0.72 && fy < 0.8 && fx > 0.25 && fx < 0.75
      then (238, 240, 244)
      else (36, 40, 50)
  | "sand" ->
      let n = noise x y / 3 in
      (196 + n / 2, 168 + n / 3, 116 + n / 4)
  | "paint" ->
      let band = int_of_float (fy *. 6.) in
      let wobble = sin (fx *. 12. +. float band) *. 0.03 in
      if abs_float (fy -. (float band /. 6.) -. 0.08 -. wobble) < 0.035
      then
        [| (239, 68, 68); (249, 115, 22); (234, 179, 8);
           (34, 197, 94); (59, 130, 246); (139, 92, 246) |].(band mod 6)
      else (246, 246, 248)
  | "bars_green" ->
      if y mod 36 >= 10 && y mod 36 < 24 && x > 24
         && x < w - 24 - (y / 36 * 37 mod 90)
      then (50, 168, 82) else (30, 34, 40)
  | "textlines" ->
      if y mod 30 >= 8 && y mod 30 < 19 && x > 20
         && x < w - 20 - (y / 30 * 53 mod 110)
      then (232, 234, 238) else (34, 38, 46)
  | "num42" ->
      let scale = max 1 (w / 64) in
      let gx = (x - w / 2 + 7 * scale) / scale in
      let gy = (y - h / 2 + 3 * scale) / scale in
      let lit =
        if gy < 0 || gy >= 7 then false
        else if gx >= 0 && gx < 5 then (List.nth glyph4 gy).[gx] = '#'
        else if gx >= 7 && gx < 12 then (List.nth glyph2 gy).[gx - 7] = '#'
        else false in
      if lit then (245, 158, 11) else (32, 36, 44)
  | "globe" ->
      if noise (x / 18) (y / 18) > 150 then (52, 168, 96)
      else (44, 96, 196)
  | _ -> failwith ("unknown pattern " ^ kind)

let write_texture dir file kind w h =
  write_png (dir ^ "/" ^ file) w h (pattern kind w h)

let () =
  let dir = Filename.dirname Sys.argv.(0) in
  write_mesh (dir ^ "/scene_slab.glb") (box 0. 0. (-0.85) 6.6 2.4 0.18);
  write_mesh (dir ^ "/box_red.glb") (box (-2.3) 0. 0. 1.15 1.15 1.15);
  write_mesh (dir ^ "/sub_red.glb") (box (-2.3) 0. 0.78 0.4 0.4 0.4);
  write_mesh (dir ^ "/box_blue.glb") (box 0. 0.25 0.3 1.15 1.15 1.15);
  write_mesh (dir ^ "/sub_blue.glb") (box 0. 0.25 1.08 0.4 0.4 0.4);
  write_mesh (dir ^ "/box_green.glb") (box 2.3 (-0.15) (-0.05) 1.15 1.15 1.15);
  write_mesh (dir ^ "/sub_green.glb") (box 2.3 (-0.15) 0.73 0.4 0.4 0.4);
  write_mesh (dir ^ "/box_yellow.glb") (box (-1.15) (-0.35) 1.05 0.85 0.85 0.85);
  write_mesh (dir ^ "/sub_yellow.glb") (box (-1.15) (-0.35) 1.68 0.32 0.32 0.32);
  write_mesh (dir ^ "/box_violet.glb") (box 1.2 0.35 1.15 0.85 0.85 0.85);
  write_mesh (dir ^ "/sub_violet.glb") (box 1.2 0.35 1.78 0.32 0.32 0.32);
  let oc = open_out (dir ^ "/asset_saving_with_subassets.humanoc") in
  output_string oc {|# Bevy examples/asset/asset_saving_with_subassets.rs semantic copy (MIT/Apache-2.0 bevy),
# humanoc form. Semantics:
# ManyBoxes scene asset saved/loaded with subassets (each
# box a 100px coloured sprite). 3D form: coloured boxes on a
# scene slab, each carrying a small white subasset cube on
# top (parent asset + labelled subassets made visible).
# BLOCKED / approximation (registered, not faked):
# - Click-to-place / drag / hue-rotate input, SavedAssetBuilder
# - subasset labelling and F5 save/load round-trip: no bob
# - surface; box colours/positions are the saved scene state.
# Regenerate: (cd examples/asset_asset_saving_with_subassets && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/asset_asset_saving_with_subassets/asset_saving_with_subassets.humanoc \
#     --out build/examples/asset_asset_saving_with_subassets --fast --size 854x480 \
#     --frames 150 --fps 30 --render asset_saving_with_subassets.gif
schema=humanoc-project/1
character_id=205
topology=bevy-asset-asset-saving-with-subassets/1
params_hash=asset_asset_saving_with_subassets
rig=none
camera=0,-9,2.4:0,0,0.1:45
light=area:0,-9,6:0,0,0.4:1,1,1:650:14,8
light=sun:-0.35,0.3,-0.89:1,1,1:1.4
ground=false
background=0.07,0.08,0.10
part=scene_slab:scene_slab.glb:matte:0.35,0.37,0.42
part=box_red:box_red.glb:plastic:0.937,0.267,0.267
part=sub_red:sub_red.glb:matte:1,1,1
part=box_blue:box_blue.glb:plastic:0.231,0.51,0.937
part=sub_blue:sub_blue.glb:matte:1,1,1
part=box_green:box_green.glb:plastic:0.133,0.773,0.369
part=sub_green:sub_green.glb:matte:1,1,1
part=box_yellow:box_yellow.glb:plastic:0.918,0.702,0.031
part=sub_yellow:sub_yellow.glb:matte:1,1,1
part=box_violet:box_violet.glb:plastic:0.545,0.361,0.965
part=sub_violet:sub_violet.glb:matte:1,1,1
|};
  close_out oc;
  Printf.printf "asset_asset_saving_with_subassets: 11 parts + 0 textures written\n"
