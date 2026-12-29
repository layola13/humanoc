(* Hair example parts (line 7): two mannequin busts wearing the
   same authored groom under two parameter sets, so length /
   density / colour contrast is visible in one frame.

   Semantics authority is crates/hb_plugins_hair (groom.rt strand
   generation + strand_mesh.rt tube bake); this OCaml glue mirrors
   those formulas exactly (splitmix64 hash01, arc-length resample
   to 24 samples, elliptical lock offsets, frizz, length-% root
   scaling, 3-sided tapered tubes face-glued to a scalp cap, groom-mm -> scene-m frame map)
   because hb_cli exposes no groom-bake command yet -- registered
   next step, not faked (same pattern as examples/human).
   Lock placement below is example data: rings of locks over a
   scalp ellipsoid, front locks shortened to a fringe, face sector
   left open.

   Parameter sets (groom settings; ranges per groom_params.rt,
   checked loudly below):
     A (left,  x=-0.30): length=55%  density=3800  dark brown
     B (right, x=+0.30): length=150% density=8800  copper
   density reaches the bake as strands_per_lock = density / 200
   (render subset, cf. strand budgets in groom.rt): A 19, B 44.
   Colour lives on the part= line in hair.humanoc (mat colour);
   per-strand root/tip colour is NOT wired (project form has one
   colour per part) -- registered in hair.humanoc header.

   Run with cwd = this directory (tools/humanoc.ml does that on
   every build/render); generated .glb parts are gitignored. *)
#use "../../tools/glb.ml";;

let pi = 4.0 *. atan 1.0
let fail fmt = Printf.ksprintf (fun m -> failwith ("hair gen: " ^ m)) fmt

(* ---------- vec3 (scene frame: Z up, face toward -y) ---------- *)
type v3 = float * float * float
let vadd (a : v3) (b : v3) : v3 =
  let (x1, y1, z1) = a and (x2, y2, z2) = b in (x1 +. x2, y1 +. y2, z1 +. z2)
let vsub (a : v3) (b : v3) : v3 =
  let (x1, y1, z1) = a and (x2, y2, z2) = b in (x1 -. x2, y1 -. y2, z1 -. z2)
let vmul (a : v3) s : v3 =
  let (x, y, z) = a in (x *. s, y *. s, z *. s)
let vdot (a : v3) (b : v3) =
  let (x1, y1, z1) = a and (x2, y2, z2) = b in
  x1 *. x2 +. y1 *. y2 +. z1 *. z2
let vcross (a : v3) (b : v3) : v3 =
  let (x1, y1, z1) = a and (x2, y2, z2) = b in
  (y1 *. z2 -. z1 *. y2, z1 *. x2 -. x1 *. z2, x1 *. y2 -. y1 *. x2)
let vlen a = sqrt (vdot a a)
let vnorm a =
  let l = vlen a in
  if l <= 1e-12 then (0., 0., 1.) else vmul a (1.0 /. l)

(* ---------- mesh accumulator ---------- *)
type mesh = { mutable verts : (v3 * v3) list; mutable tris : (int * int * int) list;
              mutable nv : int }
let new_mesh () = { verts = []; tris = []; nv = 0 }
let add_vert m v n = m.verts <- (v, n) :: m.verts; m.nv <- m.nv + 1; m.nv - 1
let add_tri m a b c = m.tris <- (a, b, c) :: m.tris
let signed_volume m =
  let arr = Array.of_list (List.rev m.verts) in
  List.fold_left
    (fun acc (a, b, c) ->
       acc +. vdot (fst arr.(a)) (vcross (fst arr.(b)) (fst arr.(c))) /. 6.0)
    0.0 m.tris
let write_mesh path m =
  let vol = signed_volume m in
  if not (vol > 0.0) then
    fail "%s: signed volume %.6g <= 0 (inside-out winding)" path vol;
  Glb.write path (List.rev m.verts) (List.rev m.tris);
  Printf.printf "%s: %d verts, %d tris, volume %.5f m3\n%!"
    path m.nv (List.length m.tris) vol

(* Ellipsoid (centre, radii) with gradient normals; pole fans +
   latitude rings, CCW from outside. *)
let add_ellipsoid m (cx, cy, cz) (rx, ry, rz) n_lon n_lat =
  let point theta phi =
    (cx +. rx *. cos phi *. cos theta,
     cy +. ry *. cos phi *. sin theta,
     cz +. rz *. sin phi)
  in
  let normal (x, y, z) =
    vnorm ((x -. cx) /. (rx *. rx), (y -. cy) /. (ry *. ry),
           (z -. cz) /. (rz *. rz))
  in
  let ring phi =
    Array.init n_lon (fun j ->
        let p = point (2.0 *. pi *. float j /. float n_lon) phi in
        add_vert m p (normal p))
  in
  let bottom = add_vert m (cx, cy, cz -. rz) (0., 0., -1.) in
  let rings =
    Array.init n_lat (fun i ->
        ring (-. pi /. 2.0 +. pi *. float (i + 1) /. float (n_lat + 1)))
  in
  let top = add_vert m (cx, cy, cz +. rz) (0., 0., 1.) in
  for j = 0 to n_lon - 1 do
    let j1 = (j + 1) mod n_lon in
    add_tri m bottom rings.(0).(j1) rings.(0).(j);
    add_tri m rings.(n_lat - 1).(j) rings.(n_lat - 1).(j1) top
  done;
  for i = 0 to n_lat - 2 do
    for j = 0 to n_lon - 1 do
      let j1 = (j + 1) mod n_lon in
      add_tri m rings.(i).(j) rings.(i).(j1) rings.(i + 1).(j1);
      add_tri m rings.(i).(j) rings.(i + 1).(j1) rings.(i + 1).(j)
    done
  done

(* Vertical cylinder (neck), capped. *)
let add_cylinder m (cx, cy) radius z0 z1 n =
  let ring z =
    Array.init n (fun j ->
        let th = 2.0 *. pi *. float j /. float n in
        add_vert m (cx +. radius *. cos th, cy +. radius *. sin th, z)
          (cos th, sin th, 0.))
  in
  let lo = ring z0 and hi = ring z1 in
  let cb = add_vert m (cx, cy, z0) (0., 0., -1.) in
  let ct = add_vert m (cx, cy, z1) (0., 0., 1.) in
  for j = 0 to n - 1 do
    let j1 = (j + 1) mod n in
    add_tri m lo.(j) lo.(j1) hi.(j1);
    add_tri m lo.(j) hi.(j1) hi.(j);
    add_tri m cb lo.(j1) lo.(j);
    add_tri m hi.(j) hi.(j1) ct
  done

(* ---------- groom (mirror of hb_plugins_hair) ---------- *)
(* Head/scalp ellipsoid radii, groom mm: x right, y up, z front. *)
let scalp_radii = (85.0, 115.0, 95.0)
let head_z = 1.45

type lock = { points_mm : v3 list; width_mm : float; depth_mm : float }

(* Rings of locks over the scalp. Azimuth theta from the front
   (+z groom); polar phi from the crown. Front locks sweep less
   (fringe above the brow), the low front sector stays open (face),
   centreline bows out (volume) then drapes down. *)
let author_locks () =
  let (rx, ry, rz) = scalp_radii in
  let smoothstep a b x =
    let t = max 0.0 (min 1.0 ((x -. a) /. (b -. a))) in
    t *. t *. (3.0 -. 2.0 *. t)
  in
  let locks = ref [] in
  List.iter
    (fun (phi0_deg, count) ->
       for j = 0 to count - 1 do
         let theta = 2.0 *. pi *. float j /. float count in
         let frontness = cos theta in
         if not (phi0_deg > 60.0 && frontness > 0.55) then begin
           let sweep_deg =
             78.0 -. 66.0 *. smoothstep 0.3 0.95 frontness
           in
           let points =
             List.init 6 (fun k ->
                 let s = float k /. 5.0 in
                 let phi = (phi0_deg +. sweep_deg *. s) *. pi /. 180.0 in
                 let scale =
                   1.03 +. 0.09 *. sin (pi *. min 1.0 (s *. 1.2))
                 in
                 (rx *. sin phi *. sin theta *. scale,
                  ry *. cos phi *. scale -. 20.0 *. s *. s,
                  rz *. sin phi *. cos theta *. scale))
           in
           locks := { points_mm = points; width_mm = 24.0; depth_mm = 9.0 }
                    :: !locks
         end
       done)
    [ (16.0, 8); (36.0, 12); (56.0, 16); (76.0, 18) ];
  List.rev !locks

(* splitmix64 hash01, identical constants to groom.rt. *)
let hash01 seed index salt =
  let open Int64 in
  let z = ref (add (of_int seed)
                 (add (mul (of_int index) 0x9E3779B97F4A7C15L)
                    (mul (of_int salt) 0xBF58476D1CE4E5B9L))) in
  z := mul (logxor !z (shift_right_logical !z 30)) 0xBF58476D1CE4E5B9L;
  z := mul (logxor !z (shift_right_logical !z 27)) 0x94D049BB133111EBL;
  z := logxor !z (shift_right_logical !z 31);
  Int64.to_float (shift_right_logical !z 11) /. 9007199254740992.0

let guide_samples = 24

(* Arc-length resample, endpoints exact (groom.rt resample). *)
let resample points count =
  let pts = Array.of_list points in
  let n = Array.length pts in
  let seg_len i = vlen (vsub pts.(i + 1) pts.(i)) in
  let total = ref 0.0 in
  for i = 0 to n - 2 do total := !total +. seg_len i done;
  let seg = ref 0 and seg_start = ref 0.0 in
  List.init count (fun k ->
      let target = !total *. float k /. float (count - 1) in
      let rec walk () =
        let sl = seg_len !seg in
        if !seg_start +. sl >= target || !seg + 2 >= n then begin
          let t = if sl > 1e-12 then (target -. !seg_start) /. sl else 0.0 in
          let t = max 0.0 (min 1.0 t) in
          vadd pts.(!seg) (vmul (vsub pts.(!seg + 1) pts.(!seg)) t)
        end else begin
          seg_start := !seg_start +. sl;
          incr seg;
          walk ()
        end
      in
      walk ())

type groom_params = { length_pct : float; density : int; frizz : float;
                      seed : int }

let check_params name p =
  if p.length_pct < 35.0 || p.length_pct > 160.0 then
    fail "%s: hair.length %.1f outside 35..160 (groom_params.rt)"
      name p.length_pct;
  if p.density < 1 || p.density > 20000 then
    fail "%s: hair.density %d outside 1..20000 (groom_params.rt)"
      name p.density;
  if p.frizz < 0.0 || p.frizz > 100.0 then
    fail "%s: hair.frizz %.1f outside 0..100 (groom_params.rt)" name p.frizz

(* Strand centrelines in groom mm (groom.rt generate_strands). *)
let generate_strands locks p per_lock =
  let strands = ref [] in
  List.iteri
    (fun li lock ->
       let centre = Array.of_list (resample lock.points_mm guide_samples) in
       for s = 0 to per_lock - 1 do
         let index = li * per_lock + s in
         let u = hash01 p.seed index 1 and v = hash01 p.seed index 2 in
         let r = sqrt u and angle = 2.0 *. pi *. v in
         let ox = r *. cos angle and oy = r *. sin angle in
         let points =
           Array.init guide_samples (fun k ->
               let t = float k /. float (guide_samples - 1) in
               let spread = 1.0 -. 0.55 *. t in
               let frizz = 0.12 *. p.frizz *. (t +. 0.24) in
               let fx = (hash01 p.seed index (10 + k) -. 0.5) *. frizz in
               let fy = (hash01 p.seed index (40 + k) -. 0.5) *. frizz in
               let (cx, cy, cz) = centre.(k) in
               (cx +. (ox *. lock.width_mm /. 2.0 +. fx) *. spread,
                cy +. (oy *. lock.depth_mm /. 2.0 +. fy) *. spread,
                cz))
         in
         let thickness = 0.7 +. 0.6 *. hash01 p.seed index 4 in
         strands := (points, thickness) :: !strands
       done)
    locks;
  List.rev !strands

(* Scalp cap (strand_mesh.rt build_cap): closed thin shell over
   the scalp ellipsoid, hairline polar extent 68deg front sweeping
   to 102deg sides/back. Each strand root ring is one cap outer triangle
   outer vertex, so cap + tubes verify as ONE watertight
   component (project form rejects multi-component parts).
   Returns the outer triangles for root assignment. *)
let cap_azimuth = 96
let cap_rings = 18
let build_cap m origin =
  let (rx, ry, rz) = scalp_radii in
  let smoothstep a b x =
    let t = max 0.0 (min 1.0 ((x -. a) /. (b -. a))) in
    t *. t *. (3.0 -. 2.0 *. t)
  in
  let phi_max theta =
    (102.0 -. 34.0 *. smoothstep 0.25 0.95 (cos theta)) *. pi /. 180.0
  in
  let to_scene (x, y, z) =
    vadd origin (x /. 1000.0, -.z /. 1000.0, y /. 1000.0)
  in
  let grid scale =
    let point theta phi =
      (rx *. scale *. sin phi *. sin theta,
       ry *. scale *. cos phi,
       rz *. scale *. sin phi *. cos theta)
    in
    let pole = add_vert m (to_scene (point 0.0 0.0))
        (if scale > 1.0 then (0., 0., 1.) else (0., 0., -1.)) in
    let rings =
      Array.init cap_rings (fun ri ->
          Array.init cap_azimuth (fun step ->
              let theta =
                2.0 *. pi *. float step /. float cap_azimuth
              in
              let phi =
                phi_max theta *. float (ri + 1) /. float cap_rings
              in
              let (x, y, z) = point theta phi in
              let grad =
                vnorm (x /. (rx *. rx), -.z /. (rz *. rz),
                       y /. (ry *. ry))
              in
              let normal =
                if scale > 1.0 then grad else vmul grad (-1.0)
              in
              add_vert m (to_scene (x, y, z)) normal))
    in
    (pole, rings)
  in
  let (o_pole, o_rings) = grid 1.02 in
  let (i_pole, i_rings) = grid 0.98 in
  let at rings ring step =
    rings.(ring - 1).(step mod cap_azimuth)
  in
  (* Outer triangles are returned, not pushed: strand roots
     consume one each (face glue), caller pushes the remainder. *)
  let outer_tris = ref [] in
  for step = 0 to cap_azimuth - 1 do
    outer_tris :=
      (o_pole, at o_rings 1 step, at o_rings 1 (step + 1)) :: !outer_tris;
    add_tri m i_pole (at i_rings 1 (step + 1)) (at i_rings 1 step)
  done;
  for ring = 1 to cap_rings - 1 do
    for step = 0 to cap_azimuth - 1 do
      let a = at o_rings ring step and b = at o_rings ring (step + 1) in
      let c = at o_rings (ring + 1) (step + 1)
      and d = at o_rings (ring + 1) step in
      outer_tris := (a, d, c) :: (a, c, b) :: !outer_tris;
      let a = at i_rings ring step and b = at i_rings ring (step + 1) in
      let c = at i_rings (ring + 1) (step + 1)
      and d = at i_rings (ring + 1) step in
      add_tri m a b c;
      add_tri m a c d
    done
  done;
  for step = 0 to cap_azimuth - 1 do
    let o = at o_rings cap_rings step
    and o1 = at o_rings cap_rings (step + 1) in
    let i = at i_rings cap_rings step
    and i1 = at i_rings cap_rings (step + 1) in
    add_tri m o i1 o1;
    add_tri m o i i1
  done;
  Array.of_list (List.rev !outer_tris)

(* Tube bake (strand_mesh.rt bake_strand_mesh): length-% root
   scaling, groom mm -> scene m, 3-sided tapered closed tubes
   face-glued to the scalp cap. *)
let bake_hair locks p origin_x radius_mm =
  check_params "hair" p;
  if radius_mm < 0.05 || radius_mm > 3.0 then
    fail "strand radius %.3fmm outside 0.05..3 (strand_mesh.rt)" radius_mm;
  let per_lock = p.density / 200 in
  if per_lock < 1 then
    fail "density %d too low for render subset divisor 200" p.density;
  let strands = generate_strands locks p per_lock in
  let length_factor = p.length_pct /. 100.0 in
  let origin = (origin_x, 0.0, head_z) in
  let to_scene (x, y, z) =
    vadd origin (x /. 1000.0, -.z /. 1000.0, y /. 1000.0)
  in
  let ring_idx =
    let rec go i acc =
      if i >= guide_samples then List.rev acc else go (i + 3) (i :: acc)
    in
    let idx = go 0 [] in
    if (guide_samples - 1) mod 3 <> 0 then idx @ [ guide_samples - 1 ]
    else idx
  in
  let rings = List.length ring_idx in
  let m = new_mesh () in
  let cap_outer = build_cap m origin in
  if List.length strands > Array.length cap_outer - cap_azimuth then
    fail "%d strands exceed %d assignable cap outer triangles \
          (strand_mesh.rt CapExhausted)" (List.length strands)
      (Array.length cap_outer - cap_azimuth);
  let cap_verts = Array.of_list (List.rev m.verts) in
  let centroids =
    Array.map
      (fun (a, b, c) ->
         vmul
           (vadd (fst cap_verts.(a))
              (vadd (fst cap_verts.(b)) (fst cap_verts.(c))))
           (1.0 /. 3.0))
      cap_outer
  in
  let cap_used = Array.make (Array.length cap_outer) false in
  List.iter
    (fun (points, thickness) ->
       let root = points.(0) in
       let centres =
         Array.of_list
           (List.map
              (fun si ->
                 to_scene (vadd root
                             (vmul (vsub points.(si) root) length_factor)))
              ring_idx)
       in
       (* Root ring: nearest unused cap outer triangle (face glue). *)
       let root_tri = ref (-1) and root_dist = ref infinity in
       (* First cap_azimuth entries are the pole fan: slivers,
          never assigned as roots. *)
       for ti = cap_azimuth to Array.length cap_outer - 1 do
         if not cap_used.(ti) then begin
           let d =
             vdot (vsub centroids.(ti) centres.(0))
               (vsub centroids.(ti) centres.(0))
           in
           if d < !root_dist then begin
             root_dist := d;
             root_tri := ti
           end
         end
       done;
       if !root_tri < 0 then fail "cap outer triangles exhausted";
       cap_used.(!root_tri) <- true;
       let (ra, rb, rc) = cap_outer.(!root_tri) in
       let root_ring = [| ra; rb; rc |] in
       (* Side directions 120deg apart in the initial tangent
          frame, side 0 toward the first root ring vertex.
          Projecting each root vertex separately can collapse
          two sides onto one direction (degenerate strip faces). *)
       let tangent0 = vnorm (vsub centres.(1) centres.(0)) in
       let (tx, ty, tz) = tangent0 in
       let reference =
         if abs_float tx <= abs_float ty && abs_float tx <= abs_float tz
         then (1., 0., 0.)
         else if abs_float ty <= abs_float tz then (0., 1., 0.)
         else (0., 0., 1.)
       in
       let u = vnorm (vcross tangent0 reference) in
       let v = vcross tangent0 u in
       let to_first = vsub (fst cap_verts.(root_ring.(0))) centres.(0) in
       let theta0 = atan2 (vdot to_first v) (vdot to_first u) in
       let dirs =
         Array.init 3 (fun side ->
             let angle =
               theta0 +. 2.0 *. pi *. float side /. 3.0
             in
             vadd (vmul u (cos angle)) (vmul v (sin angle)))
       in
       let base = m.nv in
       for ri = 1 to rings - 1 do
         let centre = centres.(ri) in
         let s = float ri /. float (rings - 1) in
         let radius_m =
           radius_mm *. thickness *. (1.0 -. 0.65 *. s) /. 1000.0
         in
         for side = 0 to 2 do
           ignore
             (add_vert m (vadd centre (vmul dirs.(side) radius_m))
                dirs.(side))
         done
       done;
       let last_tangent =
         vnorm (vsub centres.(rings - 1) centres.(rings - 2))
       in
       let tip_radius_m = radius_mm *. thickness *. 0.35 /. 1000.0 in
       let tip_point =
         add_vert m
           (vadd centres.(rings - 1) (vmul last_tangent (tip_radius_m *. 2.0)))
           last_tangent
       in
       for strip = 0 to rings - 2 do
         for side = 0 to 2 do
           let ns = (side + 1) mod 3 in
           let (a, b) =
             if strip = 0 then (root_ring.(side), root_ring.(ns))
             else
               (base + (strip - 1) * 3 + side,
                base + (strip - 1) * 3 + ns)
           in
           let c = base + strip * 3 + ns and d = base + strip * 3 + side in
           add_tri m a b c;
           add_tri m a c d
         done
       done;
       for side = 0 to 2 do
         let ns = (side + 1) mod 3 in
         let last = base + (rings - 2) * 3 in
         add_tri m (last + side) (last + ns) tip_point
       done)
    strands;
  Array.iteri
    (fun ti (a, b, c) -> if not cap_used.(ti) then add_tri m a b c)
    cap_outer;
  Printf.printf
    "hair bake: %d locks x %d strands/lock = %d strands, length %.0f%%\n%!"
    (List.length locks) per_lock (List.length strands) p.length_pct;
  m

(* ---------- bust parts ---------- *)
(* One component per part: project verify rejects
   multi-component parts, so head/neck/shoulders/eyes are
   separate GLB parts, not one merged bust mesh. *)
let write_bust suffix x =
  let head = new_mesh () in
  (* Head ellipsoid: groom radii (85,115,95)mm -> scene (x, depth, up). *)
  add_ellipsoid head (x, 0.0, head_z) (0.085, 0.095, 0.115) 36 24;
  write_mesh ("head_" ^ suffix ^ ".glb") head;
  let neck = new_mesh () in
  add_cylinder neck (x, 0.0) 0.042 1.22 1.40 20;
  write_mesh ("neck_" ^ suffix ^ ".glb") neck;
  let shoulders = new_mesh () in
  add_ellipsoid shoulders (x, 0.0, 1.16) (0.21, 0.10, 0.09) 36 18;
  write_mesh ("shoulders_" ^ suffix ^ ".glb") shoulders;
  List.iter
    (fun (side, dx) ->
       let eye = new_mesh () in
       add_ellipsoid eye (x +. dx, -0.088, 1.47) (0.011, 0.011, 0.011) 16 10;
       write_mesh ("eye_" ^ side ^ suffix ^ ".glb") eye)
    [ ("l", -0.032); ("r", 0.032) ];
  Glb.write_box ("stand_" ^ suffix ^ ".glb") (x, 0.0, 0.55)
    (0.16, 0.16, 1.10) 0.

let () =
  let locks = author_locks () in
  Glb.write_box "ground.glb" (0., 0., -0.01) (2.4, 1.6, 0.02) 0.;
  write_bust "a" (-0.30);
  write_bust "b" 0.30;
  let a = { length_pct = 55.0; density = 3800; frizz = 14.0; seed = 42 } in
  let b = { length_pct = 150.0; density = 8800; frizz = 14.0; seed = 42 } in
  write_mesh "hair_a.glb" (bake_hair locks a (-0.30) 0.8);
  write_mesh "hair_b.glb" (bake_hair locks b 0.30 0.8)
