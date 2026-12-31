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
   reveal computed in gen.ml. Parts are GLB via tools/hb_geometry.ml (hb_geometry).
   EXCLUDED (registered): all Bevy UI nodes/text/buttons,
   flag.png texture, title/counter/overlay text.
   BLOCKED: pointer reveal/flag, hover, difficulty menu,
   win/lose state -- frozen mid-game board. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/stroke_scene.ml";;

let dir = Filename.dirname Sys.argv.(0)

(* Geometry via hb_geometry (hb_cli geometry): each primitive
   added to a mesh is recorded as a piece spec (centre/size in
   scene Z-up coords) and write_mesh generates it with the
   matching hb_geometry builder -- cuboid / ellipsoid
   (sphere-uv under scale) / cylinder / polygon prism
   (extrusion profile=polygon). bob verify requires pieces = 1
   per part, so multi-piece meshes split into <prefix>_NNN.glb
   parts; part() below expands the registration to match
   (split_registry). No mesh data is generated in OCaml. *)
type vec = float * float * float
type piece =
  | Box of vec * vec
  | Ellipsoid of vec * vec
  | Cylinder of vec * float * float
  | Prism of (float * float) list * float * float
type mesh = { mutable pieces : piece list }

let new_mesh () = { pieces = [] }
let add_piece m p = m.pieces <- p :: m.pieces
let add_box m centre size = add_piece m (Box (centre, size))
let add_ellipsoid m centre radii =
  add_piece m (Ellipsoid (centre, radii))
let add_cylinder m centre r h = add_piece m (Cylinder (centre, r, h))
let add_prism m pts y0 y1 = add_piece m (Prism (pts, y0, y1))

let split_registry : (string * int) list ref = ref []

let write_piece path = function
  | Box (centre, size) -> Hb_geometry.box_scene path centre size 0.
  | Ellipsoid (centre, radii) ->
      Hb_geometry.ellipsoid_scene path centre radii 20 14
  | Cylinder (centre, r, h) ->
      Hb_geometry.cylinder_scene path centre r h 24
  | Prism (pts, y0, y1) -> Hb_geometry.prism_scene path pts y0 y1

(* Remove <prefix>_NNN.glb with NNN >= keep: numbering from an
   older gen (different part count) must not linger and get staged
   beside the extract, masking a missing/renumbered part. *)
let remove_stale_split prefix keep =
  let pre = prefix ^ "_" in
  Array.iter (fun f ->
    if String.length f > String.length pre + 4
       && String.sub f 0 (String.length pre) = pre
       && Filename.check_suffix f ".glb" then begin
      let num =
        String.sub f (String.length pre)
          (String.length f - String.length pre - 4) in
      match int_of_string_opt num with
      | Some i when i >= keep ->
          Sys.remove (Filename.concat dir f)
      | _ -> ()
    end) (Sys.readdir dir)

let write_mesh file m =
  let prefix =
    if Filename.check_suffix file ".glb"
    then Filename.chop_suffix file ".glb" else file in
  let pieces = List.rev m.pieces in
  if pieces = [] then
    failwith ("write_mesh " ^ file
              ^ ": empty mesh would register a part with no GLB");
  split_registry := (prefix, List.length pieces) :: !split_registry;
  (* A split mesh owns only <prefix>_NNN.glb; drop a stale unsplit
     <prefix>.glb from an older gen so staging copies exactly the
     referenced parts (no masked missing/renumbered GLB). *)
  if List.length pieces > 1 then begin
    let stale = Filename.concat dir file in
    if Sys.file_exists stale then Sys.remove stale
  end;
  remove_stale_split prefix (List.length pieces);
  List.iteri (fun i piece ->
    let name =
      if List.length pieces = 1 then file
      else Printf.sprintf "%s_%03d.glb" prefix i in
    write_piece (Filename.concat dir name) piece) pieces

(* ---- project assembly ---- *)
let parts = ref []
let part name mat (r, g, b) bone =
  let count =
    try List.assoc name !split_registry with Not_found -> 1 in
  if count = 0 then
    failwith ("part " ^ name ^ ": zero pieces, no GLB generated");
  if count = 1 then
    parts := (name, mat, r, g, b, bone) :: !parts
  else
    for i = count - 1 downto 0 do
      parts := (Printf.sprintf "%s_%03d" name i, mat, r, g, b, bone)
        :: !parts
    done

(* Deterministic splitmix64 stream (bloom_3d / decal precedent),
   seeded 20261230. OCaml Random draws are version-dependent: gen.ml run
   under another OCaml rewrote the .humanoc with different values
   and broke Extract equivalence against main.rt. This explicit
   stream is identical on every OCaml; main.rt freezes its draws
   (%.4g) in the same order. *)
let rng_state = ref 20261230L
let rand01 () =
  let open Int64 in
  rng_state := add !rng_state 0x9E3779B97F4A7C15L;
  let h = ref !rng_state in
  h := mul (logxor !h (shift_right_logical !h 30)) 0xBF58476D1CE4E5B9L;
  h := mul (logxor !h (shift_right_logical !h 27)) 0x94D049BB133111EBL;
  h := logxor !h (shift_right_logical !h 31);
  float_of_int (to_int (logand !h 0xffffffL)) /. 16777216.
let rand_float bound = bound *. rand01 ()
let rand_int bound = int_of_float (float bound *. rand01 ())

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
  let w = 20 and h = 15 and nmines = 50 in
  let mined = Array.make_matrix h w false in
  let placed = ref 0 in
  while !placed < nmines do
    let x = rand_int w and y = rand_int h in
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
          (* Line4 redo: readable seven-segment digit (upstream
             danger number text) instead of pip count. Segments
             a b c d e f g; digit 0.15 wide x 0.23 tall. *)
          let m = pips.(min c 4 - 1) in
          let segs = match min c 8 with
            | 1 -> [1;2] | 2 -> [0;1;6;4;3] | 3 -> [0;1;6;2;3]
            | 4 -> [5;6;1;2] | 5 -> [0;5;6;2;3]
            | 6 -> [0;5;6;4;2;3] | 7 -> [0;1;2]
            | _ -> [0;1;2;3;4;5;6] in
          let (ox, oz) = (cx x, cz y) in
          List.iter (fun s ->
            let (dx, dz, sx, sz) = match s with
              | 0 -> (0., 0.1, 0.15, 0.035)
              | 3 -> (0., -0.1, 0.15, 0.035)
              | 6 -> (0., 0., 0.15, 0.035)
              | 5 -> (-0.06, 0.05, 0.035, 0.1)
              | 1 -> (0.06, 0.05, 0.035, 0.1)
              | 4 -> (-0.06, -0.05, 0.035, 0.1)
              | _ -> (0.06, -0.05, 0.035, 0.1) in
            add_box m (ox +. dx, -0.1, oz +. dz) (sx, 0.05, sz))
            segs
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
  part "covered" "matte" (0.18, 0.545, 0.341) (Some "scene");
  write_mesh "open_tiles.glb" open_tiles;
  part "open_tiles" "matte" (0.05, 0.3, 0.08) (Some "scene");
  let pip_colors =
    [ (1., 1., 0.); (1., 0.647, 0.); (1., 0.271, 0.); (1., 0., 0.) ] in
  (* A danger class with no revealed cell (e.g. no adjacent >= 4)
     has no pips: skip it entirely instead of registering a part
     whose GLB is never generated. Same for flags if none placed. *)
  List.iteri (fun k color ->
    let name = Printf.sprintf "pips_%d" (k + 1) in
    if pips.(k).pieces <> [] then begin
      write_mesh (name ^ ".glb") pips.(k);
      part name "neon" color (Some "scene")
    end else begin
      remove_stale_split name 0;
      let stale = Filename.concat dir (name ^ ".glb") in
      if Sys.file_exists stale then Sys.remove stale
    end) pip_colors;
  if poles.pieces <> [] then begin
    write_mesh "flag_poles.glb" poles;
    part "flag_poles" "matte" (0.9, 0.9, 0.9) (Some "flags")
  end;
  if flags.pieces <> [] then begin
    write_mesh "flags.glb" flags;
    part "flags" "matte" (0.9, 0.1, 0.1) (Some "flags")
  end;
  let label name mat (r, g, b) bone (x, y, z) s str =
    let before = Stroke_scene.count () in
    Stroke_scene.text name (x, y, z) (s, 0., 0.) (0., 0., s)
      (s *. 0.16) str;
    for i = before + 1 to Stroke_scene.count () do
      part (Printf.sprintf "%s_%d" name i) mat (r, g, b) bone
    done in
  label "lbl" "matte" (1.0, 1.0, 1.0) (Some "scene")
    (-3.6, -0.4, 3.05) 0.28 "MINES";
  label "lbl" "matte" (1.0, 0.85, 0.2) (Some "scene")
    (2.9, -0.4, 3.05) 0.28 "50";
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
  line "background=0,0.35,0";
  line "bone=scene:-:0,0,-2.8:0,0,2.8";
  line "bone=flags:scene:0,0,-2.8:0,0,2.8";
  line "clip=flags";
  line "clipdecl=flags:5";
  line "clippose=flags:flags:0,0,-3:0,0,3";
  line "camera=0,-8.6,0.75:0,0,0.42:45";
  line "light=area:0,-11,1:0,0,0:1,1,1:1400:12,8";
  line "light=point:-4,-5,4:1,1,1:80:0.1";
  List.iter (fun (name, mat, r, g, b, bone) ->
    match bone with
    | None -> line "part=%s:%s.glb:%s:%.4g,%.4g,%.4g" name name mat r g b
    | Some bn ->
        line "part=%s:%s.glb:%s:%.4g,%.4g,%.4g:%s" name name mat r g b bn)
    (List.rev !parts);
  close_out oc;
  Printf.printf "showcase_mines: %d parts + humanoc written\n"
    (List.length !parts)
