(* Smoke project GLB parts (examples/smoke.humanoc, the only
   .humanoc at the examples/ root, so this gen.ml sits beside it).
   Default part format is GLB, not OBJ (AGENTS.md). Run with cwd =
   this directory (tools/humanoc.ml does that on every build/render
   of smoke.humanoc); generated .glb parts are gitignored
   (examples/*.glb) and regenerated each run.

   Geometry is parametrically identical to the former hand-written
   OBJ parts: body is the watertight 0.4 x 0.25 x 1.7 m box
   (x in [-0.2, 0.2], y in [-0.125, 0.125], z in [0, 1.7], Z up),
   each eye is a subdivided octahedron (18 verts, 32 faces) of
   radius 0.014 m centred at (+/-0.040, -0.12, 1.62). Faces wind
   outward (CCW from outside) so bob volume > 0; eye normals are
   radial. tools/glb.ml converts scene Z-up to glTF Y-up. *)
#use "../tools/glb.ml";;

(* Eye sphere: octahedron axis points plus edge midpoints projected
   back onto the sphere, each of the 8 faces split into 4. *)
let write_eye path (cx, cy, cz) radius =
  let add (a, b, c) (d, e, f) = (a +. d, b +. e, c +. f) in
  let scale s (a, b, c) = (s *. a, s *. b, s *. c) in
  let norm (a, b, c) = sqrt (a *. a +. b *. b +. c *. c) in
  (* Unit-sphere offsets, deduplicated; returns 0-based index. *)
  let offsets = ref [] in
  let vertex offset =
    let rec find i = function
      | [] ->
          offsets := !offsets @ [ offset ];
          i
      | o :: _ when norm (add offset (scale (-1.) o)) < 1e-12 -> i
      | _ :: rest -> find (i + 1) rest
    in
    find 0 !offsets
  in
  let midpoint a b =
    let m = scale 0.5 (add a b) in
    scale (1. /. norm m) m
  in
  let triangles = ref [] in
  List.iter
    (fun sx ->
      List.iter
        (fun sy ->
          List.iter
            (fun sz ->
              (* (x, y, z) axis order winds outward iff sx*sy*sz > 0;
                 swap y/z otherwise (see header derivation in git
                 history of the OBJ parts: CCW from outside). *)
              let x = (sx, 0., 0.) and y = (0., sy, 0.) and z = (0., 0., sz) in
              let (a, b, c) =
                if sx *. sy *. sz > 0. then (x, y, z) else (x, z, y)
              in
              let ab = midpoint a b and bc = midpoint b c
              and ca = midpoint c a in
              let ia = vertex a and ib = vertex b and ic = vertex c
              and iab = vertex ab and ibc = vertex bc and ica = vertex ca in
              triangles :=
                (ia, iab, ica) :: (iab, ib, ibc) :: (ica, ibc, ic)
                :: (iab, ibc, ica) :: !triangles)
            [ 1.; -1. ])
        [ 1.; -1. ])
    [ 1.; -1. ];
  let vertices =
    List.map
      (fun offset ->
        (add (cx, cy, cz) (scale radius offset), offset))
      !offsets
  in
  if List.length vertices <> 18 || List.length !triangles <> 32 then
    failwith
      (Printf.sprintf "%s: eye must be 18 verts / 32 faces, got %d / %d"
         path (List.length vertices) (List.length !triangles));
  Glb.write path vertices (List.rev !triangles)

let () =
  Glb.write_box "body.glb" (0., 0., 0.85) (0.4, 0.25, 1.7) 0.;
  write_eye "eye_l.glb" (0.040, -0.12, 1.62) 0.014;
  write_eye "eye_r.glb" (-0.040, -0.12, 1.62) 0.014
