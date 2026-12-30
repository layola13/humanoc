(* Eye wiring example (line 6, hb_plugins_eye): the full chain
   parameters -> eye geometry -> bob render, landed through the
   existing project form (part= + mat= lines, rig=none). No project
   parsing was changed for this example.

   What is real here: this OCaml glue mirrors the parameter
   semantics of crates/hb_plugins_eye (the Rattle crate is the
   authority; hb_cli exposes no eye command yet, so Extract does
   not consume these parameters -- registered in eye.humanoc and
   in bob_drive.rt, not faked). Mirrored formulas:
     iris_procedural::GLOBE_DIAMETER_MM = 26.18, IRIS_RADIUS_MM
       = 6.04, iris_radius_procedural (0.774 + size*0.452),
       pupil_authored (0.245 + pupil*0.43), pupil_opening at
       response 0 (= authored), vessel_reach_mm /
       vessel_exposure shape, sclera_tint (colour in .humanoc),
       VESSEL_DEEP / VESSEL_FINE counts and widths,
       VESSEL_ROOT_RADIUS_MM ring, per-side stroma seeds.
     eye_params::ProceduralEyeValues defaults (iris #845229,
       inner #c5843e) and slider ranges (validation below);
       EyeLayerParam cornea.size range/default for the cornea
       bulge scale.
     eye_motion::vergence_channel: each eye yaws inward by
       atan((ipd/2)/fixation), ipd 63 mm, fixation 0.24 m by
       default (= the camera distance, so the pair fixates the
       camera). The yaw is baked into the part geometry: a static
       pose, because the project form has no per-part transform
       and bob clips are bone-only (no morph/lid channels).

   Geometry per eye (GLB via tools/glb.ml, never OBJ): sclera
   hb_geometry note: these are parametric eye surfaces
   (iris/cornea/lid), not regular primitives -- the mesh
   stays custom here, Glb.write only serializes it.
   shell with the front cap cut at the limbus, vessel ribbons on
   the sclera, iris annulus with relief noise + collarette bump
   (stroma approximation -- the 768px texture bake has no
   project form: mat= has no texture= key, see bob_drive
   MatTexture/Unwired), inner iris annulus (inner_mix), limbal
   ring, pupil disc recessed by iris_depth, cornea cap shell
   (alpha + clearcoat in .humanoc; true refraction/transmission
   is not in the project form), upper/lower lid shells at a
   static openness (blink/gaze animation blocked: lid_channels
   has no bob surface).

   Two parameter sets side by side (left/right independent, as
   ProceduralEyePair resolve): left is near the procedural reset
   (brown iris, pupil 40), right contrasts (blue iris, pupil 75
   dilated, larger iris, stronger limbal ring, fewer veins, lid
   more closed). Override per run:
     HUMANOC_EYE_L="pupil_size=80,iris_size=60"
     HUMANOC_EYE_R="veins=70,cornea_size=0.18"
     HUMANOC_EYE_FIXATION_M=0.25
   Keys are the procedural sliders (0..100, rotation 0..360,
   seed 0..99999) plus cornea_size (0.145..0.185). Unknown keys
   / out-of-range values fail loudly (no silent clamping, same
   rule as eye_params validate). Colours live in eye.humanoc
   part= lines, so a colour change means editing both files;
   gen prints the resolved geometry summary on every run.

   Coordinates: metres, Z up, front toward -Y (camera side, as
   in smoke/human). Left eye at x=+31.5 mm (subject's left when
   facing -Y, matching smoke eye_l). Generated .glb parts are
   gitignored (examples/*/*.glb) and regenerated on every
   build/render by tools/humanoc.ml (cwd = this directory). *)
#use "../../tools/glb.ml";;

let fail fmt =
  Printf.ksprintf (fun msg -> prerr_endline ("eye gen: " ^ msg); exit 1) fmt

let pi = 4.0 *. atan 1.0
let clamp lo hi v = max lo (min hi v)
let smooth a b x =
  let t = clamp 0.0 1.0 ((x -. a) /. (b -. a)) in
  t *. t *. (3.0 -. 2.0 *. t)

(* ---------- parameters (mirror hb_plugins_eye registries) ---------- *)

type params = (string * float) list

(* key, min, max, left default, right default *)
let registry =
  [ ("iris_size", 0., 100., 50., 62.);
    ("pupil_size", 0., 100., 40., 75.);
    ("limbal_ring", 0., 100., 55., 82.);
    ("veins", 0., 100., 55., 15.);
    ("vessel_reach", 0., 100., 65., 65.);
    ("iris_depth", 0., 100., 55., 55.);
    ("wetness", 0., 100., 62., 62.);
    ("inner_mix", 0., 100., 35., 10.);
    ("fibres", 0., 100., 50., 50.);
    ("fractal", 0., 100., 50., 50.);
    ("crypts", 0., 100., 50., 65.);
    ("furrows", 0., 100., 50., 35.);
    ("relief", 0., 100., 50., 50.);
    ("rotation", 0., 360., 0., 40.);
    ("seed", 0., 99999., 80997., 7891.);
    (* EyeLayerParam eye.cornea.size, ratio, default 0.165 *)
    ("cornea_size", 0.145, 0.185, 0.165, 0.175) ]

let defaults side : params =
  List.map
    (fun (k, _, _, l, r) -> (k, if side = "l" then l else r))
    registry

let get (p : params) key = List.assoc key p
let ratio p key = get p key *. 0.01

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
               fail "%s: unknown eye parameter %S (known: %s)" what key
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

let side_params side =
  let base = defaults side in
  let env = "HUMANOC_EYE_" ^ String.uppercase_ascii side in
  match Sys.getenv_opt env with
  | None -> base
  | Some text -> parse_params env base text

let fixation_m =
  match Sys.getenv_opt "HUMANOC_EYE_FIXATION_M" with
  | None -> 0.24
  | Some text ->
      let v =
        try float_of_string text
        with _ -> fail "HUMANOC_EYE_FIXATION_M=%S is not a number" text
      in
      if classify_float v = FP_nan || v <= 0.05 || v > 10.0 then
        fail "HUMANOC_EYE_FIXATION_M=%g out of range (0.05, 10]" v;
      v

(* ---------- vec3 ---------- *)

type v3 = float * float * float

let add (a, b, c) (d, e, f) : v3 = (a +. d, b +. e, c +. f)
let sub (a, b, c) (d, e, f) : v3 = (a -. d, b -. e, c -. f)
let scale s (a, b, c) : v3 = (s *. a, s *. b, s *. c)
let dot (a, b, c) (d, e, f) = a *. d +. b *. e +. c *. f
let cross (a, b, c) (d, e, f) : v3 =
  (b *. f -. c *. e, c *. d -. a *. f, a *. e -. b *. d)
let norm v = sqrt (dot v v)
let unit v = scale (1.0 /. norm v) v

(* ---------- mesh builder ---------- *)

(* verts kept reversed with a count: push is O(1), reversed once
   at write/orient time. *)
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

(* Grid patch: [point i j] for i in [0,ni], j in [0,nj]; quads whose
   centre fails [keep] are dropped (lid shells). Winding is fixed
   afterwards by [orient], so grid order only needs consistency. *)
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

(* Flip all triangles if the average face normal opposes [ref_dir]
   sampled at the mesh centroid (outward for shells/discs facing
   the camera). Deterministic; fails loudly on a degenerate mesh. *)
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

(* Weld vertices by quantised position (grid seams, pupil centre,
   vessel hub), dropping degenerate triangles. Bob Verify demands
   every part watertight, one piece, volume > 0, so every shell
   below is thickened into a closed solid before writing. *)
let weld m =
  let verts = Array.of_list (List.rev m.verts_rev) in
  let table = Hashtbl.create 4096 in
  let remap = Array.make (Array.length verts) (-1) in
  let out = ref [] in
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
           let j = List.length !out in
           Hashtbl.add table key j;
           remap.(i) <- j;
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

(* Thicken an oriented front shell into a closed solid: back
   surface offset [t] metres against the vertex normals, rim
   quads along boundary edges (directed edges with no reverse). *)
let write_solid path m t =
  let (verts, tris) = weld m in
  let n = Array.length verts in
  let directed = Hashtbl.create 8192 in
  List.iter
    (fun (a, b, c) ->
       List.iter (fun e -> Hashtbl.replace directed e ()) [ (a, b); (b, c); (c, a) ])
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
    Array.map (fun (pos, nrm) -> (sub pos (scale t nrm), scale (-1.0) nrm)) verts
  in
  let all_verts = Array.to_list verts @ Array.to_list back_verts in
  let back_tris = List.map (fun (a, b, c) -> (a + n, c + n, b + n)) tris in
  (* Rim traverses each boundary edge opposite the front surface
     so every directed edge pairs with exactly one reverse. *)
  let rim_tris =
    List.concat_map
      (fun (a, b) -> [ (b, a, a + n); (b, a + n, b + n) ])
      boundary
  in
  Glb.write path all_verts (tris @ back_tris @ rim_tris)

(* ---------- deterministic RNG (veins / relief) ---------- *)

let rng_state = ref 1
let rng_seed s = rng_state := (s land 0x3fffffff) lor 1
let rng_unit () =
  (* Numerical Recipes LCG; own stream, seeded from the registry
     per-side stroma seeds + SCLERA_SEED 627491 (iris_procedural). *)
  rng_state := (!rng_state * 1664525 + 1013904223) land 0x3fffffff;
  float_of_int !rng_state /. float_of_int 0x40000000

(* ---------- one eye ---------- *)

let globe_r = 0.02618 /. 2.0 (* GLOBE_DIAMETER_MM 26.18 *)
let ipd_m = 0.063

let build_eye side centre_x lid_line =
  let p = side_params side in
  let centre : v3 = (centre_x, 0.0, 0.0) in
  (* Vergence: gaze axis aims at the fixation point on the midline
     (eye_motion vergence_channel, baked static pose). *)
  let target : v3 = (0.0, -.fixation_m, 0.0) in
  let gaze = unit (sub target centre) in
  let vergence_deg =
    atan ((ipd_m /. 2.0) /. fixation_m) *. 180.0 /. pi
  in
  let u = unit (cross (0.0, 0.0, 1.0) gaze) in
  let v = cross gaze u in
  (* Unit direction at polar angle theta from the gaze axis,
     azimuth phi in the (u, v) plane. *)
  let dir theta phi : v3 =
    add (scale (cos theta) gaze)
      (add (scale (sin theta *. cos phi) u)
         (scale (sin theta *. sin phi) v))
  in
  let on_sphere radius theta phi =
    let d = dir theta phi in
    (add centre (scale radius d), d)
  in
  (* Iris / pupil radii: iris_radius_procedural + pupil_authored,
     pupil_opening at response 0. *)
  let iris_r =
    0.00604 *. (0.774 +. ratio p "iris_size" *. 0.452)
  in
  let pupil_ratio = 0.245 +. ratio p "pupil_size" *. 0.43 in
  let pupil_r = iris_r *. pupil_ratio in
  let theta_limbus = asin (clamp (-1.0) 1.0 (iris_r /. globe_r)) in
  let rot = get p "rotation" *. pi /. 180.0 in
  rng_seed (627491 + int_of_float (get p "seed"));
  (* --- sclera: shell from the limbus cut to the back pole --- *)
  let sclera = new_mesh () in
  add_grid sclera 28 64
    (fun i j ->
       let theta =
         theta_limbus
         +. (pi -. theta_limbus) *. float_of_int i /. 28.0
       in
       on_sphere globe_r theta (2.0 *. pi *. float_of_int j /. 64.0))
    (fun _ _ -> true);
  orient sclera (fun c -> sub c centre);
  write_solid ("sclera_" ^ side ^ ".glb") sclera 0.0004;
  (* --- vessels: ribbons wandering from the root ring toward the
     limbus; count/width from VESSEL_DEEP/FINE scaled by the veins
     slider, exposure gate from vessel_exposure shape. Widths are
     exaggerated x3 (registered approximation: true 0.02-0.09 mm
     is subpixel at this framing). --- *)
  let veins = new_mesh () in
  let reach_mm = 10.5 -. ratio p "vessel_reach" *. 5.35 in
  (* Hidden attachment band inside the globe: each vessel strip
     shares one boundary edge of this annulus band, so the veins
     part is a single manifold piece (bob Verify: watertight,
     pieces = 1, genus >= 0); only the on-sclera run is visible. *)
  let band_cols = 160 in
  let band_idx i j = i * (band_cols + 1) + j in
  for i = 0 to 2 do
    for j = 0 to band_cols do
      let (pos, nrm) =
        on_sphere (globe_r -. 0.0006) (1.25 +. 0.1 *. float_of_int i)
          (2.0 *. pi *. float_of_int j /. float_of_int band_cols)
      in
      ignore (push_vert veins pos nrm)
    done
  done;
  for i = 0 to 1 do
    for j = 0 to band_cols - 1 do
      push_tri veins (band_idx i j) (band_idx (i + 1) j)
        (band_idx (i + 1) (j + 1));
      push_tri veins (band_idx i j) (band_idx (i + 1) (j + 1))
        (band_idx i (j + 1))
    done
  done;
  let band_used = Array.make band_cols false in
  let add_vessel width_mm root_mm =
    let col = ref (int_of_float (rng_unit () *. float_of_int band_cols)
                   mod band_cols) in
    while band_used.(!col) do
      col := (!col + 1) mod band_cols
    done;
    band_used.(!col) <- true;
    let phi =
      ref (2.0 *. pi *. (float_of_int !col +. 0.5)
           /. float_of_int band_cols)
    in
    let theta = ref (asin (clamp 0.0 1.0 (root_mm *. 0.001 /. globe_r))) in
    let steps = 40 in
    (* a is the -phi side of the strip, b the +phi side *)
    let prev = ref (Some (band_idx 0 !col, band_idx 0 (!col + 1))) in
    for s = 0 to steps do
      let frac = float_of_int s /. float_of_int steps in
      let d_mm = sin !theta *. globe_r *. 1000.0 in
      let exposure =
        ratio p "veins" *. smooth (reach_mm -. 1.0) (reach_mm +. 1.65) d_mm
      in
      let w =
        width_mm *. 0.001 *. 3.0
        *. (0.35 +. 0.65 *. exposure) *. (1.0 -. 0.6 *. frac)
      in
      let d = dir !theta !phi in
      let pos = add centre (scale (globe_r +. 0.00005) d) in
      (* tangent along -theta (toward limbus), side across it *)
      let tangent = unit (sub (dir (!theta -. 0.01) !phi) d) in
      let side_v = unit (cross d tangent) in
      let a = push_vert veins (add pos (scale (w /. 2.0) side_v)) d in
      let b = push_vert veins (sub pos (scale (w /. 2.0) side_v)) d in
      (match !prev with
       | Some (pa, pb) ->
           push_tri veins pa b a;
           push_tri veins pa pb b
       | None -> ());
      prev := Some (a, b);
      theta := !theta -. (0.008 +. rng_unit () *. 0.016);
      phi := !phi +. (rng_unit () -. 0.5) *. 0.05
    done
  in
  let n_deep = int_of_float (21.0 *. ratio p "veins" +. 0.5) in
  let n_fine = int_of_float (48.0 *. ratio p "veins" +. 0.5) in
  for _ = 1 to n_deep do
    add_vessel (0.059 +. rng_unit () *. 0.031) 11.75
  done;
  for _ = 1 to n_fine do
    add_vessel (0.019 +. rng_unit () *. 0.024) 13.5
  done;
  if n_deep + n_fine > 0 then begin
    orient veins (fun c -> sub c centre);
    write_solid ("veins_" ^ side ^ ".glb") veins 0.00006
  end else
    (* veins=0: still emit a degenerate-free part (tiny patch
       behind the globe) so the project part= line always loads;
       registered in eye.humanoc. *)
    write_solid ("veins_" ^ side ^ ".glb")
      (let m = new_mesh () in
       add_grid m 2 4
         (fun i j ->
            on_sphere (globe_r *. 0.5) (pi -. 0.05 *. float_of_int i)
              (0.05 *. float_of_int j))
         (fun _ _ -> true);
       orient m (fun c -> sub c centre);
       m)
      0.0001;
  (* --- iris annulus (outer) + inner annulus: recessed by
     iris_depth, relief noise from fibres/fractal/crypts/furrows
     sliders (stroma field approximation, not the texture bake).
     Rings follow the globe curvature at globe_r - depth. --- *)
  let depth = 0.0002 +. ratio p "iris_depth" *. 0.0006 in
  let iris_radius_sphere = globe_r -. depth in
  let relief_amp =
    0.00004 *. ratio p "relief"
    *. (0.5 +. ratio p "fibres") *. (0.5 +. ratio p "fractal")
  in
  let collar = 0.285 in
  let iris_point r_ratio phi =
    let r = iris_r *. r_ratio in
    let theta = asin (clamp 0.0 1.0 (r /. iris_radius_sphere)) in
    let d = dir theta phi in
    let bump =
      (* collarette ridge (crypts) + furrow grooves + fibre noise *)
      ratio p "crypts" *. 0.00006
      *. exp (-. (((r_ratio -. collar) /. 0.09) ** 2.0))
      -. ratio p "furrows" *. 0.00003
         *. (0.5 +. 0.5 *. cos (r_ratio *. 40.0))
      +. relief_amp *. sin (phi *. 90.0 +. r_ratio *. 22.0 +. rot)
         *. sin (phi *. 37.0 -. r_ratio *. 13.0)
    in
    (add centre (scale (iris_radius_sphere +. bump) d), d)
  in
  let annulus r0 r1 rings =
    let m = new_mesh () in
    add_grid m rings 96
      (fun i j ->
         let r = r0 +. (r1 -. r0) *. float_of_int i /. float_of_int rings in
         iris_point r (2.0 *. pi *. float_of_int j /. 96.0))
      (fun _ _ -> true);
    orient m (fun _ -> gaze);
    m
  in
  let inner_boundary =
    pupil_ratio +. (1.0 -. pupil_ratio) *. (0.2 +. 0.55 *. ratio p "inner_mix")
  in
  write_solid ("iris_" ^ side ^ ".glb") (annulus inner_boundary 1.0 10) 0.00012;
  write_solid ("iris_inner_" ^ side ^ ".glb")
    (annulus pupil_ratio inner_boundary 6) 0.00012;
  (* --- limbal ring: bridges iris edge to the sclera cut; width
     and darkness scale with the limbal_ring slider (colour is in
     .humanoc; width is geometry here). --- *)
  let limbal_w = 0.03 +. ratio p "limbal_ring" *. 0.10 in
  let limbal = new_mesh () in
  add_grid limbal 3 96
    (fun i j ->
       let r_ratio = 1.0 -. limbal_w +. limbal_w *. 1.06
                     *. float_of_int i /. 3.0 in
       let r = iris_r *. r_ratio in
       let theta = asin (clamp 0.0 1.0 (r /. (globe_r +. 0.00003))) in
       on_sphere (globe_r +. 0.00003) theta
         (2.0 *. pi *. float_of_int j /. 96.0))
    (fun _ _ -> true);
  orient limbal (fun _ -> gaze);
  write_solid ("limbal_" ^ side ^ ".glb") limbal 0.0001;
  (* --- pupil: black disc recessed behind the iris plane --- *)
  let pupil = new_mesh () in
  add_grid pupil 4 64
    (fun i j ->
       let r = pupil_r *. 1.02 *. float_of_int i /. 4.0 in
       let theta =
         asin (clamp 0.0 1.0 (r /. (iris_radius_sphere -. 0.0004)))
       in
       on_sphere (iris_radius_sphere -. 0.0004) theta
         (2.0 *. pi *. float_of_int j /. 64.0))
    (fun _ _ -> true);
  orient pupil (fun _ -> gaze);
  write_solid ("pupil_" ^ side ^ ".glb") pupil 0.00012;
  (* --- cornea: cap shell bulging past the limbus; bulge scales
     with eye.cornea.size around its 0.165 default. Material
     (alpha/clearcoat/roughness from wetness) is in .humanoc. --- *)
  let bulge = 0.00055 *. (get p "cornea_size" /. 0.165) in
  let cornea_r = globe_r +. bulge in
  let theta_cornea =
    asin (clamp 0.0 1.0 (iris_r *. 1.06 /. cornea_r))
  in
  let cornea = new_mesh () in
  add_grid cornea 10 96
    (fun i j ->
       on_sphere cornea_r
         (theta_cornea *. float_of_int i /. 10.0)
         (2.0 *. pi *. float_of_int j /. 96.0))
    (fun _ _ -> true);
  orient cornea (fun c -> sub c centre);
  write_solid ("cornea_" ^ side ^ ".glb") cornea 0.00008;
  (* --- lids: skin shells over the globe at a static openness
     (lid_line in unit-sphere z; right eye lower = mid-blink
     pose approximation, animation blocked). --- *)
  let lid = new_mesh () in
  let lid_point i j =
    let theta = 1.85 *. float_of_int i /. 54.0 in
    on_sphere (globe_r +. 0.0009) theta
      (2.0 *. pi *. float_of_int j /. 144.0)
  in
  (* Side bridges (|cos phi| near 1, the canthi) join upper and
     lower shells into one piece, as bob Verify requires. *)
  let lid_keep i j =
    let theta = 1.85 *. (float_of_int i +. 0.5) /. 54.0 in
    let phi = 2.0 *. pi *. (float_of_int j +. 0.5) /. 144.0 in
    let z = sin theta *. sin phi in
    z > lid_line || z < -0.60
    || (theta > 1.0 && abs_float (cos phi) > 0.80)
  in
  add_grid lid 54 144 lid_point lid_keep;
  orient lid (fun c -> sub c centre);
  write_solid ("lid_" ^ side ^ ".glb") lid 0.0005;
  Printf.printf
    "eye %s: iris_r=%.2fmm pupil_r=%.2fmm (ratio %.3f) \
     vergence=%.2fdeg fixation=%.2fm veins=%d+%d lid_line=%.2f \
     cornea_bulge=%.2fmm\n%!"
    side (iris_r *. 1000.0) (pupil_r *. 1000.0) pupil_ratio
    vergence_deg fixation_m n_deep n_fine lid_line (bulge *. 1000.0)

let () =
  (* Skin backdrop panel behind the pair (eyes protrude from it):
     a thickened grid solid, like every other part here. *)
  let backdrop = new_mesh () in
  add_grid backdrop 8 8
    (fun i j ->
       ( (-0.18 +. 0.36 *. float_of_int j /. 8.0, 0.016,
          -0.11 +. 0.22 *. float_of_int i /. 8.0),
         (0.0, -1.0, 0.0) ))
    (fun _ _ -> true);
  orient backdrop (fun _ -> (0.0, -1.0, 0.0));
  write_solid "backdrop.glb" backdrop 0.02;
  build_eye "l" (ipd_m /. 2.0) 0.42;
  build_eye "r" (-.ipd_m /. 2.0) 0.30
