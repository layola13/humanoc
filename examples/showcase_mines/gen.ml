(* Bevy examples/showcase/mines.rs semantic copy (MIT/Apache
   upstream): "A simple minesweeper-style game in Bevy UI."
   Upstream facts copied: TILE_SIZE 30, TILE_GAP 6,
   BOARD_PADDING 15, difficulties Easy 15x10/15 mines, Normal
   20x15/50 (default), Hard 25x15/75; BACKGROUND DARK_GREEN,
   tile border SEA_GREEN, hover LIME, danger colours by adjacent
   count 1 YELLOW / 2 ORANGE / 3 ORANGE_RED / 4+ RED, mine
   shown as red "*" text on game over, flag textures/flag.png
   20px, title "Bevy Mines" 35px, flag counter, "boom!" /
   "mines cleared!" overlays. humanoc form: Normal board
   extruded to 3D slabs (pitch 0.36, tile 0.3): dark-green
   panel, covered sea-green tiles, a flood-revealed patch with
   danger-coloured number pips (count = pip count; text
   excluded), red flags on mined covered tiles, flags bone
   swinging. Seeded mine placement + real adjacency/flood
   reveal computed in gen.ml. Parts are GLB via tools/glb.ml.
   EXCLUDED (registered): all Bevy UI nodes/text/buttons,
   flag.png texture, title/counter/overlay text.
   BLOCKED: pointer reveal/flag, hover, difficulty menu,
   win/lose state -- frozen mid-game board. *)
#use "../../tools/glb.ml";;

let dir = Filename.dirname Sys.argv.(0)
let pi = 4.0 *. atan 1.0

type vec = float * float * float
type mesh = { mutable verts : (vec * vec) list;
              mutable tris : (int * int * int) list;
              mutable n : int; mutable tn : int;
              mutable pieces : (int * int * int * int) list }

let new_mesh () = { verts = []; tris = []; n = 0; tn = 0; pieces = [] }
let vert m p nrm =
  let i = m.n in m.n <- i + 1; m.verts <- (p, nrm) :: m.verts; i
let tri m a b c =
  m.tn <- m.tn + 1; m.tris <- (a, b, c) :: m.tris
let quad m a b c d = tri m a b c; tri m a c d

(* bob verify requires pieces = 1 per part, so every primitive
   added to a mesh is recorded as a piece and write_mesh splits
   multi-piece meshes into <prefix>_NNN.glb parts; part() below
   expands the registration to match (split_registry). *)
let piece_begin m = (m.n, m.tn)
let piece_end m (vs, ts) =
  m.pieces <- (vs, m.n - vs, ts, m.tn - ts) :: m.pieces
let split_registry : (string * int) list ref = ref []

let write_mesh file m =
  let prefix =
    if Filename.check_suffix file ".glb"
    then Filename.chop_suffix file ".glb" else file in
  let verts = Array.of_list (List.rev m.verts) in
  let tris = Array.of_list (List.rev m.tris) in
  let pieces = List.rev m.pieces in
  split_registry := (prefix, List.length pieces) :: !split_registry;
  List.iteri (fun i (vs, vc, ts, tc) ->
    let name =
      if List.length pieces = 1 then file
      else Printf.sprintf "%s_%03d.glb" prefix i in
    let sub_verts =
      Array.to_list (Array.sub verts vs vc) in
    let sub_tris =
      List.map (fun (a, b, c) -> (a - vs, b - vs, c - vs))
        (Array.to_list (Array.sub tris ts tc)) in
    Glb.write (Filename.concat dir name) sub_verts sub_tris) pieces

let sub (a, b, c) (d, e, f) : vec = (a -. d, b -. e, c -. f)
let add (a, b, c) (d, e, f) : vec = (a +. d, b +. e, c +. f)
let scale s (a, b, c) : vec = (s *. a, s *. b, s *. c)
let dot (a, b, c) (d, e, f) = a *. d +. b *. e +. c *. f
let cross (a, b, c) (d, e, f) : vec =
  (b *. f -. c *. e, c *. d -. a *. f, a *. e -. b *. d)
let norm v =
  let l = sqrt (dot v v) in
  if l < 1e-12 then (0., 0., 1.) else scale (1. /. l) v

let add_box m (cx, cy, cz) (sx, sy, sz) =
  let mark = piece_begin m in
  let faces =
    [ ((0., 0., -1.), [ (-0.5,-0.5,-0.5); (-0.5,0.5,-0.5); (0.5,0.5,-0.5); (0.5,-0.5,-0.5) ]);
      ((0., 0., 1.),  [ (-0.5,-0.5,0.5); (0.5,-0.5,0.5); (0.5,0.5,0.5); (-0.5,0.5,0.5) ]);
      ((0., -1., 0.), [ (-0.5,-0.5,-0.5); (0.5,-0.5,-0.5); (0.5,-0.5,0.5); (-0.5,-0.5,0.5) ]);
      ((0., 1., 0.),  [ (-0.5,0.5,-0.5); (-0.5,0.5,0.5); (0.5,0.5,0.5); (0.5,0.5,-0.5) ]);
      ((-1., 0., 0.), [ (-0.5,-0.5,-0.5); (-0.5,-0.5,0.5); (-0.5,0.5,0.5); (-0.5,0.5,-0.5) ]);
      ((1., 0., 0.),  [ (0.5,-0.5,-0.5); (0.5,0.5,-0.5); (0.5,0.5,0.5); (0.5,-0.5,0.5) ]) ]
  in
  List.iter (fun (nrm, corners) ->
    let ids = List.map (fun (x, y, z) ->
      vert m (cx +. x *. sx, cy +. y *. sy, cz +. z *. sz) nrm) corners in
    match ids with [ a; b; c; d ] -> quad m a b c d | _ -> ()) faces;
  piece_end m mark

let add_ellipsoid m (cx, cy, cz) (rx, ry, rz) =
  let mark = piece_begin m in
  let rings = 14 and segs = 20 in
  let vertex i j =
    let t = pi *. float i /. float rings in
    let s = 2. *. pi *. float j /. float segs in
    let dx = sin t *. cos s and dy = sin t *. sin s and dz = cos t in
    vert m (cx +. rx *. dx, cy +. ry *. dy, cz +. rz *. dz)
      (norm (dx /. rx, dy /. ry, dz /. rz)) in
  let grid = Array.init (rings + 1) (fun i ->
    Array.init segs (fun j -> vertex i j)) in
  for i = 0 to rings - 1 do
    for j = 0 to segs - 1 do
      let j1 = (j + 1) mod segs in
      quad m grid.(i).(j) grid.(i + 1).(j) grid.(i + 1).(j1) grid.(i).(j1)
    done
  done;
  piece_end m mark

let add_cylinder m (cx, cy, cz) r h =
  let mark = piece_begin m in
  let segs = 24 in
  let ring z nz =
    Array.init segs (fun j ->
      let s = 2. *. pi *. float j /. float segs in
      vert m (cx +. r *. cos s, cy +. r *. sin s, z)
        (if nz = 0. then (cos s, sin s, 0.) else (0., 0., nz))) in
  let side_b = ring (cz -. h /. 2.) 0. and side_t = ring (cz +. h /. 2.) 0. in
  let cap_b = ring (cz -. h /. 2.) (-1.) and cap_t = ring (cz +. h /. 2.) 1. in
  let cb = vert m (cx, cy, cz -. h /. 2.) (0., 0., -1.) in
  let ct = vert m (cx, cy, cz +. h /. 2.) (0., 0., 1.) in
  for j = 0 to segs - 1 do
    let j1 = (j + 1) mod segs in
    quad m side_b.(j) side_b.(j1) side_t.(j1) side_t.(j);
    tri m cb cap_b.(j1) cap_b.(j);
    tri m ct cap_t.(j) cap_t.(j1)
  done;
  piece_end m mark


(* prism: convex polygon in xz plane extruded along y *)
let add_prism m pts y0 y1 =
  let mark = piece_begin m in
  (* normalise to CCW in xz so winding/volume are outward *)
  let area =
    let rec go acc = function
      | (x1, z1) :: ((x2, z2) :: _ as rest) ->
          go (acc +. x1 *. z2 -. x2 *. z1) rest
      | [ (x1, z1) ] ->
          let (x2, z2) = List.hd pts in
          acc +. x1 *. z2 -. x2 *. z1
      | [] -> acc in
    go 0. pts in
  let pts = if area < 0. then List.rev pts else pts in
  let n = List.length pts in
  let pa = Array.of_list pts in
  let front = Array.map (fun (x, z) -> (x, y0, z)) pa in
  let back = Array.map (fun (x, z) -> (x, y1, z)) pa in
  let fn = norm (cross (sub front.(1) front.(0)) (sub front.(2) front.(0))) in
  let fids = Array.map (fun p -> vert m p fn) front in
  let bids = Array.map (fun p -> vert m p (scale (-1.) fn)) back in
  for i = 1 to n - 2 do
    tri m fids.(0) fids.(i) fids.(i + 1);
    tri m bids.(0) bids.(i + 1) bids.(i)
  done;
  for i = 0 to n - 1 do
    let j = (i + 1) mod n in
    let sn = norm (cross (sub back.(i) front.(i))
                     (sub front.(j) front.(i))) in
    let a = vert m front.(i) sn and b = vert m back.(i) sn in
    let c = vert m back.(j) sn and d = vert m front.(j) sn in
    quad m a b c d
  done;
  piece_end m mark

(* ---- project assembly ---- *)
let parts = ref []
let part name mat (r, g, b) bone =
  let count =
    try List.assoc name !split_registry with Not_found -> 1 in
  if count <= 1 then
    parts := (name, mat, r, g, b, bone) :: !parts
  else
    for i = count - 1 downto 0 do
      parts := (Printf.sprintf "%s_%03d" name i, mat, r, g, b, bone)
        :: !parts
    done

let project_header = {|
# Bevy examples/showcase/mines.rs (MIT/Apache upstream),
# humanoc form: Normal board 20x15, 50 mines, TILE_SIZE 30
# TILE_GAP 6 (pitch 0.36, tile 0.3 here), DARK_GREEN panel,
# covered SEA_GREEN tiles, flood-revealed patch with
# danger pips (1 yellow 2 orange 3 orange-red 4+ red;
# number text excluded, pip count = adjacent mines),
# red flags on mined tiles. Seeded placement, real
# adjacency/flood in gen.ml. Flags swing on a bone.
# gen.ml writes this file; GLB parts generated, gitignored.
# EXCLUDED: UI nodes/text/buttons, flag.png, title,
# counter, boom/cleared overlays.
# BLOCKED: pointer reveal/flag, hover LIME, difficulty
# menu, win/lose runtime.
# Regenerate: (cd examples/showcase_mines && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/showcase_mines/showcase_mines.humanoc \
#     --out build/examples/showcase_mines --fast --size 854x480 \
#     --frames 150 --fps 30 --render showcase_mines.gif
|}

let () =
  Random.init 20261230;
  let w = 20 and h = 15 and nmines = 50 in
  let mined = Array.make_matrix h w false in
  let placed = ref 0 in
  while !placed < nmines do
    let x = Random.int w and y = Random.int h in
    if not mined.(y).(x) then begin mined.(y).(x) <- true; incr placed end
  done;
  let adjacent x y =
    let c = ref 0 in
    for dy = -1 to 1 do
      for dx = -1 to 1 do
        let nx = x + dx and ny = y + dy in
        if nx >= 0 && nx < w && ny >= 0 && ny < h && mined.(ny).(nx)
        then incr c
      done
    done; !c in
  (* flood reveal from a zero cell near centre-left *)
  let revealed = Array.make_matrix h w false in
  let start = ref None in
  for y = 0 to h - 1 do
    for x = 0 to w - 1 do
      if !start = None && not mined.(y).(x) && adjacent x y = 0
         && x > 2 && x < 10 && y > 3 && y < 11
      then start := Some (x, y)
    done
  done;
  let (sx, sy) = match !start with Some p -> p | None -> (5, 7) in
  let stack = ref [ (sx, sy) ] in
  while !stack <> [] do
    let (x, y) = List.hd !stack in
    stack := List.tl !stack;
    if x >= 0 && x < w && y >= 0 && y < h && not revealed.(y).(x)
       && not mined.(y).(x) then begin
      revealed.(y).(x) <- true;
      if adjacent x y = 0 then
        for dy = -1 to 1 do
          for dx = -1 to 1 do
            stack := (x + dx, y + dy) :: !stack
          done
        done
    end
  done;
  (* flag 8 mined covered tiles *)
  let flagged = Array.make_matrix h w false in
  let nflags = ref 0 in
  for y = 0 to h - 1 do
    for x = 0 to w - 1 do
      if mined.(y).(x) && !nflags < 8 && (x * 7 + y * 13) mod 5 = 0
      then begin flagged.(y).(x) <- true; incr nflags end
    done
  done;
  let pitch = 0.36 in
  let cx x = (float x -. float (w - 1) /. 2.) *. pitch in
  let cz y = (float (h - 1) /. 2. -. float y) *. pitch in
  let panel = new_mesh () in
  add_box panel (0., 0.12, 0.) (7.5, 0.24, 5.7);
  write_mesh "panel.glb" panel;
  part "panel" "matte" (0., 0.392, 0.) (Some "scene");
  let covered = new_mesh () and open_tiles = new_mesh () in
  let pips = Array.init 4 (fun _ -> new_mesh ()) in
  let flags = new_mesh () and poles = new_mesh () in
  for y = 0 to h - 1 do
    for x = 0 to w - 1 do
      if revealed.(y).(x) then begin
        add_box open_tiles (cx x, -0.02, cz y) (0.3, 0.08, 0.3);
        let c = adjacent x y in
        if c > 0 then begin
          let m = pips.(min c 4 - 1) in
          for k = 0 to c - 1 do
            let px = cx x +. (float k -. float (c - 1) /. 2.) *. 0.09 in
            add_ellipsoid m (px, -0.1, cz y) (0.035, 0.035, 0.035)
          done
        end
      end else begin
        add_box covered (cx x, -0.08, cz y) (0.3, 0.2, 0.3);
        if flagged.(y).(x) then begin
          add_box poles (cx x -. 0.07, -0.22, cz y) (0.03, 0.05, 0.3);
          add_prism flags
            [ (cx x -. 0.05, cz y +. 0.14); (cx x +. 0.13, cz y +. 0.07);
              (cx x -. 0.05, cz y) ]
            (-0.26) (-0.2)
        end
      end
    done
  done;
  write_mesh "covered.glb" covered;
  part "covered" "plastic" (0.18, 0.545, 0.341) (Some "scene");
  write_mesh "open_tiles.glb" open_tiles;
  part "open_tiles" "matte" (0.05, 0.3, 0.08) (Some "scene");
  let pip_colors =
    [ (1., 1., 0.); (1., 0.647, 0.); (1., 0.271, 0.); (1., 0., 0.) ] in
  List.iteri (fun k color ->
    let name = Printf.sprintf "pips_%d" (k + 1) in
    write_mesh (name ^ ".glb") pips.(k);
    part name "neon" color (Some "scene")) pip_colors;
  write_mesh "flag_poles.glb" poles;
  part "flag_poles" "matte" (0.9, 0.9, 0.9) (Some "flags");
  write_mesh "flags.glb" flags;
  part "flags" "plastic" (0.9, 0.1, 0.1) (Some "flags");
  let oc = open_out (Filename.concat dir "showcase_mines.humanoc") in
  let line fmt = Printf.fprintf oc (fmt ^^ "\n") in
  output_string oc
    (String.sub project_header 1 (String.length project_header - 1));
  line "schema=humanoc-project/1";
  line "character_id=612";
  line "topology=bevy-showcase-mines/1";
  line "params_hash=showcase_mines";
  line "height=1";
  line "rig=custom";
  line "ground=false";
  line "background=0.04,0.12,0.05";
  line "bone=scene:-:0,0,-2.8:0,0,2.8";
  line "bone=flags:scene:0,0,-2.8:0,0,2.8";
  line "clip=flags";
  line "clipdecl=flags:5";
  line "clippose=flags:flags:0,0,-3:0,0,3";
  line "camera=0,-10.5,2.6:0,0,0:45";
  line "light=area:0,-7,6:0,0,0:1,1,1:700:8,5";
  line "light=point:-4,-5,4:1,1,1:300:0.1";
  List.iter (fun (name, mat, r, g, b, bone) ->
    match bone with
    | None -> line "part=%s:%s.glb:%s:%.4g,%.4g,%.4g" name name mat r g b
    | Some bn ->
        line "part=%s:%s.glb:%s:%.4g,%.4g,%.4g:%s" name name mat r g b bn)
    (List.rev !parts);
  close_out oc;
  Printf.printf "showcase_mines: %d parts + humanoc written\n"
    (List.length !parts)
