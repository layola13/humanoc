(* human_expression: expression morph linkage on the one skin
   (line 6; AGENTS.md: no cut, no CSG, brow/eyelid/lip form ON
   the skin via morph, only eyeball/teeth/hair are slots).
   A (left)  expression/smile=0.9, B (right) expression/anger=0.9
   (hb_cli skin_morph presets: linked brow+eyelid+lip CC0 unit /
   detail morphs), same neutral macro params so the expression
   is the only difference. Slots re-fit per variant to the
   morphed skin landmarks measured from the baked body GLB:
   eyeball centre from the eye-rim front, teeth arch behind the
   measured lip front, groom hair rigidly shifted onto the
   measured cranium (strand roots not re-solved: registered).
   FIT measurements print each run; implausible fails loud.
   Env: HUMANOC_EXPR_A/B macro, HUMANOC_EXPR_MORPH_A/B morph
   (merged over presets, hb_cli validates loudly).
   CC0 data read-only: $MPFB_DATA or ~/workspace/refs/mpfb2/
   src/mpfb/data. Generated .glb/.png gitignored. *)
#use "../../tools/glb.ml";;

let fail fmt =
  Printf.ksprintf
    (fun msg -> prerr_endline ("human_expression gen: " ^ msg); exit 1)
    fmt

let getenv_nonempty key =
  match Sys.getenv_opt key with
  | Some value when value <> "" -> Some value
  | _ -> None

let hb_cli () =
  match getenv_nonempty "HB_CLI" with
  | Some path -> path
  | None ->
      let path = "../../build/hb_cli" in
      if Sys.file_exists path then path
      else fail "hb_cli not found at %s (build: ocaml tools/build.ml)" path

(* Sentinel: the base mesh solve-human reads first. Checking it
   here turns a missing data tree into one clear gen error
   naming $MPFB_DATA, instead of an hb_cli file-not-found on a
   hardcoded path (run 38: workflow name registry missed this
   example, so $MPFB_DATA was unset on the runner). *)
let data_dir () =
  let usable dir = Sys.file_exists (dir ^ "/3dobjs/base.obj") in
  match getenv_nonempty "MPFB_DATA" with
  | Some dir ->
      if usable dir then dir
      else
        fail "$MPFB_DATA=%s has no 3dobjs/base.obj (point it at \
              the mpfb2 CC0 data directory, src/mpfb/data)" dir
  | None ->
      (match getenv_nonempty "HOME" with
       | Some home ->
           let local = home ^ "/workspace/refs/mpfb2/src/mpfb/data" in
           if usable local then local
           else
             fail "mpfb2 CC0 data not found: set $MPFB_DATA to \
                   the data directory (src/mpfb/data); local \
                   default %s does not exist" local
       | None -> fail "set $MPFB_DATA to the mpfb2 CC0 data directory")

let run argv =
  let command = String.concat " " (List.map Filename.quote argv) in
  Printf.printf "+ %s\n%!" command;
  match Sys.command command with
  | 0 -> ()
  | code -> fail "hb_cli %s failed (exit %d)" (List.nth argv 1) code

let merge preset env =
  match Sys.getenv_opt env with
  | None -> preset
  | Some override -> preset ^ "," ^ override

type vec = float * float * float

(* ---------- GLB read (hb_cli/glb.ml layout asserted) ---------- *)

(* float32 POSITION+NORMAL(+TEXCOORD_0), uint32 indices, in that
   bin order. Returns scene-frame (pos,normal) array + triangles.
   Anything else fails loudly: format drift must surface. *)
let read_glb path : (vec * vec) array * (int * int * int) list =
  let ic =
    try open_in_bin path
    with Sys_error msg -> fail "cannot open part %s: %s" path msg
  in
  let len = in_channel_length ic in
  let buf = Bytes.create len in
  really_input ic buf 0 len;
  close_in ic;
  let u32 off =
    Char.code (Bytes.get buf off)
    lor (Char.code (Bytes.get buf (off + 1)) lsl 8)
    lor (Char.code (Bytes.get buf (off + 2)) lsl 16)
    lor (Char.code (Bytes.get buf (off + 3)) lsl 24)
  in
  if len < 20 || Bytes.sub_string buf 0 4 <> "glTF" || u32 4 <> 2
     || u32 8 <> len then
    fail "%s: not a GLB v2 file of its stated length" path;
  let json_len = u32 12 in
  if Bytes.sub_string buf 16 4 <> "JSON" then
    fail "%s: first chunk is not JSON" path;
  let json = Bytes.sub_string buf 20 json_len in
  let bin = 20 + json_len + 8 in
  let counts =
    let needle = "\"count\":" in
    let nlen = String.length needle and jlen = String.length json in
    let rec scan i acc =
      if i + nlen > jlen then List.rev acc
      else if String.sub json i nlen = needle then begin
        let j = ref (i + nlen) in
        while !j < jlen && json.[!j] >= '0' && json.[!j] <= '9' do
          incr j
        done;
        scan !j
          (int_of_string (String.sub json (i + nlen) (!j - i - nlen)) :: acc)
      end
      else scan (i + 1) acc
    in
    scan 0 []
  in
  let has_uv =
    let needle = "TEXCOORD_0" in
    let nlen = String.length needle and jlen = String.length json in
    let rec scan i =
      i + nlen <= jlen
      && (String.sub json i nlen = needle || scan (i + 1))
    in
    scan 0
  in
  let (nv, nidx) =
    match counts with
    | [ nv; _; nidx ] when not has_uv -> (nv, nidx)
    | [ nv; _; _; nidx ] when has_uv -> (nv, nidx)
    | _ -> fail "%s: unexpected accessor counts (format drift)" path
  in
  let f32 off = Int32.float_of_bits (Int32.of_int (u32 off)) in
  let scene off =
    (* glTF (x, up, -front) -> scene (x, front, up) *)
    (f32 off, -.f32 (off + 8), f32 (off + 4))
  in
  let verts =
    Array.init nv (fun k ->
        (scene (bin + k * 12), scene (bin + nv * 12 + k * 12)))
  in
  let idx_off = bin + nv * 24 + (if has_uv then nv * 8 else 0) in
  let tris =
    List.init (nidx / 3) (fun t ->
        ( u32 (idx_off + t * 12),
          u32 (idx_off + t * 12 + 4),
          u32 (idx_off + t * 12 + 8) ))
  in
  (verts, tris)

(* ---------- small mesh builders (slot geometry) ---------- *)

let pi = 4.0 *. atan 1.0

(* UV sphere, scene frame, outward winding. *)
let sphere (cx, cy, cz) r =
  let rings = 14 and segs = 20 in
  let verts = ref [] and tris = ref [] in
  for i = 0 to rings do
    let phi = pi *. float i /. float rings in
    for j = 0 to segs - 1 do
      let theta = 2.0 *. pi *. float j /. float segs in
      let n =
        ( sin phi *. cos theta,
          sin phi *. sin theta,
          cos phi )
      in
      let (nx, ny, nz) = n in
      verts := ((cx +. r *. nx, cy +. r *. ny, cz +. r *. nz), n) :: !verts
    done
  done;
  let verts = Array.of_list (List.rev !verts) in
  let idx i j = i * segs + (j mod segs) in
  for i = 0 to rings - 1 do
    for j = 0 to segs - 1 do
      tris :=
        (idx i j, idx (i + 1) j, idx (i + 1) (j + 1))
        :: (idx i j, idx (i + 1) (j + 1), idx i (j + 1)) :: !tris
    done
  done;
  (Array.to_list verts, !tris)

(* Closed lens facing -Y (camera/front): domed front fan +
   flat back fan + rim wall, watertight (verify rejects open
   discs). Back sits inside the sclera sphere. *)
let disc (cx, cy, cz) r dome =
  let segs = 24 in
  let back_y = cy +. 0.002 in
  let verts = ref [] in
  for j = segs - 1 downto 0 do
    let theta = 2.0 *. pi *. float j /. float segs in
    verts :=
      ((cx +. r *. cos theta, cy, cz +. r *. sin theta), (0.0, -1.0, 0.0))
      :: ((cx +. r *. cos theta, back_y, cz +. r *. sin theta),
          (0.0, 1.0, 0.0))
      :: !verts
  done;
  let verts =
    ((cx, cy -. dome, cz), (0.0, -1.0, 0.0))
    :: ((cx, back_y, cz), (0.0, 1.0, 0.0))
    :: !verts
  in
  (* front rim 2+2j, back rim 3+2j *)
  let tris = ref [] in
  for j = 0 to segs - 1 do
    let j1 = (j + 1) mod segs in
    tris :=
      (0, 2 + 2 * j1, 2 + 2 * j)
      :: (1, 3 + 2 * j, 3 + 2 * j1)
      :: (2 + 2 * j, 2 + 2 * j1, 3 + 2 * j1)
      :: (2 + 2 * j, 3 + 2 * j1, 3 + 2 * j)
      :: !tris
  done;
  (verts, List.map (fun (a, b, c) -> (a, c, b)) !tris)

(* Teeth/gum arch: one continuous arc band (verify rejects
   multi-piece parts), scalloped free edge reads as teeth.
   Front radius [radius], back radius+depth, z_top..z_bot with
   [scallop] alternating on the free (bottom if scallop>0 for
   upper, top if scallop<0 for lower) edge. Watertight. *)
let arch cx cy_arc z_top z_bot radius depth scallop =
  let n = 40 in
  let verts = ref [] in
  for i = 0 to n do
    let ang = -0.80 +. 1.60 *. float i /. float n in
    let s = sin ang and c = cos ang in
    let wave =
      if i mod 4 = 0 then abs_float scallop else 0.0
    in
    let zt = if scallop < 0.0 then z_top -. wave else z_top in
    let zb = if scallop > 0.0 then z_bot +. wave else z_bot in
    let nrm = (s, -.c, 0.0) in
    (* front-top, front-bot, back-top, back-bot *)
    verts :=
      ((cx +. radius *. s, cy_arc -. radius *. c, zt), nrm)
      :: ((cx +. radius *. s, cy_arc -. radius *. c, zb), nrm)
      :: ((cx +. (radius +. depth) *. s,
           cy_arc -. (radius +. depth) *. c, zt), nrm)
      :: ((cx +. (radius +. depth) *. s,
           cy_arc -. (radius +. depth) *. c, zb), nrm)
      :: !verts
  done;
  let verts = List.rev !verts in
  let tris = ref [] in
  let quad a b c d = tris := (a, b, c) :: (a, c, d) :: !tris in
  for i = 0 to n - 1 do
    let a = 4 * i and b = 4 * (i + 1) in
    quad a b (b + 1) (a + 1); (* front *)
    quad (a + 2) (a + 3) (b + 3) (b + 2); (* back *)
    quad a (a + 2) (b + 2) b; (* top *)
    quad (a + 1) (b + 1) (b + 3) (a + 3) (* bottom *)
  done;
  quad 0 1 3 2;
  let e = 4 * n in
  quad e (e + 2) (e + 3) (e + 1);
  (verts, !tris)

(* Hair cap: closed ellipsoid dome under the groom strands
   (hair slot; strand locks alone leave scalp showing at the
   crown). Front edge higher (forehead open), back/sides lower.
   Bottom fan closes it watertight inside the head. *)
let dome (cx, cy, cz) (rx, ry, rz) =
  let rings = 12 and segs = 28 in
  let verts = ref [] in
  for j = 0 to segs - 1 do
    let theta = 2.0 *. pi *. float j /. float segs in
    let phi_max = 1.55 +. 0.45 *. sin theta in
    for i = 1 to rings do
      let phi = phi_max *. float i /. float rings in
      let p =
        ( cx +. rx *. sin phi *. cos theta,
          cy +. ry *. sin phi *. sin theta,
          cz +. rz *. cos phi )
      in
      verts := (p, (sin phi *. cos theta, sin phi *. sin theta, cos phi))
        :: !verts
    done
  done;
  let verts =
    ((cx, cy, cz -. 0.02), (0.0, 0.0, -1.0))
    :: ((cx, cy, cz +. rz), (0.0, 0.0, 1.0))
    :: List.rev !verts
  in
  (* vertex 2 + j*rings + (i-1), i in 1..rings; 0=bottom,1=top *)
  let idx j i = 2 + (j mod segs) * rings + (i - 1) in
  let tris = ref [] in
  for j = 0 to segs - 1 do
    tris := (1, idx (j + 1) 1, idx j 1) :: !tris;
    for i = 1 to rings - 1 do
      tris :=
        (idx j i, idx (j + 1) i, idx (j + 1) (i + 1))
        :: (idx j i, idx (j + 1) (i + 1), idx j (i + 1)) :: !tris
    done;
    tris := (0, idx j rings, idx (j + 1) rings) :: !tris
  done;
  (verts, List.map (fun (a, b, c) -> (a, c, b)) !tris)

(* ---------- landmark measurement on the morphed skin ---------- *)

let front_min verts off xlo xhi zlo zhi =
  let best = ref infinity in
  Array.iter
    (fun ((x, y, z), _) ->
       let rx = x -. off in
       if rx >= xlo && rx <= xhi && z >= zlo && z <= zhi && y < !best
       then best := y)
    verts;
  if !best = infinity then fail "landmark window empty (skin drift?)";
  !best

let fit_variant hb_cli data label morph morph_env off =
  let body_out = "body_" ^ label ^ ".glb" in
  let base =
    [ hb_cli; "solve-human"; "--data"; data; "--out"; body_out;
      "--params";
      merge "gender=0.5,age=0.5,muscle=0.5,weight=0.5,height=0.5"
        ("HUMANOC_EXPR_" ^ String.uppercase_ascii label);
      "--morph"; merge morph morph_env;
      "--uv"; "--offset-x"; Printf.sprintf "%g" off;
      "--label"; label ]
  in
  run (if label = "a" then base @ [ "--skin-out"; "skin.png" ] else base);
  let (verts, _) = read_glb body_out in
  let height =
    Array.fold_left (fun m ((_, _, z), _) -> max m z) 0.0 verts
  in
  let sc = height /. 1.676 in
  (* Eye rim front per side + lip front, from morphed skin. *)
  let rim_l =
    front_min verts off 0.018 0.048 (1.53 *. sc) (1.56 *. sc)
  in
  let rim_r =
    front_min verts off (-0.048) (-0.018) (1.53 *. sc) (1.56 *. sc)
  in
  let lip_y = front_min verts off (-0.022) 0.022 (1.465 *. sc) (1.495 *. sc) in
  (* Cranium bbox (head band) for the hair shift. *)
  let (clo, chi) =
    Array.fold_left
      (fun ((lx, ly, lz), (hx, hy, hz)) ((x, y, z), _) ->
         if z > 1.48 *. sc && abs_float (x -. off) < 0.095 then
           ( (min lx x, min ly y, min lz z),
             (max hx x, max hy y, max hz z) )
         else ((lx, ly, lz), (hx, hy, hz)))
      ((infinity, infinity, infinity), (neg_infinity, neg_infinity, neg_infinity))
      verts
  in
  let (_, clo_y, _) = clo and (chi_x, chi_y, chi_z) = chi in
  let (clo_x, _, _) = clo in
  let cranium_cy = (clo_y +. chi_y) /. 2.0 in
  (* Eyeball slot: sclera sphere + iris + pupil per side. *)
  let eye_r = 0.0115 *. sc in
  let proud = ref 0.0 in
  List.iter
    (fun (side, sgn, rim) ->
       let cx = off +. sgn *. 0.032 *. sc in
       let cy = rim +. 0.0115 *. sc in
       let cz = 1.545 *. sc in
       proud := (rim -. (cy -. eye_r)) *. 1000.0;
       let (v, t) = sphere (cx, cy, cz) eye_r in
       Glb.write (Printf.sprintf "sclera_%s_%s.glb" label side) v t;
       let (v, t) =
         disc (cx, cy -. eye_r *. 0.95, cz) (0.0058 *. sc) (0.0012 *. sc)
       in
       Glb.write (Printf.sprintf "iris_%s_%s.glb" label side) v t;
       let (v, t) =
         disc (cx, cy -. eye_r *. 0.98, cz) (0.0026 *. sc) (0.0006 *. sc)
       in
       Glb.write (Printf.sprintf "pupil_%s_%s.glb" label side) v t)
    [ ("l", 1.0, rim_l); ("r", -1.0, rim_r) ];
  if !proud < -2.0 || !proud > 2.0 then
    fail "variant %s eyeball proud %.1fmm outside -2..2" label !proud;
  (* Teeth slot: upper/lower arch + gum, front behind lip front. *)
  let teeth_front = lip_y +. 0.018 *. sc in
  let radius = 0.021 *. sc in
  let cy_arc = teeth_front +. radius in
  let write_arch name z_top z_bot r d scallop =
    let (v, t) = arch off cy_arc z_top z_bot r d scallop in
    Glb.write name v t
  in
  write_arch ("teeth_upper_" ^ label ^ ".glb") (1.488 *. sc)
    (1.478 *. sc) radius (0.006 *. sc) (0.0018 *. sc);
  write_arch ("teeth_lower_" ^ label ^ ".glb") (1.476 *. sc)
    (1.466 *. sc) radius (0.005 *. sc) (-0.0015 *. sc);
  write_arch ("gum_upper_" ^ label ^ ".glb") (1.494 *. sc)
    (1.487 *. sc) (radius -. 0.002 *. sc) (0.009 *. sc) 0.0;
  write_arch ("gum_lower_" ^ label ^ ".glb") (1.467 *. sc)
    (1.461 *. sc) (radius -. 0.002 *. sc) (0.008 *. sc) 0.0;
  let teeth_gap = (teeth_front -. lip_y) *. 1000.0 in
  if teeth_gap < 4.0 || teeth_gap > 22.0 then
    fail "variant %s teeth gap %.1fmm outside 4..22" label teeth_gap;
  (* Hair slot: groom-bake, rigid shift onto measured cranium.
     Groom scalp centre is (offset, 0, 1.45), radii z 115mm. *)
  let raw = "hair_" ^ label ^ "_raw.glb" in
  run
    [ hb_cli; "groom-bake"; "--out"; raw;
      "--params"; "length=90,density=8800,frizz=14,seed=42";
      "--offset-x"; Printf.sprintf "%g" off; "--label"; label ];
  let (hv, ht) = read_glb raw in
  let dy = cranium_cy in
  let dz = chi_z -. 0.115 -. 1.45 in
  let hv =
    Array.to_list
      (Array.map (fun ((x, y, z), n) -> ((x, y +. dy, z +. dz), n)) hv)
  in
  Glb.write ("hair_" ^ label ^ ".glb") hv ht;
  Sys.remove raw;
  let (v, t) =
    dome (off, cranium_cy +. 0.005, chi_z -. 0.106)
      (0.087 *. sc, 0.101 *. sc, 0.114 *. sc)
  in
  Glb.write ("hair_cap_" ^ label ^ ".glb") v t;
  Printf.printf
    "FIT variant=%s height=%.3f rim_l=%.4f rim_r=%.4f lip=%.4f \
     cornea_proud=%.1fmm teeth_gap=%.1fmm cranium_w=%.0fmm \
     cranium_d=%.0fmm hair_shift=(0,%.3f,%.3f)\n%!"
    label height rim_l rim_r lip_y !proud teeth_gap
    ((chi_x -. clo_x) *. 1000.0) ((chi_y -. clo_y) *. 1000.0) dy dz

let () =
  let hb_cli = hb_cli () in
  let data = data_dir () in
  fit_variant hb_cli data "a" "expression/smile=0.9"
    "HUMANOC_EXPR_MORPH_A" (-0.34);
  fit_variant hb_cli data "b" "expression/anger=0.9"
    "HUMANOC_EXPR_MORPH_B" 0.34;
  run
    [ hb_cli; "geometry"; "cuboid"; "--out"; "ground.glb";
      "--params"; "size=40:0.02:40"; "--center"; "0,-0.01,0" ]
