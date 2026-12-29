(* Clothing wiring (line 8): mhclo garment fitting end to end.

   What this is: one fitted garment bound to a slim body A with
   mhclo anchors, then re-posed onto a heavier/muscled body B by
   the same anchors, baked to GLB parts for
   examples/clothing/clothing.humanoc. Both bodies stand in one
   scene wearing the same garment, so the transfer is measurable
   in one frame: gen prints bind-distance stats, the round-trip
   error on A, the signed garment-to-skin distance on B (negative
   = skin poking through), and the torso-width widening A -> B.

   Bodies come from hb_cli solve-human (Rattle: hb_domain
   macro_solve + morph_blend + glb_bake); this glue spawns it for
   A and B and reads the baked body GLB back (positions + tris)
   to fit against. No macro solving or morph blending lives in
   OCaml any more. hb_cli location: $HB_CLI, else
   ../../build/hb_cli relative to this directory (cwd when
   tools/humanoc.ml runs gen.ml); a missing/stale binary fails
   loudly, never falls back to a local reimplementation.

   Garment: the CC0 data tree ships no .mhclo/garment asset
   (checked), so the authored garment is derived from the mpfb2
   CC0 `helper-tights` shell -- MakeHuman's clothing-fitting
   proxy surface, authored just outside the skin over
   torso/arms/legs. Derivation (registered approximation, a real
   authored .mhclo garment would replace it): helper verts are
   bbox-normalised from the base body onto bind body A (coverage
   landmarks align despite the height difference), projected to
   A's surface, and pushed back out along the surface normal by
   their original stand-off over the base body, clamped to
   [2, 30] mm (clamp count printed). That authored shell is then
   bound with genuine mhclo anchors and transferred to B.

   Fitting semantics mirror crates/hb_plugins_clothing/src/
   mhclo.rt + bake.rt, which are the authority -- hb_cli exposes
   no clothing command yet, so the Rattle fitter is not yet wired
   into the project build path (registered next step; this
   example does not fake that wiring). Mirrored exactly: anchor
   = {body triangle, barycentric weights, offset in triangle
   frame (tangent, bitangent, normal)}, nearest-triangle bind,
   epsilon barycentric clamp+renormalise (gross corruption fails
   loudly), ease added along the frame normal, delete-verts
   hiding covered skin. Nearest-triangle search is
   grid-accelerated but exact: the grid only prunes triangles
   provably farther than the search radius, with a brute-force
   fallback (mhclo.rt's registered P2 grid).

   Approximations / blocked, registered not hidden:
   - Fitted shell only: no pattern drafting, seams, or cloth
     simulation. Those are deferred (garment.rt DEFERRED_CLOTH)
     and blocked on bob having no cloth surface (bob_drive.rt:
     14 deferred templates + dynamics blocked; template
     selection unwired in Extract/project schema; ease wired
     via this example's bake -> GLB -> load()).
   - Authored shell derived by projection as above, not a
     drafted pattern; loose hems far from skin follow their
     anchor patch rigidly (bind max distance flags the reach).
   - Delete-verts are derived here (body verts within 10 mm of
     the authored garment) where .mhclo carries them as
     authored data. bake.rt drops their faces; this example
     recesses them 15 mm along -normal instead, because bob
     Verify requires every part watertight/single-component
     and a face-dropped body is neither. Same visual intent
     (covered skin cannot poke through), registered deviation.
   - The garment part is solidified for the same Verify rule:
     inner shell at ease, outer shell at ease+2 mm (fabric
     thickness), boundary loops stitched. The mhclo surface is
     the inner shell; the outer is a normal offset of it.
   - No skeleton/bind: rig=none, morph-baked bodies; garment
     re-posing across animation clips is not wired.

   Data (CC0 only, read-only, never copied into this repo):
     $MPFB_DATA/3dobjs/base.obj   (helper-tights + base body)
   plus whatever solve-human reads from the same tree.
   Default $MPFB_DATA = ~/workspace/refs/mpfb2/src/mpfb/data.
   GPL code: none read/copied.

   Parameters: A gender=0 age=0.5 muscle=0.15 weight=0.1
   height=0.42; B same except muscle=0.9 weight=0.9 (transfer
   isolates muscle+weight). Ease (stand-off added on apply,
   metres) defaults to 0.004; override HUMANOC_CLOTHING_EASE,
   out-of-range fails loudly.

   Coordinates: scene frame is metres, Z up, front toward -Y,
   feet on z=0 (solve-human's frame; base.obj decimetres Y-up
   are mapped (x, y, z) -> (0.1x, -0.1z, 0.1(y - ymin))).
   tools/glb.ml converts scene Z-up to glTF Y-up on write; the
   GLB reader below converts back. Parts are GLB, never OBJ.

   Run (cwd = this directory; tools/humanoc.ml does that on every
   build/render):  ocaml gen.ml
   Generated .glb parts are gitignored (examples/*/*.glb). *)
#use "../../tools/glb.ml";;

let fail fmt =
  Printf.ksprintf (fun msg -> prerr_endline ("clothing gen: " ^ msg); exit 1) fmt

type vec = float * float * float

let vsub (a, b, c) (d, e, f) : vec = (a -. d, b -. e, c -. f)
let vadd (a, b, c) (d, e, f) : vec = (a +. d, b +. e, c +. f)
let vmul s (a, b, c) : vec = (s *. a, s *. b, s *. c)
let vdot (a, b, c) (d, e, f) = a *. d +. b *. e +. c *. f

let vcross (a, b, c) (d, e, f) : vec =
  (b *. f -. c *. e, c *. d -. a *. f, a *. e -. b *. d)

let vlen2 v = vdot v v
let vlen v = sqrt (vlen2 v)

let vnorm what v =
  let l = vlen v in
  if l < 1e-12 then fail "%s: degenerate vector" what;
  vmul (1. /. l) v

(* ---------- hb_cli solve-human: bodies A and B ---------- *)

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
      else
        fail "hb_cli not found at %s (build: ocaml tools/build.ml \
              from repo root, or set $HB_CLI)" path

let data_dir () =
  match getenv_nonempty "MPFB_DATA" with
  | Some dir -> dir
  | None ->
      (match getenv_nonempty "HOME" with
       | Some home -> home ^ "/workspace/refs/mpfb2/src/mpfb/data"
       | None -> fail "set $MPFB_DATA to the mpfb2 CC0 data directory")

let run argv =
  let command = String.concat " " (List.map Filename.quote argv) in
  Printf.printf "+ %s\n%!" command;
  match Sys.command command with
  | 0 -> ()
  | code -> fail "hb_cli %s failed (exit %d)" (List.nth argv 1) code

(* Minimal GLB reader for hb_cli glb_bake output (one mesh,
   float32 POSITION+NORMAL, uint32 indices, BIN layout positions
   | normals | indices). Anything else fails loudly: format drift
   in glb_bake must surface here, not silently misread. Returns
   scene-frame positions and triangles. *)
let read_glb path : vec array * (int * int * int) list =
  let ic =
    try open_in_bin path
    with Sys_error msg -> fail "cannot open solved body %s: %s" path msg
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
  let bin_off = 20 + json_len in
  if bin_off + 8 > len || Bytes.sub_string buf (bin_off + 4) 4 <> "BIN\000"
  then fail "%s: second chunk is not BIN" path;
  let bin_len = u32 bin_off in
  let bin = bin_off + 8 in
  if bin + bin_len > len then fail "%s: BIN chunk overruns file" path;
  (* Extract every "<key>":<int> value in document order. *)
  let ints_of_key key =
    let needle = "\"" ^ key ^ "\":" in
    let nlen = String.length needle and jlen = String.length json in
    let rec scan i acc =
      if i + nlen > jlen then List.rev acc
      else if String.sub json i nlen = needle then begin
        let j = ref (i + nlen) in
        while !j < jlen && json.[!j] >= '0' && json.[!j] <= '9' do
          incr j
        done;
        if !j = i + nlen then fail "%s: bad %s value in GLB JSON" path key;
        scan !j (int_of_string (String.sub json (i + nlen) (!j - i - nlen)) :: acc)
      end
      else scan (i + 1) acc
    in
    scan 0 []
  in
  let counts = ints_of_key "count" in
  let offsets = ints_of_key "byteOffset" in
  let ctypes = ints_of_key "componentType" in
  let nv, nidx =
    match counts, offsets, ctypes with
    | [ nv; nv2; nidx ], [ 0; o1; o2 ], [ 5126; 5126; 5125 ]
      when nv = nv2 && nv > 0 && nidx > 0 && nidx mod 3 = 0
           && o1 = 12 * nv && o2 = 24 * nv
           && bin_len >= 24 * nv + 4 * nidx ->
        (nv, nidx)
    | _ ->
        fail "%s: unexpected GLB accessor layout (counts/offsets/types \
              drifted from hb_cli glb_bake)" path
  in
  let f32 off =
    let bits =
      Int32.logor (Int32.of_int (Char.code (Bytes.get buf off)))
        (Int32.logor
           (Int32.shift_left (Int32.of_int (Char.code (Bytes.get buf (off + 1)))) 8)
           (Int32.logor
              (Int32.shift_left
                 (Int32.of_int (Char.code (Bytes.get buf (off + 2)))) 16)
              (Int32.shift_left
                 (Int32.of_int (Char.code (Bytes.get buf (off + 3)))) 24)))
    in
    Int32.float_of_bits bits
  in
  (* glTF Y-up (x, y, z) -> scene Z-up (x, -z, y). *)
  let pos =
    Array.init nv (fun i ->
        let o = bin + 12 * i in
        (f32 o, -. f32 (o + 8), f32 (o + 4)))
  in
  let idx_off = bin + 24 * nv in
  let tris =
    List.init (nidx / 3) (fun t ->
        let o = idx_off + 12 * t in
        (u32 o, u32 (o + 4), u32 (o + 8)))
  in
  List.iter
    (fun (a, b, c) ->
       List.iter
         (fun i ->
            if i < 0 || i >= nv then
              fail "%s: triangle index %d out of range" path i)
         [ a; b; c ])
    tris;
  (pos, tris)

let solve_body hb_cli data label params out =
  run
    [ hb_cli; "solve-human"; "--data"; data; "--out"; out;
      "--params"; params; "--offset-x"; "0"; "--label"; label ];
  let mesh = read_glb out in
  (try Sys.remove out with Sys_error _ -> ());
  mesh

(* ---------- CC0 base mesh: helper-tights + base body ---------- *)

let require_file path =
  if not (Sys.file_exists path) then
    fail "CC0 data file missing: %s (set $MPFB_DATA; data is \
          read-only reference, not vendored)" path

(* All verts (scene frame) + body-group quads + helper-tights
   quads (the authored garment shell topology). Other
   helper/joint groups are rigging aids, not emitted. *)
let load_base dir =
  let path = dir ^ "/3dobjs/base.obj" in
  require_file path;
  let ic = open_in path in
  let verts = ref [] and body = ref [] and garment = ref [] in
  let group = ref "" in
  (try
     while true do
       let line = input_line ic in
       match String.split_on_char ' ' line with
       | [ "v"; x; y; z ] ->
           verts :=
             (float_of_string x, float_of_string y, float_of_string z)
             :: !verts
       | [ "g"; name ] -> group := name
       | "f" :: corners when !group = "body" || !group = "helper-tights" ->
           let idx =
             List.map
               (fun corner ->
                  match String.split_on_char '/' corner with
                  | v :: _ -> int_of_string v - 1
                  | [] -> fail "%s: bad face corner %S" path corner)
               corners
           in
           (match idx with
            | [ a; b; c; d ] ->
                if !group = "body" then body := (a, b, c, d) :: !body
                else garment := (a, b, c, d) :: !garment
            | _ -> fail "%s: %s face is not a quad: %s" path !group line)
       | _ -> ()
     done
   with End_of_file -> ());
  close_in ic;
  let verts = Array.of_list (List.rev !verts) in
  let body = List.rev !body and garment = List.rev !garment in
  if Array.length verts <> 19158 then
    fail "%s: %d verts, topology mpfb-base/1 pins 19158" path
      (Array.length verts);
  if List.length body <> 13378 then
    fail "%s: %d body faces, expected 13378" path (List.length body);
  if List.length garment <> 2650 then
    fail "%s: %d helper-tights faces, expected 2650" path
      (List.length garment);
  List.iter
    (fun (a, b, c, d) ->
       List.iter
         (fun i ->
            if i < 0 || i >= Array.length verts then
              fail "%s: face index %d out of range" path i)
         [ a; b; c; d ])
    (body @ garment);
  let ymin = ref infinity in
  List.iter
    (fun (a, b, c, d) ->
       List.iter
         (fun i ->
            let (_, y, _) = verts.(i) in
            ymin := min !ymin y)
         [ a; b; c; d ])
    body;
  let scene =
    Array.map
      (fun (x, y, z) -> (0.1 *. x, -0.1 *. z, 0.1 *. (y -. !ymin)))
      verts
  in
  (scene, body, garment)

(* ---------- mhclo mirror (authority: mhclo.rt + bake.rt) ------ *)

type tri = int * int * int

let tris_of_quads quads : tri list =
  List.concat_map (fun (a, b, c, d) -> [ (a, b, c); (a, c, d) ]) quads

(* Closest point on triangle abc to p, with barycentric weights
   (Ericson 5.1.5, same as mhclo.rt closest_on_tri). *)
let closest_on_tri p a b c : vec * (float * float * float) =
  let ab = vsub b a and ac = vsub c a and ap = vsub p a in
  let d1 = vdot ab ap and d2 = vdot ac ap in
  if d1 <= 0. && d2 <= 0. then (a, (1., 0., 0.))
  else
    let bp = vsub p b in
    let d3 = vdot ab bp and d4 = vdot ac bp in
    if d3 >= 0. && d4 <= d3 then (b, (0., 1., 0.))
    else
      let vc = d1 *. d4 -. d3 *. d2 in
      if vc <= 0. && d1 >= 0. && d3 <= 0. then
        let v = d1 /. (d1 -. d3) in
        (vadd a (vmul v ab), (1. -. v, v, 0.))
      else
        let cp = vsub p c in
        let d5 = vdot ab cp and d6 = vdot ac cp in
        if d6 >= 0. && d5 <= d6 then (c, (0., 0., 1.))
        else
          let vb = d5 *. d2 -. d1 *. d6 in
          if vb <= 0. && d2 >= 0. && d6 <= 0. then
            let w = d2 /. (d2 -. d6) in
            (vadd a (vmul w ac), (1. -. w, 0., w))
          else
            let va = d3 *. d6 -. d5 *. d4 in
            if va <= 0. && d4 -. d3 >= 0. && d5 -. d6 >= 0. then
              let w = (d4 -. d3) /. ((d4 -. d3) +. (d5 -. d6)) in
              (vadd b (vmul w (vsub c b)), (0., 1. -. w, w))
            else
              let denom = 1. /. (va +. vb +. vc) in
              let v = vb *. denom and w = vc *. denom in
              (vadd a (vadd (vmul v ab) (vmul w ac)), (1. -. v -. w, v, w))

(* mhclo.rt normalize_bary: epsilon clamp + renormalise, gross
   corruption is a loud error. *)
let normalize_bary (u, v, w) =
  let eps = 1e-4 in
  let finite x = classify_float x <> FP_nan && classify_float x <> FP_infinite in
  if not (finite u && finite v && finite w)
     || u < -.eps || v < -.eps || w < -.eps
     || abs_float (u +. v +. w -. 1.) > eps then
    fail "barycentric weights grossly invalid: %g %g %g" u v w;
  let clamp x = max 0. (min 1. x) in
  let (u, v, w) = (clamp u, clamp v, clamp w) in
  let s = u +. v +. w in
  if s <= 0. then fail "barycentric weights sum to %g" s;
  (u /. s, v /. s, w /. s)

(* Triangle frame (tangent, bitangent, normal), mhclo.rt tri_frame. *)
let tri_frame a b c : vec * vec * vec =
  let ab = vsub b a and ac = vsub c a in
  let n = vcross ab ac in
  if vlen2 n <= 1e-18 then fail "degenerate body triangle in garment fit";
  let normal = vnorm "tri normal" n in
  let tangent = vnorm "tri tangent" ab in
  let bitangent = vcross normal tangent in
  (tangent, bitangent, normal)

type anchor = {
  tri : int;
  bary : float * float * float;
  offset : vec;        (* frame coords; z = stand-off *)
  bind_distance : float;
  bind_normal : vec;   (* frame normal at bind, for the probe *)
}

(* Exact nearest-triangle search with a uniform grid prune:
   triangles are bucketed into every cell their bbox overlaps; a
   query visits cells overlapped by the box p +/- radius. Any
   triangle outside those cells is > radius from p, so a hit
   within radius is the exact nearest; otherwise brute force. *)
type tri_index = {
  pos : vec array;
  tris : tri array;
  cell : float;
  grid : (int * int * int, int list) Hashtbl.t;
  stamp : int array;
  mutable stamp_gen : int;
}

let build_index pos tris cell =
  let grid = Hashtbl.create 8192 in
  let cell_of v = int_of_float (floor (v /. cell)) in
  Array.iteri
    (fun ti (a, b, c) ->
       let (ax, ay, az) = pos.(a) and (bx, by, bz) = pos.(b)
       and (cx, cy, cz) = pos.(c) in
       for ix = cell_of (min ax (min bx cx)) to cell_of (max ax (max bx cx)) do
         for iy = cell_of (min ay (min by cy)) to cell_of (max ay (max by cy)) do
           for iz = cell_of (min az (min bz cz)) to cell_of (max az (max bz cz)) do
             let key = (ix, iy, iz) in
             let old = try Hashtbl.find grid key with Not_found -> [] in
             Hashtbl.replace grid key (ti :: old)
           done
         done
       done)
    tris;
  { pos; tris; cell; grid; stamp = Array.make (Array.length tris) 0;
    stamp_gen = 0 }

(* Nearest triangle to p: (tri index, surface point, bary, dist2).
   [radius] bounds the grid prune; exactness argument above. With
   [exact] false the search stays bounded: tri index -1 / dist2
   infinity means nothing within [radius] (the delete-verts
   threshold test needs no farther answer). *)
let nearest_tri idx radius exact p =
  let best = ref None and best_d2 = ref infinity in
  let consider ti =
    let (a, b, c) = idx.tris.(ti) in
    let (q, bary) = closest_on_tri p idx.pos.(a) idx.pos.(b) idx.pos.(c) in
    let d2 = vlen2 (vsub p q) in
    if d2 < !best_d2 then begin
      best_d2 := d2;
      best := Some (ti, q, bary)
    end
  in
  idx.stamp_gen <- idx.stamp_gen + 1;
  let gen = idx.stamp_gen in
  let cell_of v = int_of_float (floor (v /. idx.cell)) in
  let (px, py, pz) = p in
  for ix = cell_of (px -. radius) to cell_of (px +. radius) do
    for iy = cell_of (py -. radius) to cell_of (py +. radius) do
      for iz = cell_of (pz -. radius) to cell_of (pz +. radius) do
        match Hashtbl.find_opt idx.grid (ix, iy, iz) with
        | None -> ()
        | Some tis ->
            List.iter
              (fun ti ->
                 if idx.stamp.(ti) <> gen then begin
                   idx.stamp.(ti) <- gen;
                   consider ti
                 end)
              tis
      done
    done
  done;
  (match !best with
   | Some _ when !best_d2 <= radius *. radius -> ()
   | _ when not exact -> ()
   | _ ->
       (* Nothing provably nearest inside the radius: brute force
          the rest (exact mhclo.rt fit_anchor behaviour). *)
       Array.iteri
         (fun ti _ -> if idx.stamp.(ti) <> gen then consider ti)
         idx.tris);
  match !best with
  | Some (ti, q, bary) -> (ti, q, bary, !best_d2)
  | None when not exact -> (-1, p, (0., 0., 0.), infinity)
  | None -> fail "nearest_tri: empty triangle set"

(* mhclo.rt fit_anchor: bind one garment vertex to the body. *)
let fit_anchor body_idx p : anchor =
  let (ti, q, bary, d2) = nearest_tri body_idx 0.04 true p in
  let (a, b, c) = body_idx.tris.(ti) in
  let (tangent, bitangent, normal) =
    tri_frame body_idx.pos.(a) body_idx.pos.(b) body_idx.pos.(c)
  in
  let d = vsub p q in
  { tri = ti;
    bary = normalize_bary bary;
    offset = (vdot d tangent, vdot d bitangent, vdot d normal);
    bind_distance = sqrt d2;
    bind_normal = normal }

(* mhclo.rt apply_anchor: re-pose on a same-topology body, ease
   added along the frame normal. [pos]/[tris] are that body. *)
let apply_anchor pos tris anchor ease : vec =
  let (a, b, c) = tris.(anchor.tri) in
  let (u, v, w) = normalize_bary anchor.bary in
  let surface =
    vadd (vmul u pos.(a)) (vadd (vmul v pos.(b)) (vmul w pos.(c)))
  in
  let (tangent, bitangent, normal) = tri_frame pos.(a) pos.(b) pos.(c) in
  let (ox, oy, oz) = anchor.offset in
  vadd surface
    (vadd (vmul ox tangent)
       (vadd (vmul oy bitangent) (vmul (oz +. ease) normal)))

(* ---------- GLB part emission ---------- *)

(* Emit positions+tris (original vertex indices) as a GLB part:
   compact to referenced verts, smooth normals, x offset. *)
let emit_part path pos tris offset_x =
  let remap = Hashtbl.create 4096 in
  let order = ref [] in
  let intern i =
    match Hashtbl.find_opt remap i with
    | Some j -> j
    | None ->
        let j = Hashtbl.length remap in
        Hashtbl.add remap i j;
        order := i :: !order;
        j
  in
  let tris = List.map (fun (a, b, c) -> (intern a, intern b, intern c)) tris in
  let order = Array.of_list (List.rev !order) in
  let positions =
    Array.map
      (fun i ->
         let (x, y, z) = pos.(i) in
         (x +. offset_x, y, z))
      order
  in
  let normals = Array.make (Array.length positions) (0., 0., 0.) in
  List.iter
    (fun (a, b, c) ->
       let cr =
         vcross (vsub positions.(b) positions.(a))
           (vsub positions.(c) positions.(a))
       in
       List.iter (fun i -> normals.(i) <- vadd normals.(i) cr) [ a; b; c ])
    tris;
  let degenerate = ref 0 in
  let vertices =
    Array.to_list
      (Array.mapi
         (fun i p ->
            let n = normals.(i) in
            let l = vlen n in
            let normal =
              if l < 1e-12 then begin
                incr degenerate;
                (0., -1., 0.)
              end
              else vmul (1. /. l) n
            in
            (p, normal))
         positions)
  in
  Glb.write path vertices tris;
  (Array.length positions, List.length tris, !degenerate)

let bbox pos indices =
  let lo = ref (infinity, infinity, infinity)
  and hi = ref (neg_infinity, neg_infinity, neg_infinity) in
  List.iter
    (fun i ->
       let (x, y, z) = pos.(i) in
       let (lx, ly, lz) = !lo and (hx, hy, hz) = !hi in
       lo := (min lx x, min ly y, min lz z);
       hi := (max hx x, max hy y, max hz z))
    indices;
  (!lo, !hi)

let bbox_width pos indices =
  let ((lx, _, _), (hx, _, _)) = bbox pos indices in
  hx -. lx

(* ---------- main ---------- *)

let () =
  let ease =
    match Sys.getenv_opt "HUMANOC_CLOTHING_EASE" with
    | None -> 0.004
    | Some text ->
        let v =
          try float_of_string text
          with _ -> fail "HUMANOC_CLOTHING_EASE: bad number %S" text
        in
        if classify_float v = FP_nan || classify_float v = FP_infinite
           || v < 0. || v > 0.05 then
          fail "HUMANOC_CLOTHING_EASE=%g out of [0,0.05] m" v;
        v
  in
  let hb_cli = hb_cli () in
  let dir = data_dir () in
  (* A: bind body (slim). B: transfer target (heavy/muscled).
     Same gender/age/height so the garment delta is muscle+weight.
     Bodies are solved by hb_cli (Rattle), read back from GLB. *)
  let (pos_a, body_tris) =
    solve_body hb_cli dir "A"
      "gender=0,age=0.5,muscle=0.15,weight=0.1,height=0.42"
      "body_a_solved.glb"
  in
  let (pos_b, body_tris_b) =
    solve_body hb_cli dir "B"
      "gender=0,age=0.5,muscle=0.9,weight=0.9,height=0.42"
      "body_b_solved.glb"
  in
  if Array.length pos_a <> Array.length pos_b || body_tris <> body_tris_b then
    fail "solved bodies A/B topology differs; mhclo anchors index \
          body triangles and need identical topology";
  let body_tris_arr = Array.of_list body_tris in
  let (base_pos, base_body_quads, garment_quads) = load_base dir in
  (* Garment-local vertex numbering (0..n-1). *)
  let garment_verts =
    let seen = Hashtbl.create 4096 and acc = ref [] in
    List.iter
      (fun (a, b, c, d) ->
         List.iter
           (fun i ->
              if not (Hashtbl.mem seen i) then begin
                Hashtbl.add seen i ();
                acc := i :: !acc
              end)
           [ a; b; c; d ])
      garment_quads;
    List.sort compare !acc
  in
  let local_of = Hashtbl.create 4096 in
  List.iteri (fun j i -> Hashtbl.add local_of i j) garment_verts;
  let garment_tris =
    List.map
      (fun (a, b, c) ->
         (Hashtbl.find local_of a, Hashtbl.find local_of b,
          Hashtbl.find local_of c))
      (tris_of_quads garment_quads)
  in
  (* Authored shell on A: bbox-normalise helper verts base -> A,
     project to A's surface, restore base stand-off (clamped). *)
  let base_body_verts =
    let seen = Hashtbl.create 8192 and acc = ref [] in
    List.iter
      (fun (a, b, c, d) ->
         List.iter
           (fun i ->
              if not (Hashtbl.mem seen i) then begin
                Hashtbl.add seen i ();
                acc := i :: !acc
              end)
           [ a; b; c; d ])
      base_body_quads;
    !acc
  in
  let (base_lo, base_hi) = bbox base_pos base_body_verts in
  let (a_lo, a_hi) =
    bbox pos_a (List.init (Array.length pos_a) (fun i -> i))
  in
  let normalise (x, y, z) : vec =
    let axis v lo hi lo' hi' =
      if hi -. lo < 1e-9 then fail "degenerate bbox axis in authored shell";
      lo' +. (v -. lo) *. (hi' -. lo') /. (hi -. lo)
    in
    let (blx, bly, blz) = base_lo and (bhx, bhy, bhz) = base_hi in
    let (alx, aly, alz) = a_lo and (ahx, ahy, ahz) = a_hi in
    (axis x blx bhx alx ahx, axis y bly bhy aly ahy,
     axis z blz bhz alz ahz)
  in
  let base_idx =
    build_index base_pos (Array.of_list (tris_of_quads base_body_quads)) 0.02
  in
  let body_idx_a = build_index pos_a body_tris_arr 0.02 in
  let clamped = ref 0 in
  let authored =
    Array.of_list
      (List.map
         (fun i ->
            let p_base = base_pos.(i) in
            let (_, _, _, d0_sq) = nearest_tri base_idx 0.04 true p_base in
            let d0 = sqrt d0_sq in
            let standoff = max 0.002 (min 0.03 d0) in
            if standoff <> d0 then incr clamped;
            let (ti, q, _, _) =
              nearest_tri body_idx_a 0.06 true (normalise p_base)
            in
            let (a, b, c) = body_tris_arr.(ti) in
            let (_, _, normal) =
              tri_frame pos_a.(a) pos_a.(b) pos_a.(c)
            in
            vadd q (vmul standoff normal))
         garment_verts)
  in
  (* Fit: bind every authored garment vertex to body A. *)
  let anchors = Array.map (fit_anchor body_idx_a) authored in
  let bind_mean, bind_max =
    let sum = ref 0. and mx = ref 0. in
    Array.iter
      (fun a ->
         sum := !sum +. a.bind_distance;
         mx := max !mx a.bind_distance)
      anchors;
    (!sum /. float_of_int (Array.length anchors), !mx)
  in
  (* Round-trip probe: apply on A must reproduce the authored
     garment shifted by ease along each anchor's bind normal. *)
  let garment_pos_a =
    Array.map (fun a -> apply_anchor pos_a body_tris_arr a ease) anchors
  in
  let roundtrip_max = ref 0. in
  Array.iteri
    (fun j a ->
       let expect = vadd authored.(j) (vmul ease a.bind_normal) in
       roundtrip_max :=
         max !roundtrip_max (vlen (vsub garment_pos_a.(j) expect)))
    anchors;
  if !roundtrip_max > 1e-6 then
    fail "mhclo round-trip error %g m > 1e-6 (fit/apply mismatch)"
      !roundtrip_max;
  (* Transfer: same anchors applied on body B. *)
  let garment_pos_b =
    Array.map (fun a -> apply_anchor pos_b body_tris_arr a ease) anchors
  in
  (* Poke-through probe: signed distance from the worn garment
     (ease included) to body B's surface; negative means the
     transferred shell sits inside the skin there. *)
  let body_idx_b = build_index pos_b body_tris_arr 0.02 in
  let signed_min = ref infinity and signed_sum = ref 0.
  and signed_max = ref neg_infinity in
  Array.iter
    (fun p ->
       let (ti, q, _, _) = nearest_tri body_idx_b 0.04 true p in
       let (a, b, c) = body_tris_arr.(ti) in
       let (_, _, normal) = tri_frame pos_b.(a) pos_b.(b) pos_b.(c) in
       let sd = vdot (vsub p q) normal in
       signed_min := min !signed_min sd;
       signed_max := max !signed_max sd;
       signed_sum := !signed_sum +. sd)
    garment_pos_b;
  let signed_mean = !signed_sum /. float_of_int (Array.length garment_pos_b) in
  if !signed_min < -0.015 then
    fail "garment pokes %.4f m inside body B (transfer failed)" !signed_min;
  (* Delete-verts (derived): body verts within 10 mm of the
     authored garment on A. bake.rt drops their faces
     (kept_body_tris); here they are recessed instead (below)
     so the body part stays watertight for bob Verify. *)
  let garment_idx_a =
    build_index authored (Array.of_list garment_tris) 0.02
  in
  let deleted = Hashtbl.create 8192 in
  Array.iteri
    (fun i p ->
       (* Sole verts (z < 20 mm) stay: deleting them leaves the
          body floating ~10 mm over the ground plane, which bob
          verify rejects as almost-touching; the shell wraps the
          foot, the kept sole is its ground contact. *)
       let (_, _, z) = p in
       if z >= 0.02 then begin
         let (_, _, _, d2) = nearest_tri garment_idx_a 0.01 false p in
         if d2 <= 0.01 *. 0.01 then Hashtbl.add deleted i ()
       end)
    pos_a;
  (* Recess delete-verts 15 mm along the smooth vertex normal
     (per body, same index set): covered skin sinks below the
     garment, topology untouched, part stays watertight. *)
  let recess pos =
    let normals = Array.make (Array.length pos) (0., 0., 0.) in
    List.iter
      (fun (a, b, c) ->
         let cr =
           vcross (vsub pos.(b) pos.(a)) (vsub pos.(c) pos.(a))
         in
         List.iter (fun i -> normals.(i) <- vadd normals.(i) cr) [ a; b; c ])
      body_tris;
    Array.mapi
      (fun i p ->
         if Hashtbl.mem deleted i then
           vsub p (vmul 0.015 (vnorm "body vertex normal" normals.(i)))
         else p)
      pos
  in
  let body_pos_a = recess pos_a in
  let body_pos_b = recess pos_b in
  (* Solidify the garment shell: inner at ease, outer at
     ease+2 mm, boundary edges (used by exactly one shell tri)
     stitched inner->outer. Watertight, single component. *)
  let solid_garment inner outer =
    let n = Array.length inner in
    let edge_count = Hashtbl.create 8192 in
    List.iter
      (fun (a, b, c) ->
         List.iter
           (fun (u, v) ->
              let key = if u < v then (u, v) else (v, u) in
              let old =
                try Hashtbl.find edge_count key with Not_found -> 0
              in
              Hashtbl.replace edge_count key (old + 1))
           [ (a, b); (b, c); (c, a) ])
      garment_tris;
    let stitch = ref [] in
    List.iter
      (fun (a, b, c) ->
         List.iter
           (fun (u, v) ->
              let key = if u < v then (u, v) else (v, u) in
              if Hashtbl.find edge_count key = 1 then
                stitch :=
                  (u, v, v + n) :: (u, v + n, u + n) :: !stitch
              else if Hashtbl.find edge_count key <> 2 then
                fail "garment shell edge (%d,%d) used %d times: \
                      non-manifold shell" u v
                  (Hashtbl.find edge_count key))
           [ (a, b); (b, c); (c, a) ])
      garment_tris;
    let tris =
      List.map (fun (a, b, c) -> (a, c, b)) garment_tris
      @ List.map (fun (a, b, c) -> (a + n, b + n, c + n)) garment_tris
      @ !stitch
    in
    (Array.append inner outer, tris, List.length !stitch / 2)
  in
  let garment_outer_a =
    Array.map
      (fun a -> apply_anchor pos_a body_tris_arr a (ease +. 0.002))
      anchors
  in
  let garment_outer_b =
    Array.map
      (fun a -> apply_anchor pos_b body_tris_arr a (ease +. 0.002))
      anchors
  in
  let (solid_a, solid_tris_a, boundary_edges) =
    solid_garment garment_pos_a garment_outer_a
  in
  let (solid_b, solid_tris_b, _) =
    solid_garment garment_pos_b garment_outer_b
  in
  (* Sanity probe: the transferred garment must actually widen on
     the heavier body, else the anchors are not driving it. Torso
     band only -- full garment width is arm span, which barely
     moves with weight. *)
  let torso_verts =
    List.filter
      (fun j ->
         let (x, _, z) = authored.(j) in
         abs_float x < 0.2 && z > 0.95 && z < 1.4)
      (List.init (Array.length authored) (fun j -> j))
  in
  if torso_verts = [] then fail "no garment verts in torso band probe";
  let width_a = bbox_width garment_pos_a torso_verts in
  let width_b = bbox_width garment_pos_b torso_verts in
  if width_b <= width_a +. 0.02 then
    fail "garment torso width A=%.3f B=%.3f: transfer did not widen on B"
      width_a width_b;
  let (ba_v, ba_t, ba_d) =
    emit_part "body_a.glb" body_pos_a body_tris (-0.65)
  in
  let (ga_v, ga_t, ga_d) =
    emit_part "garment_a.glb" solid_a solid_tris_a (-0.65)
  in
  let (bb_v, bb_t, bb_d) =
    emit_part "body_b.glb" body_pos_b body_tris 0.65
  in
  let (gb_v, gb_t, gb_d) =
    emit_part "garment_b.glb" solid_b solid_tris_b 0.65
  in
  Glb.write_box "ground.glb" (0., 0., -0.01) (6., 6., 0.02) 0.;
  Printf.printf
    "clothing: ease=%.3f m anchors=%d bind mean=%.4f max=%.4f m \
     standoff_clamped=%d\n  \
     roundtrip_max=%.2e m garment-to-B signed dist mean=%.4f \
     min=%.4f max=%.4f m\n  \
     delete_verts=%d/%d recessed body tris=%d garment boundary \
     edges stitched=%d torso width A=%.3f B=%.3f m\n  \
     body_a v=%d t=%d garment_a v=%d t=%d body_b v=%d t=%d \
     garment_b v=%d t=%d degenerate_normals=%d\n%!"
    ease (Array.length anchors) bind_mean bind_max !clamped
    !roundtrip_max signed_mean !signed_min !signed_max
    (Hashtbl.length deleted) (Array.length pos_a)
    (List.length body_tris) boundary_edges
    width_a width_b ba_v ba_t ga_v ga_t bb_v bb_t gb_v gb_t
    (ba_d + ga_d + bb_d + gb_d)
