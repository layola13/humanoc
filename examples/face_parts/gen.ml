(* Face parts (line 8: teeth/brow/lash/tongue/beard): GLB
   parts on two mannequin faces, existing project form
   (part= + mat=, rig=custom jaw bone). Parameter registry
   and solve semantics live in crates/hb_plugins_face
   (37 keys: teeth 10, brow 7, lash 6, tongue 4, beard 9,
   seed; params! X-macro single source, hb_cli selftest);
   this OCaml glue mirrors that table to bake geometry, as
   examples/eye mirrors hb_plugins_eye. An hb_cli face-bake
   command is the registered next step, not faked.
   Real: tooth sequence/widths arc-fitted to a U arch,
   crown/tip profiles, gap grooves, gum scallop, overbite;
   brow guide -> strand ribbons (sweep/length profile);
   lash lid-arc strands (curl/flare, upper+lower); tongue
   ellipsoid from tongue_* params; beard/moustache strand
   ribbons rooted on a hidden jaw/lip base grid (region
   coverage angle, length profile, density/thickness ribbon
   width, curl, grey fraction baked as beard_grey /
   moustache_grey parts) -- hair groom guides->strands at
   face scale. Lower teeth/gum/tongue/lower lip/beard bind
   to the jaw bone (clip jaw_open), the rest to head.
   A (x=-95mm) natural: 16 teeth, brow 110, lash 70+36,
   beard 900 strands len 18mm grey 10%, moustache 180.
   B (x=+95mm) dramatic: 14 teeth, brow 150, lash 90+48,
   beard 1400 len 32mm coverage 90 grey 35%, moustache 260.
   hb_geometry note: teeth/brow/lash/tongue/beard are
   parametric surfaces/strand ribbons, not regular
   primitives -- meshes stay custom here, Glb.write only
   serializes them.
   Override: HUMANOC_FACE_A="beard_length_mm=40" etc;
   unknown/out-of-range/odd teeth/tongue-too-wide/strand
   budget fail loudly. Colours in face_parts.humanoc.
   Approximations/blocked (ledger in .humanoc + track doc):
   crowns are a thickened front shell (no roots/lingual
   anatomy/enamel texture; mat= has no texture= key);
   strands are tapered ribbons, not tubes or bob fur()
   (project form cannot emit fur, as registered for hair);
   jaw is one rigid bone; face is a mannequin panel, not
   fitted to the mpfb2 head. Coordinates: metres, Z up,
   front -Y. Generated .glb gitignored, regenerated on
   every build/render (cwd = this dir).
   Run: ocaml tools/humanoc.ml render --project
     examples/face_parts/face_parts.humanoc --out
     build/examples/face_parts --fast --size 854x480
     --frames 150 --fps 30 --render face_parts.gif *)
#use "../../tools/glb.ml";;

let fail fmt =
  Printf.ksprintf
    (fun msg -> prerr_endline ("face_parts gen: " ^ msg); exit 1) fmt

let pi = 4.0 *. atan 1.0
let clamp lo hi v = max lo (min hi v)
let mm v = v *. 0.001

(* ---------- parameters ---------- *)

type params = (string * float) list

(* key, min, max, A default, B default *)
let registry =
  [ (* teeth *)
    ("teeth_per_arch", 12., 16., 16., 14.);
    ("arch_width_mm", 44., 64., 54., 58.);
    ("arch_depth_mm", 28., 60., 48., 50.);
    ("crown_height_mm", 6., 14., 10., 11.5);
    ("gum_height_mm", 2., 10., 5., 5.);
    ("gap_depth_mm", 0., 3., 1.6, 1.2);
    ("canine_point", 0., 100., 55., 70.);
    ("cusp_depth", 0., 100., 50., 65.);
    ("overbite_mm", 0., 6., 2.5, 2.0);
    ("mouth_open_mm", 0., 20., 6., 7.);
    (* brow *)
    ("brow_strands", 20., 260., 110., 150.);
    ("brow_length_mm", 3., 16., 9., 10.5);
    ("brow_span_mm", 28., 52., 40., 43.);
    ("brow_arch_mm", 0., 12., 4.5, 7.);
    ("brow_angle_deg", -20., 25., 4., 10.);
    ("brow_sweep", 0., 100., 65., 75.);
    ("brow_thickness", 20., 200., 105., 150.);
    (* lash *)
    ("lash_strands_upper", 10., 160., 70., 90.);
    ("lash_strands_lower", 0., 100., 36., 48.);
    ("lash_length_mm", 3., 18., 9., 12.5);
    ("lash_curl", 0., 100., 45., 80.);
    ("lash_flare", 0., 100., 40., 65.);
    ("lash_thickness", 20., 200., 95., 120.);
    (* tongue *)
    ("tongue_length_mm", 30., 70., 52., 54.);
    ("tongue_width_mm", 24., 48., 38., 40.);
    ("tongue_thickness_mm", 8., 26., 17., 18.);
    ("tongue_protrusion_mm", 0., 15., 0., 2.);
    (* beard + moustache *)
    ("beard_strands", 0., 3000., 900., 1400.);
    ("beard_length_mm", 2., 80., 18., 32.);
    ("beard_density", 0., 100., 65., 85.);
    ("beard_coverage", 0., 100., 70., 90.);
    ("beard_thickness", 20., 200., 110., 140.);
    ("beard_curl", 0., 100., 30., 55.);
    ("beard_grey", 0., 100., 10., 35.);
    ("moustache_strands", 0., 600., 180., 260.);
    ("moustache_length_mm", 2., 30., 9., 13.);
    (* shared *)
    ("seed", 0., 99999., 7101., 7202.) ]

let defaults variant : params =
  List.map
    (fun (k, _, _, a, b) -> (k, if variant = "a" then a else b))
    registry

let get (p : params) key = List.assoc key p
let ratio p key = get p key *. 0.01
let geti p key = int_of_float (get p key +. 0.5)

let parse_params what (base : params) text : params =
  let p = ref base in
  List.iter
    (fun item ->
       if item = "" then fail "%s: empty item in %S" what text;
       match String.split_on_char '=' item with
       | [ key; value ] ->
           let (_, lo, hi, _, _) =
             try List.find (fun (k, _, _, _, _) -> k = key) registry
             with Not_found ->
               fail "%s: unknown face parameter %S (known: %s)" what
                 key
                 (String.concat " "
                    (List.map (fun (k, _, _, _, _) -> k) registry))
           in
           let v =
             try float_of_string value
             with _ -> fail "%s: %s=%S is not a number" what key value
           in
           if classify_float v = FP_nan || classify_float v = FP_infinite
              || v < lo || v > hi
           then fail "%s: %s=%g out of range [%g, %g]" what key v lo hi;
           p := (key, v) :: List.remove_assoc key !p
       | _ -> fail "%s: want key=value, got %S" what item)
    (String.split_on_char ',' text);
  !p

let variant_params variant =
  let base = defaults variant in
  let env = "HUMANOC_FACE_" ^ String.uppercase_ascii variant in
  let p =
    match Sys.getenv_opt env with
    | None -> base
    | Some text -> parse_params env base text
  in
  let n = geti p "teeth_per_arch" in
  if n mod 2 <> 0 then
    fail "%s: teeth_per_arch=%d must be even (12/14/16)" env n;
  if get p "tongue_width_mm" > get p "arch_width_mm" -. 4.0 then
    fail "%s: tongue_width_mm=%g too wide for arch_width_mm=%g"
      env (get p "tongue_width_mm") (get p "arch_width_mm");
  let strands =
    2 * geti p "brow_strands"
    + 2 * (geti p "lash_strands_upper" + geti p "lash_strands_lower")
    + geti p "beard_strands" + geti p "moustache_strands"
  in
  if strands > 4200 then
    fail "%s: strand total %d over budget 4200" env strands;
  p

(* ---------- vec3 / mesh builder (eye pattern) ---------- *)

type v3 = float * float * float

let add (a, b, c) (d, e, f) : v3 = (a +. d, b +. e, c +. f)
let sub (a, b, c) (d, e, f) : v3 = (a -. d, b -. e, c -. f)
let scale s (a, b, c) : v3 = (s *. a, s *. b, s *. c)
let dot (a, b, c) (d, e, f) = a *. d +. b *. e +. c *. f
let cross (a, b, c) (d, e, f) : v3 =
  (b *. f -. c *. e, c *. d -. a *. f, a *. e -. b *. d)
let norm v = sqrt (dot v v)
let unit v = scale (1.0 /. norm v) v

type mesh =
  { mutable verts_rev : (v3 * v3) list;
    mutable nverts : int;
    mutable tris : (int * int * int) list }

let new_mesh () = { verts_rev = []; nverts = 0; tris = [] }

let push_vert m pos nrm =
  let i = m.nverts in
  m.verts_rev <- (pos, nrm) :: m.verts_rev;
  m.nverts <- i + 1;
  i

let push_tri m a b c = m.tris <- (a, b, c) :: m.tris

let add_grid m ni nj point keep =
  let idx = Array.make_matrix (ni + 1) (nj + 1) (-1) in
  for i = 0 to ni do
    for j = 0 to nj do
      let (pos, nrm) = point i j in
      idx.(i).(j) <- push_vert m pos nrm
    done
  done;
  for i = 0 to ni - 1 do
    for j = 0 to nj - 1 do
      if keep i j then begin
        push_tri m idx.(i).(j) idx.(i + 1).(j) idx.(i + 1).(j + 1);
        push_tri m idx.(i).(j) idx.(i + 1).(j + 1) idx.(i).(j + 1)
      end
    done
  done

let orient m ref_dir =
  if m.tris = [] then fail "empty mesh";
  let arr = Array.of_list (List.rev m.verts_rev) in
  let pos i = fst arr.(i) in
  let score =
    List.fold_left
      (fun acc (a, b, c) ->
         let n = cross (sub (pos b) (pos a)) (sub (pos c) (pos a)) in
         acc +. dot n (ref_dir (scale (1.0 /. 3.0)
                                 (add (add (pos a) (pos b)) (pos c)))))
      0.0 m.tris
  in
  if score = 0.0 then fail "degenerate mesh (zero oriented area)";
  if score < 0.0 then
    m.tris <- List.map (fun (a, b, c) -> (a, c, b)) m.tris

let weld m =
  let verts = Array.of_list (List.rev m.verts_rev) in
  let table = Hashtbl.create 8192 in
  let remap = Array.make (Array.length verts) (-1) in
  let out = ref [] in
  let nout = ref 0 in
  Array.iteri
    (fun i ((x, y, z), _) ->
       let key =
         ( int_of_float (Float.round (x *. 1e7)),
           int_of_float (Float.round (y *. 1e7)),
           int_of_float (Float.round (z *. 1e7)) )
       in
       match Hashtbl.find_opt table key with
       | Some j -> remap.(i) <- j
       | None ->
           Hashtbl.add table key !nout;
           remap.(i) <- !nout;
           incr nout;
           out := verts.(i) :: !out)
    verts;
  let tris =
    List.filter_map
      (fun (a, b, c) ->
         let (a, b, c) = (remap.(a), remap.(b), remap.(c)) in
         if a = b || b = c || a = c then None else Some (a, b, c))
      m.tris
  in
  (Array.of_list (List.rev !out), tris)

(* Thicken an oriented front shell into a closed solid (eye
   write_solid): back surface offset [t] against the vertex
   normals, rim quads along boundary edges. *)
let write_solid path m t =
  let (verts, tris) = weld m in
  let n = Array.length verts in
  let directed = Hashtbl.create 16384 in
  List.iter
    (fun (a, b, c) ->
       List.iter (fun e -> Hashtbl.replace directed e ())
         [ (a, b); (b, c); (c, a) ])
    tris;
  let boundary =
    List.concat_map
      (fun (a, b, c) ->
         List.filter
           (fun (x, y) -> not (Hashtbl.mem directed (y, x)))
           [ (a, b); (b, c); (c, a) ])
      tris
  in
  let back_verts =
    Array.map
      (fun (pos, nrm) -> (sub pos (scale t nrm), scale (-1.0) nrm))
      verts
  in
  let all_verts = Array.to_list verts @ Array.to_list back_verts in
  let back_tris = List.map (fun (a, b, c) -> (a + n, c + n, b + n)) tris in
  let rim_tris =
    List.concat_map
      (fun (a, b) -> [ (b, a, a + n); (b, a + n, b + n) ])
      boundary
  in
  Glb.write path all_verts (tris @ back_tris @ rim_tris)

(* Closed tube (lips): grid wraps in both directions, weld
   closes the seams, no thickening. *)
let write_closed path m ref_dir =
  orient m ref_dir;
  let (verts, tris) = weld m in
  Glb.write path (Array.to_list verts) tris

(* ---------- deterministic RNG ---------- *)

let rng_state = ref 1
let rng_seed s = rng_state := (s land 0x3fffffff) lor 1
let rng_unit () =
  rng_state := (!rng_state * 1664525 + 1013904223) land 0x3fffffff;
  float_of_int !rng_state /. float_of_int 0x40000000

(* ---------- face frame (authored mannequin landmarks) ---------- *)

let face_rx = 0.075
let face_ry = 0.065
let face_rz = 0.105
let face_cy = 0.015
let eye_dx = 0.0315
let eye_z = 0.018
let mouth_z = -0.052
let mouth_rx = 0.0295
let mouth_rz = 0.0165

(* Front surface y of the face ellipsoid at offset (dx, z). *)
let panel_y dx z =
  let q =
    1.0 -. (dx /. face_rx) ** 2.0 -. (z /. face_rz) ** 2.0
  in
  face_cy -. face_ry *. sqrt (max 0.02 q)

(* ---------- context parts ---------- *)

let build_face_panel cx suffix =
  let m = new_mesh () in
  let nx = 116 and nz = 140 in
  let x_of j = -.0.073 +. 0.146 *. float_of_int j /. float_of_int nx in
  let z_of i = -.0.102 +. 0.204 *. float_of_int i /. float_of_int nz in
  add_grid m nz nx
    (fun i j ->
       let dx = x_of j and z = z_of i in
       let y = panel_y dx z in
       let n =
         unit (dx /. (face_rx *. face_rx),
               (y -. face_cy) /. (face_ry *. face_ry),
               z /. (face_rz *. face_rz))
       in
       ((cx +. dx, y, z), n))
    (fun i j ->
       let dx = x_of j +. 0.073 /. float_of_int nx in
       let z = z_of i +. 0.102 /. float_of_int nz in
       (dx /. face_rx) ** 2.0 +. (z /. face_rz) ** 2.0 < 0.94
       && (dx /. mouth_rx) ** 2.0
          +. ((z -. mouth_z) /. mouth_rz) ** 2.0 > 1.0);
  orient m (fun _ -> (0.0, -1.0, 0.0));
  write_solid ("face_" ^ suffix ^ ".glb") m 0.010

(* Ellipsoid cap facing -Y: theta from the front axis. *)
let ellipsoid_cap centre (rx, ry, rz) theta_max flare_z =
  let m = new_mesh () in
  let nt = 18 and np = 40 in
  add_grid m nt np
    (fun i j ->
       let theta = theta_max *. float_of_int i /. float_of_int nt in
       let phi = 2.0 *. pi *. float_of_int j /. float_of_int np in
       let (cx, cy, cz) = centre in
       let z = cz +. rz *. sin theta *. sin phi in
       let flare =
         1.0 +. 0.55 *. exp (-. (((z -. flare_z) /. 0.008) ** 2.0))
       in
       let pos =
         ( cx +. rx *. flare *. sin theta *. cos phi,
           cy -. ry *. cos theta,
           z )
       in
       let n =
         unit ( sin theta *. cos phi /. rx,
                -.cos theta /. ry,
                sin theta *. sin phi /. rz )
       in
       (pos, n))
    (fun _ _ -> true);
  m

let build_nose cx suffix =
  let m =
    ellipsoid_cap (cx, -0.038, -0.011) (0.012, 0.018, 0.021) 1.42
      (-0.027)
  in
  orient m (fun _ -> (0.0, -1.0, 0.0));
  write_solid ("nose_" ^ suffix ^ ".glb") m 0.006

let build_cavity cx suffix =
  (* Dark mouth back wall: shallow bowl disc behind the teeth. *)
  let m = new_mesh () in
  let nr = 8 and np = 48 in
  add_grid m nr np
    (fun i j ->
       let r = float_of_int i /. float_of_int nr in
       let phi = 2.0 *. pi *. float_of_int j /. float_of_int np in
       ( ( cx +. 0.031 *. r *. cos phi,
           -0.010 +. 0.012 *. r *. r,
           mouth_z +. 0.021 *. r *. sin phi ),
         (0.0, -1.0, 0.0) ))
    (fun _ _ -> true);
  orient m (fun _ -> (0.0, -1.0, 0.0));
  write_solid ("cavity_" ^ suffix ^ ".glb") m 0.004

let build_tongue p cx suffix =
  let m =
    ellipsoid_cap
      (cx, -0.016 -. mm (get p "tongue_protrusion_mm"), -0.062)
      ( mm (get p "tongue_width_mm") /. 2.0,
        mm (get p "tongue_length_mm") /. 2.0,
        mm (get p "tongue_thickness_mm") /. 2.0 )
      1.35 (-1.0)
  in
  orient m (fun _ -> (0.0, -1.0, 0.0));
  write_solid ("tongue_" ^ suffix ^ ".glb") m 0.005

(* Lip arc tube: ellipse segment (upper or lower half) with
   varying tube radius, closed by wrapping the tube section;
   arc ends are capped by tapering the radius to ~0. *)
let build_lip cx suffix upper radius =
  let m = new_mesh () in
  let na = 56 and nt = 14 in
  let a0 = if upper then 0.0 else pi in
  add_grid m na nt
    (fun i j ->
       let f = float_of_int i /. float_of_int na in
       let a = a0 +. pi *. f in
       (* radius tapers to a point at both arc ends: the weld
          merges the end ring into one vertex, capping the tube *)
       let taper = sin (pi *. f) ** 0.35 in
       let r = radius *. taper in
       let ex = (mouth_rx -. 0.002) *. cos a in
       let ez = mouth_z +. (mouth_rz -. 0.001) *. sin a in
       let ey = -0.0475 -. 0.0015 *. sin (pi *. f) in
       let t = 2.0 *. pi *. float_of_int j /. float_of_int nt in
       (* tube section in the (outward-ellipse, -Y) plane *)
       let out = unit (cos a /. mouth_rx, 0.0, sin a /. mouth_rz) in
       let off =
         add (scale (r *. cos t) out) (0.0, -.r *. sin t, 0.0)
       in
       ( add (cx +. ex, ey, ez) off,
         if r < 1e-9 then out else unit off ))
    (fun _ _ -> true);
  write_closed
    ((if upper then "lip_upper_" else "lip_lower_") ^ suffix ^ ".glb")
    m
    (fun (x, y, z) -> (x -. cx, y +. 0.0475, z -. mouth_z))

let build_eye cx suffix side_sign side_name =
  let ex = cx +. side_sign *. eye_dx in
  let ey = panel_y (side_sign *. eye_dx) eye_z +. 0.003 in
  let sclera =
    ellipsoid_cap (ex, ey, eye_z) (0.0135, 0.011, 0.0105) 1.30 (-1.0)
  in
  orient sclera (fun _ -> (0.0, -1.0, 0.0));
  write_solid
    ("sclera_" ^ side_name ^ "_" ^ suffix ^ ".glb") sclera 0.0015;
  let disc name r y =
    let m = new_mesh () in
    add_grid m 5 40
      (fun i j ->
         let rr = r *. float_of_int i /. 5.0 in
         let phi = 2.0 *. pi *. float_of_int j /. 40.0 in
         ( ( ex +. rr *. cos phi,
             y -. 0.0008 *. (1.0 -. (rr /. r) ** 2.0),
             eye_z +. rr *. sin phi ),
           (0.0, -1.0, 0.0) ))
      (fun _ _ -> true);
    orient m (fun _ -> (0.0, -1.0, 0.0));
    write_solid (name ^ "_" ^ side_name ^ "_" ^ suffix ^ ".glb") m
      0.0008
  in
  disc "iris" 0.0060 (ey -. 0.0102);
  disc "pupil" 0.0028 (ey -. 0.0109)

(* ---------- teeth ---------- *)

(* Per-quadrant sequence from the midline: name, width mm,
   crown-height factor, tip class. *)
type tooth_class = Incisor | Canine | Premolar | Molar

let quadrant =
  [ ("central", 8.0, 1.00, Incisor);
    ("lateral", 6.2, 0.92, Incisor);
    ("canine", 7.2, 1.08, Canine);
    ("premolar1", 6.8, 0.85, Premolar);
    ("premolar2", 6.8, 0.82, Premolar);
    ("molar1", 9.6, 0.78, Molar);
    ("molar2", 9.2, 0.75, Molar);
    ("molar3", 8.4, 0.72, Molar) ]

(* U arch curve in plan: t in [-1,1], front at t=0. Returns an
   arc-length table: point + outward normal at arc offset s
   from the midline (s in [-L/2, L/2]). *)
let arch_table cx y_front half_w depth =
  let n = 400 in
  let point t =
    ( cx +. half_w *. t,
      y_front +. depth *. (abs_float t ** 2.4) )
  in
  let pts = Array.init (n + 1) (fun i -> point (-1.0 +. 2.0 *. float_of_int i /. float_of_int n)) in
  let cum = Array.make (n + 1) 0.0 in
  for i = 1 to n do
    let (x0, y0) = pts.(i - 1) and (x1, y1) = pts.(i) in
    cum.(i) <- cum.(i - 1) +. sqrt ((x1 -. x0) ** 2.0 +. (y1 -. y0) ** 2.0)
  done;
  let total = cum.(n) in
  let at s =
    let target = clamp 0.0 total (s +. total /. 2.0) in
    let i = ref 1 in
    while !i < n && cum.(!i) < target do incr i done;
    let seg = cum.(!i) -. cum.(!i - 1) in
    let f = if seg <= 0.0 then 0.0 else (target -. cum.(!i - 1)) /. seg in
    let (x0, y0) = pts.(!i - 1) and (x1, y1) = pts.(!i) in
    let x = x0 +. (x1 -. x0) *. f and y = y0 +. (y1 -. y0) *. f in
    let tangent = unit (x1 -. x0, y1 -. y0, 0.0) in
    (* outward = tangent rotated toward -Y at the front *)
    let (tx, ty, _) = tangent in
    let outward = unit (ty, -.tx, 0.0) in
    let outward =
      if dot outward (x -. cx, y -. (y_front +. depth *. 0.55), 0.0) < 0.0
      then scale (-1.0) outward
      else outward
    in
    ((x, y), tangent, outward)
  in
  (total, at)

(* Tip profile: fraction of full crown height at in-tooth
   coordinate u in [-1,1]. *)
let tip_factor p cls u =
  let au = abs_float u in
  match cls with
  | Incisor -> 1.0 -. 0.07 *. u *. u
  | Canine ->
      1.0 -. (0.15 +. 0.45 *. ratio p "canine_point") *. (au ** 1.5)
  | Premolar ->
      1.0 -. 0.28 *. ratio p "cusp_depth"
             *. (1.0 -. (2.0 *. au -. 0.5) ** 2.0 |> max 0.0)
  | Molar ->
      1.0 -. 0.22 *. ratio p "cusp_depth"
             *. (0.5 +. 0.5 *. cos (2.0 *. pi *. u))

(* One arch (upper or lower): gum part + teeth part, each a
   front shell over the arch columns thickened inward.
   [dir] = -1 upper (crowns down), +1 lower (crowns up);
   [gumline_z] is where crowns start. *)
let build_arch p cx suffix upper gumline_z =
  let dir = if upper then -1.0 else 1.0 in
  let per_quad = geti p "teeth_per_arch" / 2 in
  let quad = List.filteri (fun i _ -> i < per_quad) quadrant in
  let teeth = List.rev quad @ quad in
  let scale_arch = if upper then 1.0 else 0.94 in
  let half_w = mm (get p "arch_width_mm") /. 2.0 *. scale_arch in
  let depth = mm (get p "arch_depth_mm") *. scale_arch in
  let y_front =
    -0.0465 +. (if upper then 0.0 else mm (get p "overbite_mm"))
  in
  let (arc_len, at) = arch_table cx y_front half_w depth in
  let width_sum =
    List.fold_left (fun acc (_, w, _, _) -> acc +. mm w) 0.0 teeth
  in
  let fit = arc_len /. width_sum in
  (* column layout: 6 subdivisions per tooth, shared boundary
     columns carry the interdental groove *)
  let subdiv = 6 in
  let ncols = List.length teeth * subdiv in
  let tooth_of_col c = min (List.length teeth - 1) (c / subdiv) in
  let col_s =
    let bounds = Array.make (List.length teeth + 1) 0.0 in
    let acc = ref (-.arc_len /. 2.0) in
    List.iteri
      (fun i (_, w, _, _) ->
         bounds.(i) <- !acc;
         acc := !acc +. mm w *. fit;
         bounds.(i + 1) <- !acc)
      teeth;
    Array.init (ncols + 1) (fun c ->
        let t = tooth_of_col c in
        let f = float_of_int (c - t * subdiv) /. float_of_int subdiv in
        bounds.(t) +. (bounds.(t + 1) -. bounds.(t)) *. f)
  in
  let col_u c =
    let t = tooth_of_col c in
    -1.0 +. 2.0 *. float_of_int (c - t * subdiv) /. float_of_int subdiv
  in
  let crown_h = mm (get p "crown_height_mm") *. (if upper then 1.0 else 0.92) in
  let gum_h = mm (get p "gum_height_mm") in
  let gap = mm (get p "gap_depth_mm") in
  (* shell point: row_f 0 at gumline, 1 at tip (teeth) or at
     gum top (gum, row_f negative side handled by caller z) *)
  let shell_point c z_off bulge =
    let s = col_s.(c) in
    let ((x, y), _tangent, outward) = at s in
    let u = col_u c in
    let d_bound = min (c mod subdiv) (subdiv - c mod subdiv) in
    let groove =
      gap *. (if d_bound = 0 then 1.0 else if d_bound = 1 then 0.35 else 0.0)
    in
    let off = bulge *. (1.0 -. u *. u) -. groove in
    ( add (x, y, gumline_z +. z_off) (scale off outward), outward )
  in
  (* teeth shell: rows gumline -> tip *)
  let teeth_mesh = new_mesh () in
  let nrows = 5 in
  add_grid teeth_mesh nrows ncols
    (fun i c ->
       let f = float_of_int i /. float_of_int nrows in
       let (_, _, hfac, cls) = List.nth teeth (tooth_of_col c) in
       let h = crown_h *. hfac in
       let tip = h *. tip_factor p cls (col_u c) in
       let z_off = dir *. (f *. tip) in
       let bulge = 0.0016 *. sin (pi *. clamp 0.0 1.0 (f *. 0.85)) in
       shell_point c z_off bulge)
    (fun _ _ -> true);
  orient teeth_mesh
    (fun (x, y, _) -> (x -. cx, y -. (y_front +. depth *. 0.55), 0.0));
  write_solid
    ((if upper then "teeth_upper_" else "teeth_lower_") ^ suffix
     ^ ".glb")
    teeth_mesh 0.007;
  (* gum shell: rows gumline -> gum top, scalloped gumline *)
  let gum_mesh = new_mesh () in
  let grows = 4 in
  add_grid gum_mesh grows ncols
    (fun i c ->
       let f = float_of_int i /. float_of_int grows in
       let scallop =
         0.0012 *. (1.0 -. (col_u c) ** 2.0) *. (1.0 -. f)
       in
       let z_off = -.dir *. (f *. gum_h) +. dir *. scallop in
       let bulge = 0.0012 *. sin (pi *. (0.25 +. 0.6 *. f)) in
       shell_point c z_off bulge)
    (fun _ _ -> true);
  orient gum_mesh
    (fun (x, y, _) -> (x -. cx, y -. (y_front +. depth *. 0.55), 0.0));
  write_solid
    ((if upper then "gum_upper_" else "gum_lower_") ^ suffix ^ ".glb")
    gum_mesh 0.0075;
  Printf.printf
    "  %s arch: %d teeth, arc=%.1fmm width-fit=%.3f crown=%.1fmm\n%!"
    (if upper then "upper" else "lower")
    (List.length teeth) (arc_len *. 1000.0) fit (crown_h *. 1000.0)

(* ---------- strand ribbons on a guide band (brow / lash) ---------- *)

(* [guide i] = root point of band column i (0..n); each strand
   roots on band segment i and follows [strand i] = list of
   centre points from root to tip (excluding root). Ribbon
   width tapers root->tip; [width_dir i] is the in-plane
   width direction at the root. The band is pushed [band_in]
   metres against [face_n] so only strands show. *)
let strand_part path n guide strand width_dir face_n root_w tip_w
    thickness =
  let m = new_mesh () in
  let band_row row i =
    let g = guide i in
    let inset = if row = 0 then 0.0 else 0.004 in
    add g (scale (-.inset) face_n)
  in
  for row = 0 to 1 do
    for i = 0 to n do
      ignore (push_vert m (band_row row i) face_n)
    done
  done;
  let band_idx row i = row * (n + 1) + i in
  for i = 0 to n - 1 do
    push_tri m (band_idx 0 i) (band_idx 1 i) (band_idx 1 (i + 1));
    push_tri m (band_idx 0 i) (band_idx 1 (i + 1)) (band_idx 0 (i + 1))
  done;
  for i = 0 to n - 1 do
    let pts = strand i in
    let nseg = List.length pts in
    let wd = width_dir i in
    let prev = ref (band_idx 0 i, band_idx 0 (i + 1)) in
    List.iteri
      (fun k centre ->
         let f = float_of_int (k + 1) /. float_of_int nseg in
         let w = (root_w *. (1.0 -. f) +. tip_w *. f) /. 2.0 in
         let a = push_vert m (add centre (scale w wd)) face_n in
         let b = push_vert m (sub centre (scale w wd)) face_n in
         let (pa, pb) = !prev in
         push_tri m pa b a;
         push_tri m pa pb b;
         prev := (a, b))
      pts
  done;
  orient m (fun _ -> face_n);
  write_solid path m thickness

let build_brow p cx suffix side_sign side_name =
  let n = geti p "brow_strands" in
  let span = mm (get p "brow_span_mm") in
  let arch = mm (get p "brow_arch_mm") in
  let slope = tan (get p "brow_angle_deg" *. pi /. 180.0) in
  let guide_pt f =
    let dx = side_sign *. (0.010 +. span *. f) in
    let z =
      0.0435 +. arch *. sin (pi *. (f ** 0.9))
      +. slope *. span *. (f -. 0.35)
    in
    (cx +. dx, panel_y dx z -. 0.0012, z)
  in
  let guide i = guide_pt (float_of_int i /. float_of_int n) in
  let sweep = ratio p "brow_sweep" in
  let base_len = mm (get p "brow_length_mm") in
  let strand i =
    let f = (float_of_int i +. 0.5) /. float_of_int n in
    let root = guide_pt f in
    let tangent =
      unit (sub (guide_pt (min 1.0 (f +. 0.02)))
              (guide_pt (max 0.0 (f -. 0.02))))
    in
    (* hairs sweep toward the tail, lift off the skin, and
       stand more upright at the brow head *)
    let up = 0.85 -. 0.55 *. f in
    let dir =
      unit
        (add (scale (0.25 +. 0.95 *. sweep) tangent)
           (add (scale up (0.0, 0.0, 1.0)) (0.0, -0.38, 0.0)))
    in
    let len =
      base_len *. (0.65 +. 0.55 *. sin (pi *. f))
      *. (0.85 +. 0.3 *. rng_unit ())
    in
    let nseg = 4 in
    List.init nseg (fun k ->
        let t = float_of_int (k + 1) /. float_of_int nseg in
        (* slight droop toward the tip *)
        add root
          (add (scale (len *. t) dir)
             (0.0, -0.0012 *. t *. t, -.0.18 *. len *. t *. t)))
  in
  let width_dir i =
    let f = (float_of_int i +. 0.5) /. float_of_int n in
    unit (sub (guide_pt (min 1.0 (f +. 0.02)))
            (guide_pt (max 0.0 (f -. 0.02))))
  in
  let spacing = span /. float_of_int n in
  let root_w = spacing *. 0.9 *. ratio p "brow_thickness" *. 1.4 in
  strand_part
    ("brow_" ^ side_name ^ "_" ^ suffix ^ ".glb")
    n guide strand width_dir (0.0, -1.0, 0.0) root_w
    (root_w *. 0.25) 0.00016

let build_lash p cx suffix side_sign side_name upper =
  let n =
    geti p (if upper then "lash_strands_upper" else "lash_strands_lower")
  in
  if n = 0 then begin
    (* zero strands: hidden placeholder so part= still loads,
       registered in face_parts.humanoc (eye veins=0 pattern) *)
    let m = ellipsoid_cap (cx, 0.03, eye_z) (0.002, 0.002, 0.002)
        1.2 (-1.0) in
    orient m (fun _ -> (0.0, -1.0, 0.0));
    write_solid
      ((if upper then "lash_upper_" else "lash_lower_") ^ side_name
       ^ "_" ^ suffix ^ ".glb")
      m 0.0005
  end else begin
    let ex = cx +. side_sign *. eye_dx in
    let ey = panel_y (side_sign *. eye_dx) eye_z -. 0.0065 in
    let lid_rx = 0.0148 and lid_rz = 0.0078 in
    (* arc parameter f in [0,1] inner -> outer corner *)
    let arc_pt f =
      let a =
        if upper then pi *. (1.0 -. f) else pi +. pi *. f
      in
      (* f=0 inner corner (dx toward midline), f=1 outer *)
      let dx = side_sign *. lid_rx *. cos a in
      let z = eye_z +. lid_rz *. sin a in
      (ex +. dx, ey -. 0.0015 *. sin (pi *. f), z)
    in
    let guide i = arc_pt (float_of_int i /. float_of_int n) in
    let curl = ratio p "lash_curl" in
    let flare = ratio p "lash_flare" in
    let base_len =
      mm (get p "lash_length_mm") *. (if upper then 1.0 else 0.55)
    in
    let strand i =
      let f = (float_of_int i +. 0.5) /. float_of_int n in
      let root = arc_pt f in
      let len =
        base_len *. (0.45 +. 0.75 *. (sin (pi *. (0.15 +. 0.7 *. f)) ** 1.2))
        *. (0.85 +. 0.3 *. rng_unit ())
      in
      (* direction starts forward (-Y) and rotates up (upper)
         or down (lower) by curl along the strand; flare fans
         strands toward the outer corner *)
      let nseg = 4 in
      let pos = ref root in
      List.init nseg (fun k ->
          let t = float_of_int (k + 1) /. float_of_int nseg in
          let ang =
            (if upper then 1.0 else -1.0)
            *. (0.25 +. 1.15 *. curl) *. t
          in
          let dir =
            unit
              ( side_sign *. flare *. 0.45 *. (f -. 0.35),
                -.cos ang,
                sin ang )
          in
          pos := add !pos (scale (len /. float_of_int nseg) dir);
          !pos)
    in
    let width_dir i =
      let f = (float_of_int i +. 0.5) /. float_of_int n in
      unit (sub (arc_pt (min 1.0 (f +. 0.02)))
              (arc_pt (max 0.0 (f -. 0.02))))
    in
    let spacing = pi *. lid_rx /. float_of_int n in
    let root_w = spacing *. 0.55 *. ratio p "lash_thickness" *. 1.25 in
    strand_part
      ((if upper then "lash_upper_" else "lash_lower_") ^ side_name
       ^ "_" ^ suffix ^ ".glb")
      n guide strand width_dir (0.0, -1.0, 0.0) root_w
      (root_w *. 0.2) 0.00013
  end

(* ---------- beard / moustache (guide-band strand ribbons) ---------- *)

(* Hidden placeholder when a strand part has zero strands
   (grey fraction 0, beard_strands=0): part= still loads. *)
let placeholder path cx =
  let m = ellipsoid_cap (cx, 0.03, -0.06) (0.002, 0.002, 0.002) 1.2 (-1.0) in
  orient m (fun _ -> (0.0, -1.0, 0.0)); write_solid path m 0.0005

(* Centre points: root swept along [dir], curl bends the
   tip forward (-Y) and outward (x sign [out]). *)
let strand_pts root dir out curl len =
  List.init 4 (fun k ->
      let t = float_of_int (k + 1) /. 4.0 in
      add root (add (scale (len *. t) dir)
        (out *. 0.25 *. curl *. len *. t *. t,
         -0.38 *. curl *. len *. t *. t, 0.10 *. curl *. len *. t *. t)))

let ribbon_w p =
  0.00115 *. (0.35 +. ratio p "beard_density") *. ratio p "beard_thickness"

(* One strand part from strands sorted along their guide:
   each strand roots on its own guide-band segment (the
   brow/lash strand_part machine -- a 2D root grid would
   share segments/edges and break watertightness).
   Strand = (guide coord, centre pts, width dir, root w);
   [guide_pt] maps a guide coord to the band point. *)
let sorted_strand_part path cx guide_pt strands =
  match strands with
  | [] -> placeholder path cx
  | [ _ ] -> placeholder path cx (* 1 strand: no band; registered *)
  | _ ->
      let arr = Array.of_list strands in
      let n = Array.length arr in
      let coord i = let (c, _, _, _) = arr.(i) in c in
      let guide i =
        let c =
          if i = 0 then coord 0 -. (coord 1 -. coord 0) /. 2.0
          else if i = n then coord (n - 1) +. (coord (n - 1) -. coord (n - 2)) /. 2.0
          else (coord (i - 1) +. coord i) /. 2.0
        in
        guide_pt c
      in
      strand_part path n guide
        (fun i -> let (_, pts, _, _) = arr.(i) in pts)
        (fun i -> let (_, _, wd, _) = arr.(i) in wd)
        (0.0, -1.0, 0.0)
        (let (_, _, _, w) = arr.(0) in w)
        (let (_, _, _, w) = arr.(0) in w *. 0.25)
        0.00016

(* Beard guide root on the jaw line: angle 0 = chin front,
   coverage sets half-angle 25..90 deg (solve.rt); centre
   below the lower lip, sides rise to the cheeks. Strand
   bodies hang from the guide and cover the jaw/chin;
   band jitter scales length (root depth variation). *)
let beard_root cx half a_deg =
  let a = a_deg *. pi /. 180.0 in
  let dx = 0.062 *. sin a in
  let side = abs_float a_deg /. half in
  let z = -0.070 +. 0.032 *. (side ** 1.5) in
  (cx +. dx, panel_y dx z -. 0.0005, z)

let build_beard p cx suffix =
  let n = geti p "beard_strands" in
  let half = 25.0 +. 65.0 *. ratio p "beard_coverage" in
  let curl = ratio p "beard_curl" in
  let base = ref [] and grey = ref [] in
  for i = 0 to n - 1 do
    let u = (float_of_int i +. rng_unit ()) /. float_of_int n in
    let a_deg = (2.0 *. u -. 1.0) *. half in
    let band = rng_unit () in
    let is_grey = rng_unit () < ratio p "beard_grey" in
    let centre = 1.0 -. abs_float a_deg /. half in
    let len = mm (get p "beard_length_mm") *. (0.45 +. 0.55 *. centre)
              *. (0.7 +. 0.6 *. band) *. (0.8 +. 0.4 *. rng_unit ()) in
    let (rx, ry, rz) = beard_root cx half a_deg in
    let a = a_deg *. pi /. 180.0 in
    let dir = unit (0.38 *. sin a, -0.30, -1.0) in
    let wd = unit (sub (beard_root cx half (a_deg +. 1.0))
                     (beard_root cx half (a_deg -. 1.0))) in
    let strand = (a_deg,
      strand_pts (rx, ry -. 0.0005, rz) dir (sin a) curl len, wd, ribbon_w p) in
    if is_grey then grey := strand :: !grey else base := strand :: !base
  done;
  let by_angle l =
    List.sort (fun (a, _, _, _) (b, _, _, _) -> compare a b) l in
  Printf.printf "  beard: %d strands (%d grey) half-angle=%.0fdeg\n%!"
    n (List.length !grey) half;
  sorted_strand_part ("beard_" ^ suffix ^ ".glb") cx
    (beard_root cx half) (by_angle !base);
  sorted_strand_part ("beard_grey_" ^ suffix ^ ".glb") cx
    (beard_root cx half) (by_angle !grey)

let build_moustache p cx suffix =
  let n = geti p "moustache_strands" in
  let per_side = (n + 1) / 2 in
  let curl = 0.6 *. ratio p "beard_curl" in
  let base = ref [] and grey = ref [] in
  for i = 0 to n - 1 do
    let side = if i < per_side then 1.0 else -1.0 in
    let local = if i < per_side then i else i - per_side in
    let denom = if side > 0.0 then per_side else n - per_side in
    let f = (float_of_int local +. rng_unit ()) /. float_of_int (max 1 denom) in
    let band = rng_unit () in
    let is_grey = rng_unit () < ratio p "beard_grey" in
    let dx = side *. (0.002 +. 0.024 *. f) in
    let z = -0.035 -. 0.003 *. band in
    let root = (cx +. dx, panel_y dx z -. 0.001, z) in
    let len = mm (get p "moustache_length_mm") *. (0.55 +. 0.65 *. f)
              *. (0.8 +. 0.4 *. rng_unit ()) in
    let dir = unit (side *. (0.20 +. 0.60 *. f), -0.38, -1.0) in
    let strand = (dx, strand_pts root dir side curl len,
                  (1.0, 0.0, 0.0), ribbon_w p *. 0.9) in
    if is_grey then grey := strand :: !grey else base := strand :: !base
  done;
  let by_dx l = List.sort (fun (a, _, _, _) (b, _, _, _) -> compare a b) l in
  Printf.printf "  moustache: %d strands (%d grey)\n%!" n (List.length !grey);
  let guide_pt dx = (cx +. dx, panel_y dx (-0.035) -. 0.0005, -0.035) in
  sorted_strand_part ("moustache_" ^ suffix ^ ".glb") cx guide_pt (by_dx !base);
  sorted_strand_part ("moustache_grey_" ^ suffix ^ ".glb") cx guide_pt
    (by_dx !grey)

(* ---------- one face ---------- *)

let build_face variant cx =
  let p = variant_params variant in
  rng_seed (int_of_float (get p "seed"));
  Printf.printf
    "face %s: teeth/arch=%d arch=%.0fx%.0fmm crown=%.1fmm \
     brow=%d strands/side len=%.1fmm lash=%d+%d len=%.1fmm \
     curl=%.0f\n%!"
    variant (geti p "teeth_per_arch") (get p "arch_width_mm")
    (get p "arch_depth_mm") (get p "crown_height_mm")
    (geti p "brow_strands") (get p "brow_length_mm")
    (geti p "lash_strands_upper") (geti p "lash_strands_lower")
    (get p "lash_length_mm") (get p "lash_curl");
  build_face_panel cx variant;
  build_nose cx variant;
  build_cavity cx variant;
  build_tongue p cx variant;
  build_lip cx variant true 0.0036;
  build_lip cx variant false 0.0044;
  (* upper gumline behind the upper lip; lower crowns start
     mouth_open below the upper tips *)
  let upper_gumline = mouth_z +. 0.012 in
  let upper_tip =
    upper_gumline -. mm (get p "crown_height_mm")
  in
  let lower_gumline =
    upper_tip -. mm (get p "mouth_open_mm")
    -. mm (get p "crown_height_mm") *. 0.92
  in
  build_arch p cx variant true upper_gumline;
  build_arch p cx variant false lower_gumline;
  build_eye cx variant 1.0 "l";
  build_eye cx variant (-1.0) "r";
  build_brow p cx variant 1.0 "l";
  build_brow p cx variant (-1.0) "r";
  build_lash p cx variant 1.0 "l" true;
  build_lash p cx variant (-1.0) "r" true;
  build_lash p cx variant 1.0 "l" false;
  build_lash p cx variant (-1.0) "r" false;
  build_beard p cx variant;
  build_moustache p cx variant

let () =
  build_face "a" (-0.095);
  build_face "b" 0.095
