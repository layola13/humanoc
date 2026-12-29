(* Bevy examples/3d/clustered_decal_maps.rs -> GLB parts
   (MIT/Apache upstream). Semantics copied (Bevy coords,
   y-up; mapped to bob z-up (x,y,z)->(x,-z,y) at emission):
   - crimson (css CRIMSON) Plane3d half_size 2, normal
     NEG_Z, at origin, ScratchedGold normal map;
   - clustered decals spawn every 1 s at a random position
     in [-2,2]x[-2,2] on the plane, size 0.5..1.5, roll
     theta 0..PI, animate in 300 ms, idle 10 s, out 300 ms;
     each carries base-colour (bevy_bird_dark), normal,
     metallic-roughness (metallic B / roughness G, glTF
     packing) and optionally emissive maps (toggle default
     off); GOLD gizmo cuboid outline, half extents =
     scale/2 with scale (size,size,1);
   - Camera3d (2,0,-7)->origin + Hdr, PointLight (8,16,-8)
     intensity 10_000_000 range 100 (both live in
     clustered_decal_maps.humanoc, written below).
   Snapshot: t=5 s, so 5 decals have spawned (1..5 s) and
   all are idling at full size (idle is 10 s).
   BLOCKED / approximation (registered, not faked): bob and
   the .humanoc project form have no clustered-decal
   surface and no texture maps at all: base-colour, normal,
   metallic-roughness and emissive decal maps, the plane's
   ScratchedGold normal map and Hdr are all blocked; the
   web-asset maps are not fetched. Each decal is baked as
   a raised patch slab on the plane (subtle dark-crimson
   tint, brushed_steel preset hinting the metallic map)
   with a darker raised diamond for the bird artwork
   (glyph/alpha silhouette not reproduced, emboss is real
   geometry instead of a normal map, no emissive glow --
   upstream default is emissive off). Patch and diamond
   are clipped to the 4x4 plane rect, as upstream clips
   projection to the plane. Spawn randomness: upstream
   ChaCha8Rng seed 19878367467712; splitmix64 with the
   same ranges stands in, exact positions/sizes/rolls
   differ. Spawn/animate/despawn cycle and the feathers
   emissive radio UI: static snapshot, UI excluded per
   AGENTS.md.
   Default part format is GLB, not OBJ (AGENTS.md), via
   tools/glb.ml; run with cwd = this directory
   (tools/humanoc.ml does that on every build/render);
   generated .glb parts are gitignored, regenerated each run. *)
#use "../../tools/glb.ml";;

type vec3 = float * float * float

let add (a, b, c) (d, e, f) : vec3 = (a +. d, b +. e, c +. f)
let sub (a, b, c) (d, e, f) : vec3 = (a -. d, b -. e, c -. f)
let scale s (a, b, c) : vec3 = (s *. a, s *. b, s *. c)
let cross (a, b, c) (d, e, f) : vec3 =
  (b *. f -. c *. e, c *. d -. a *. f, a *. e -. b *. d)
let dot (a, b, c) (d, e, f) = a *. d +. b *. e +. c *. f

let normalize v =
  let l = sqrt (dot v v) in
  if l < 1e-12 then failwith "clustered_decal_maps gen: zero vector"
  else scale (1. /. l) v

(* Bevy y-up -> scene z-up *)
let map (x, y, z) : vec3 = (x, -.z, y)

(* Oriented box in Bevy coords (plane slab). *)
let write_obox path centre (u, v, w) (ha, hb, hc) =
  let corner (x, y, z) =
    add centre (add (scale (x *. ha) u)
                  (add (scale (y *. hb) v) (scale (z *. hc) w))) in
  let faces =
    [ (scale (-1.) w,
       [ (-.1., -.1., -.1.); (-.1., 1., -.1.); (1., 1., -.1.);
         (1., -.1., -.1.) ]);
      (w,
       [ (-.1., -.1., 1.); (1., -.1., 1.); (1., 1., 1.);
         (-.1., 1., 1.) ]);
      (scale (-1.) v,
       [ (-.1., -.1., -.1.); (1., -.1., -.1.); (1., -.1., 1.);
         (-.1., -.1., 1.) ]);
      (v,
       [ (-.1., 1., -.1.); (-.1., 1., 1.); (1., 1., 1.);
         (1., 1., -.1.) ]);
      (scale (-1.) u,
       [ (-.1., -.1., -.1.); (-.1., -.1., 1.); (-.1., 1., 1.);
         (-.1., 1., -.1.) ]);
      (u,
       [ (1., -.1., -.1.); (1., 1., -.1.); (1., 1., 1.);
         (1., -.1., 1.) ]) ] in
  let vertices =
    List.concat_map
      (fun (n, quad) ->
         List.map (fun p -> (map (corner p), map n)) quad)
      faces in
  let triangles =
    List.concat_map
      (fun f -> let b = 4 * f in
                [ (b, b + 1, b + 2); (b, b + 2, b + 3) ])
      [ 0; 1; 2; 3; 4; 5 ] in
  Glb.write path vertices triangles

(* Square-section bar (gizmo line stand-in). *)
let write_bar path a b h =
  let u = normalize (sub b a) in
  let seed = if abs_float (dot u (0., 1., 0.)) < 0.9
             then (0., 1., 0.) else (1., 0., 0.) in
  let v = normalize (cross u seed) in
  let w = cross u v in
  let corner p sv sw =
    add p (add (scale (sv *. h) v) (scale (sw *. h) w)) in
  let faces =
    [ (scale (-1.) u,
       [ corner a (-1.) (-1.); corner a 1. (-1.);
         corner a 1. 1.; corner a (-1.) 1. ]);
      (u,
       [ corner b (-1.) (-1.); corner b (-1.) 1.;
         corner b 1. 1.; corner b 1. (-1.) ]);
      (scale (-1.) v,
       [ corner a (-1.) (-1.); corner a (-1.) 1.;
         corner b (-1.) 1.; corner b (-1.) (-1.) ]);
      (v,
       [ corner a 1. (-1.); corner b 1. (-1.);
         corner b 1. 1.; corner a 1. 1. ]);
      (scale (-1.) w,
       [ corner a (-1.) (-1.); corner b (-1.) (-1.);
         corner b 1. (-1.); corner a 1. (-1.) ]);
      (w,
       [ corner a (-1.) 1.; corner a 1. 1.;
         corner b 1. 1.; corner b (-1.) 1. ]) ] in
  let vertices =
    List.concat_map
      (fun (n, quad) -> List.map (fun p -> (map p, map n)) quad)
      faces in
  let triangles =
    List.concat_map
      (fun f -> let b0 = 4 * f in
                [ (b0, b0 + 2, b0 + 1); (b0, b0 + 3, b0 + 2) ])
      [ 0; 1; 2; 3; 4; 5 ] in
  Glb.write path vertices triangles

(* Sutherland-Hodgman clip of a convex 2D polygon to the
   plane rect [-2,2]^2 (upstream projection clipping). *)
let clip_rect poly =
  let clip_edge inside intersect poly =
    match poly with
    | [] -> []
    | first :: _ ->
        let rec go acc prev = function
          | [] -> List.rev acc
          | cur :: rest ->
              let acc =
                match inside prev, inside cur with
                | true, true -> cur :: acc
                | true, false -> intersect prev cur :: acc
                | false, true -> cur :: intersect prev cur :: acc
                | false, false -> acc in
              go acc cur rest in
        go [] first (List.tl poly @ [ first ]) in
  let lerp (x1, y1) (x2, y2) t =
    (x1 +. t *. (x2 -. x1), y1 +. t *. (y2 -. y1)) in
  let clip_x bound keep_le poly =
    clip_edge
      (fun (x, _) -> if keep_le then x <= bound else x >= bound)
      (fun ((x1, _) as p1) ((x2, _) as p2) ->
         lerp p1 p2 ((bound -. x1) /. (x2 -. x1)))
      poly in
  let clip_y bound keep_le poly =
    clip_edge
      (fun (_, y) -> if keep_le then y <= bound else y >= bound)
      (fun ((_, y1) as p1) ((_, y2) as p2) ->
         lerp p1 p2 ((bound -. y1) /. (y2 -. y1)))
      poly in
  poly |> clip_x 2. true |> clip_x (-2.) false
       |> clip_y 2. true |> clip_y (-2.) false

(* Extruded convex polygon prism in the plane z=0, front
   face at z_front (< 0, toward camera), back at z_back.
   Polygon must be CCW seen from -Z (camera side), i.e.
   clockwise in xy; callers build it that way. *)
let write_prism path poly z_front z_back =
  let n = List.length poly in
  if n < 3 then failwith ("clustered_decal_maps gen: clipped away " ^ path);
  let pts = Array.of_list poly in
  let front i = let (x, y) = pts.(i) in (x, y, z_front) in
  let back i = let (x, y) = pts.(i) in (x, y, z_back) in
  (* front fan, normal -Z; back fan reversed, normal +Z.
     Vertices are consed with sequential ids; reversing the
     list restores insertion order, so ids index it directly. *)
  let verts = ref [] in
  let add_v p normal =
    verts := (map p, map normal) :: !verts;
    List.length !verts - 1 in
  let tris = ref [] in
  for i = 1 to n - 2 do
    let a = add_v (front 0) (0., 0., -1.) in
    let b = add_v (front i) (0., 0., -1.) in
    let c = add_v (front (i + 1)) (0., 0., -1.) in
    tris := (a, b, c) :: !tris;
    let a = add_v (back 0) (0., 0., 1.) in
    let b = add_v (back (i + 1)) (0., 0., 1.) in
    let c = add_v (back i) (0., 0., 1.) in
    tris := (a, b, c) :: !tris
  done;
  for i = 0 to n - 1 do
    let j = (i + 1) mod n in
    let (x1, y1) = pts.(i) and (x2, y2) = pts.(j) in
    (* outward side normal for clockwise-in-xy polygon *)
    let normal = normalize (y1 -. y2, x2 -. x1, 0.) in
    let a = add_v (front i) normal in
    let b = add_v (front j) normal in
    let c = add_v (back j) normal in
    let d = add_v (back i) normal in
    tris := (a, c, b) :: (a, d, c) :: !tris
  done;
  Glb.write path (List.rev !verts) !tris

(* splitmix64 stream, floats in [0,1) -- ChaCha stand-in. *)
let rng_state = ref 19878367467712L
let rand01 () =
  let open Int64 in
  rng_state := add !rng_state 0x9E3779B97F4A7C15L;
  let h = ref !rng_state in
  h := mul (logxor !h (shift_right_logical !h 30)) 0xBF58476D1CE4E5B9L;
  h := mul (logxor !h (shift_right_logical !h 27)) 0x94D049BB133111EBL;
  h := logxor !h (shift_right_logical !h 31);
  float_of_int (to_int (logand !h 0xffffffL)) /. 16777216.

let header = {|
# Bevy examples/3d/clustered_decal_maps.rs semantic copy
# (MIT/Apache-2.0 bevy): crimson 4x4 plane (normal -Z,
# ScratchedGold normal map), clustered decals spawning
# 1/s at random plane positions, size 0.5..1.5, roll
# 0..PI, 300ms in / 10s idle / 300ms out, carrying
# base-colour (bevy_bird_dark) + normal +
# metallic-roughness maps, emissive map toggle default
# off, GOLD gizmo cuboid outlines; Camera3d (2,0,-7)->
# origin + Hdr, PointLight (8,16,-8) intensity 1e7.
# Snapshot t=5s: 5 decals idling at full size. Bevy Y-up
# -> bob Z-up: (x,y,z)->(x,-z,y); geometry baked into GLB
# parts by gen.ml (which also writes this file).
# BLOCKED / approximation (registered, not faked): no
# clustered-decal or texture-map surface in bob/project
# form -- base/normal/metallic-roughness/emissive decal
# maps, plane normal map and Hdr all blocked, web assets
# not fetched. Decals are raised patch slabs (dark
# crimson, brushed_steel hinting metallic) with a darker
# raised diamond for the bird artwork; emboss is geometry
# not a normal map, glyph/alpha not reproduced, no
# emissive glow (upstream default off). Patches clipped
# to the plane rect like upstream projection. Randomness
# splitmix64 in upstream ranges (ChaCha8 seed
# 19878367467712 not in OCaml stdlib), exact spawns
# differ. Spawn/animate cycle + feathers UI: static
# snapshot, UI excluded. Gizmo lines are 0.015 neon bars.
# Regenerate: (cd examples/clustered_decal_maps && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/clustered_decal_maps/clustered_decal_maps.humanoc \
#     --out build/examples/clustered_decal_maps --fast --size 854x480 \
#     --frames 150 --fps 30 --render clustered_decal_maps.gif
schema=humanoc-project/1
character_id=18
topology=bevy-clustered-decal-maps/1
params_hash=clustered_decal_maps
rig=none
ground=false
camera=2,7,0:0,0,0:45
light=point:8,8,16:1,1,1:12000:0
part=plane:plane.glb:matte:0.863,0.078,0.239
|}

let () =
  let oc = open_out "clustered_decal_maps.humanoc" in
  output_string oc (String.sub header 1 (String.length header - 1));
  write_obox "plane.glb" (0., 0., 0.01)
    ((1., 0., 0.), (0., 1., 0.), (0., 0., 1.)) (2., 2., 0.01);
  for k = 0 to 4 do
    let x = -2. +. 4. *. rand01 () in
    let y = -2. +. 4. *. rand01 () in
    let size = 0.5 +. 1.0 *. rand01 () in
    let theta = Float.pi *. rand01 () in
    let (c, s) = (cos theta, sin theta) in
    let rot (px, py) = (x +. px *. c -. py *. s, y +. px *. s +. py *. c) in
    let h = size /. 2. in
    (* clockwise in xy = CCW from camera (-Z) *)
    let square = List.map rot
      [ (-.h, -.h); (-.h, h); (h, h); (h, -.h) ] in
    let patch = Printf.sprintf "decal_%d_patch" k in
    write_prism (patch ^ ".glb") (clip_rect square) (-0.02) 0.;
    Printf.fprintf oc "part=%s:%s.glb:brushed_steel:0.45,0.1,0.16\n"
      patch patch;
    let dh = h *. 0.62 in
    let diamond = List.map rot
      [ (0., -.dh); (-.dh, 0.); (0., dh); (dh, 0.) ] in
    let emblem = Printf.sprintf "decal_%d_emblem" k in
    write_prism (emblem ^ ".glb") (clip_rect diamond) (-0.045) (-0.02);
    Printf.fprintf oc "part=%s:%s.glb:matte:0.13,0.16,0.22\n"
      emblem emblem;
    Printf.printf "decal %d: pos (%.2f,%.2f) size %.2f theta %.2f\n"
      k x y size theta;
    (* GOLD gizmo cuboid: half (size/2, size/2, 0.5) *)
    let corner sx sy sz =
      let (px, py) = rot (sx *. h, sy *. h) in
      (px, py, sz *. 0.5) in
    let corners =
      Array.init 8 (fun i ->
        corner (if i land 1 = 0 then -1. else 1.)
          (if i land 2 = 0 then -1. else 1.)
          (if i land 4 = 0 then -1. else 1.)) in
    let edges =
      [ (0, 1); (2, 3); (4, 5); (6, 7); (0, 2); (1, 3);
        (4, 6); (5, 7); (0, 4); (1, 5); (2, 6); (3, 7) ] in
    List.iteri
      (fun i (a, b) ->
         let name = Printf.sprintf "decal_%d_gizmo_%d" k i in
         write_bar (name ^ ".glb") corners.(a) corners.(b) 0.0075;
         Printf.fprintf oc "part=%s:%s.glb:neon:1,0.843,0\n" name name)
      edges
  done;
  close_out oc;
  print_endline "clustered_decal_maps: plane + 5 decals + 60 gizmo bars"
