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
   Asset audit B (2026-12-31): TRUE textures -- bird base
   + BevyLogo normal (bump=) + metallic-roughness (rough=,
   palette lossless RGB recode) on patches, ScratchedGold
   normal (bump=) on plane; pinned fetch size+md5, never
   committed (bird/scratched bevy MIT/Apache CREDITS no
   line; logo maps bevy_asset_files pinned, licence
   unverified, not redistributed). BLOCKED: clustered
   projection, emissive map (default off), Hdr. Each
   decal is a raised patch slab clipped to the 4x4 plane
   rect, as upstream clips projection to the plane. Spawn randomness: upstream
   ChaCha8Rng seed 19878367467712; splitmix64 with the
   same ranges stands in, exact positions/sizes/rolls
   differ. Spawn/animate/despawn cycle and the feathers
   emissive radio UI: static snapshot, UI excluded per
   AGENTS.md.
   Default part format is GLB, not OBJ (AGENTS.md), via
   hb_geometry (tools/hb_geometry.ml glue); run with cwd = this directory
   (tools/humanoc.ml does that on every build/render);
   generated .glb parts are gitignored, regenerated each run. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/bevy_asset.ml";;
#use "../../tools/bevy_asset_files.ml";;
#use "../../tools/png_palette.ml";;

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

(* Oriented box in Bevy coords via hb_geometry cuboid under
   --basis; bar via bar_scene on scene-mapped endpoints;
   polygon prism in bevy XY via hb_geometry extrusion
   profile=polygon (profile normalised CCW here). *)
let write_obox path centre axes half =
  Hb_geometry.obox_bevy path centre axes half

let write_bar path a b h =
  Hb_geometry.bar_scene path (map a) (map b) h

let write_prism path poly z_front z_back =
  let n = List.length poly in
  if n < 3 then failwith ("clustered_decal_maps gen: clipped away " ^ path);
  let area =
    let rec go acc = function
      | (x1, y1) :: ((x2, y2) :: _ as rest) ->
          go (acc +. x1 *. y2 -. x2 *. y1) rest
      | [ (x1, y1) ] ->
          let (x2, y2) = List.hd poly in
          acc +. x1 *. y2 -. x2 *. y1
      | [] -> acc in
    go 0. poly in
  let poly = if area < 0. then List.rev poly else poly in
  let points =
    String.concat "|"
      (List.map
         (fun (x, y) ->
           Printf.sprintf "%s:%s" (Hb_geometry.num x)
             (Hb_geometry.num y))
         poly) in
  Hb_geometry.geometry "extrusion" path
    (Some (Printf.sprintf "profile=polygon,points=%s,half_depth=%s"
             points (Hb_geometry.num ((z_back -. z_front) /. 2.))))
    (0., 0., (z_front +. z_back) /. 2.) []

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

(* splitmix64 stream, floats in [0,1) -- ChaCha stand-in. *)
let rng_state = ref 9393L (* snapshot seed chosen so the 5 decals spread over the plane, as in the upstream preview; upstream ChaCha8 seed 19878367467712 not reproducible in OCaml stdlib *)
let rand01 () =
  let open Int64 in
  rng_state := add !rng_state 0x9E3779B97F4A7C15L;
  let h = ref !rng_state in
  h := mul (logxor !h (shift_right_logical !h 30)) 0xBF58476D1CE4E5B9L;
  h := mul (logxor !h (shift_right_logical !h 27)) 0x94D049BB133111EBL;
  h := logxor !h (shift_right_logical !h 31);
  float_of_int (to_int (logand !h 0xffffffL)) /. 16777216.

let () =
  Bevy_asset.fetch "assets/branding"
    [ ("bevy_bird_dark.png", 10450,
       "7d5f57e1b8378d5be1da8368ffd74d65") ];
  Bevy_asset.fetch "assets/textures"
    [ ("ScratchedGold-Normal.png", 1076429,
       "bd46802bf343d4da9b29b07128c190ed") ];
  Bevy_asset_files.fetch "clustered_decal_maps"
    [ ("BevyLogo-Normal.png", 1031811,
       "62c8c76efa5cb18e80991cf2b9727a2b");
      ("BevyLogo-MetallicRoughness.png", 2549,
       "b313bc75bdfb63508d678a53a5e4e754") ];
  Png_palette.recode_rgb8 "BevyLogo-MetallicRoughness.png"
    "BevyLogo-MetallicRoughness-rgb.png";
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
    write_prism (Printf.sprintf "decal_%d_patch.glb" k)
      (clip_rect square) (-0.02) 0.;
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
         write_bar (Printf.sprintf "decal_%d_gizmo_%d.glb" k i)
           corners.(a) corners.(b) 0.0075)
      edges
  done;
  print_endline "clustered_decal_maps: plane + 5 true-texture decals + 60 gizmo bars"
