(* Bevy examples/3d/anti_aliasing.rs -> GLB parts (MIT/Apache
   upstream). Semantics copied: Plane3d 20x20 srgb(0.1,0.2,0.1),
   five Cuboid(0.25^3) at (i*0.25-1, 0.125, -i*0.5) i=0..4 with
   the 8-colour uv_debug_texture palette, FlightHelmet glTF at
   origin, DirectionalLight FULL_DAYLIGHT + pisa environment
   map, Camera3d (0.7,0.7,1.0) looking at (0,0.3,0).
   Approximations (see anti_aliasing.humanoc): uv_debug texture true (batch A)
   on hb_geometry cuboid UVs;
   FlightHelmet: real asset (redo line2, pinned fetch
   size+md5 via tools/bevy_asset.ml, never committed),
   6 glTF nodes spawned in main.rt.
   Bevy y-up -> bob z-up: (x,y,z) -> (x,-z,y). The flat plane
   gets 0.02 thickness so bob sees a closed solid.
   Parts are GLB (AGENTS.md default, not OBJ) via tools/glb.ml;
   run with cwd = this directory:
   (cd examples/anti_aliasing && ocaml gen.ml)
   Generated .glb parts are gitignored, regenerated every render. *)
#use "../../tools/glb.ml";;
#use "../../tools/bevy_asset.ml";;
#use "../../tools/hb_geometry.ml";;
#use "../../tools/texture_png.ml";;

let pi = 4.0 *. atan 1.0
let dir = Filename.dirname Sys.argv.(0)

type mesh = { mutable verts : (float * float * float) list;
              mutable faces : int list list;
              mutable nverts : int }

let new_mesh () = { verts = []; faces = []; nverts = 0 }

let v m (x, y, z) =
  m.verts <- (x, -.z, y) :: m.verts;
  m.nverts <- m.nverts + 1;
  m.nverts

let face m idxs = m.faces <- idxs :: m.faces
let quad m a b c d = face m [ a; b; c ]; face m [ a; c; d ]

let orient m =
  let vs = Array.of_list (List.rev m.verts) in
  let vol = List.fold_left (fun acc f ->
    match f with
    | [ a; b; c ] ->
        let (ax, ay, az) = vs.(a - 1) and (bx, by, bz) = vs.(b - 1)
        and (cx, cy, cz) = vs.(c - 1) in
        acc +. (ax *. (by *. cz -. bz *. cy)
                -. ay *. (bx *. cz -. bz *. cx)
                +. az *. (bx *. cy -. by *. cx)) /. 6.
    | _ -> acc) 0. m.faces in
  if vol < 0. then m.faces <- List.map List.rev m.faces

(* GLB part via tools/glb.ml: same verts/faces the OBJ writer
   emitted, with normals averaged across faces meeting at <60
   degrees (smooth curved surfaces) and split at sharper creases
   (flat box/prism faces); degenerate faces (sphere poles, cone
   tip) fall back to the centroid direction for their normal. *)
let write_glb name m =
  orient m;
  let vs = Array.of_list (List.rev m.verts) in
  let nv = Array.length vs in
  let (cx, cy, cz) =
    let (sx, sy, sz) =
      Array.fold_left
        (fun (ax, ay, az) (x, y, z) -> (ax +. x, ay +. y, az +. z))
        (0., 0., 0.) vs in
    (sx /. float nv, sy /. float nv, sz /. float nv) in
  let sub (a, b, c) (d, e, f) = (a -. d, b -. e, c -. f) in
  let add (a, b, c) (d, e, f) = (a +. d, b +. e, c +. f) in
  let cross (a, b, c) (d, e, f) =
    (b *. f -. c *. e, c *. d -. a *. f, a *. e -. b *. d) in
  let dot (a, b, c) (d, e, f) = a *. d +. b *. e +. c *. f in
  let norm_or fallback v =
    let l = sqrt (dot v v) in
    if l < 1e-12 then fallback
    else let (x, y, z) = v in (x /. l, y /. l, z /. l) in
  let emitted = ref [] in (* (id, src idx, pos, normal sum), reversed *)
  let next_id = ref 0 in
  let corner idx fn =
    let rec find = function
      | [] ->
          let e = (!next_id, idx, vs.(idx - 1), ref fn) in
          incr next_id; emitted := e :: !emitted; e
      | ((_, i, _, sum) as e) :: _ when i = idx
          && dot (norm_or fn !sum) fn > 0.5 ->
          sum := add !sum fn; e
      | _ :: rest -> find rest in
    let (id, _, _, _) = find !emitted in id in
  let triangles =
    List.map
      (fun f -> match f with
         | [ a; b; c ] ->
             let fn =
               norm_or
                 (norm_or (0., 0., 1.) (sub vs.(a - 1) (cx, cy, cz)))
                 (cross (sub vs.(b - 1) vs.(a - 1))
                    (sub vs.(c - 1) vs.(a - 1))) in
             (corner a fn, corner b fn, corner c fn)
         | _ -> failwith ("write_glb " ^ name ^ ": non-triangle face"))
      (List.rev m.faces) in
  let vertices =
    List.map
      (fun (_, _, pos, sum) ->
         (pos, norm_or (norm_or (0., 0., 1.) (sub pos (cx, cy, cz))) !sum))
      (List.rev !emitted) in
  Glb.write (Filename.concat dir name) vertices triangles;
  Printf.printf "%s: %d verts %d faces\n" name nv (List.length m.faces)

(* axis-aligned box, centre + full size, Bevy coords *)
let box cx cy cz sx sy sz =
  let m = new_mesh () in
  let x0 = cx -. sx /. 2. and x1 = cx +. sx /. 2. in
  let y0 = cy -. sy /. 2. and y1 = cy +. sy /. 2. in
  let z0 = cz -. sz /. 2. and z1 = cz +. sz /. 2. in
  let a = v m (x0, y0, z0) and b = v m (x1, y0, z0) in
  let c = v m (x1, y0, z1) and d = v m (x0, y0, z1) in
  let e = v m (x0, y1, z0) and f = v m (x1, y1, z0) in
  let g = v m (x1, y1, z1) and h = v m (x0, y1, z1) in
  quad m e f g h; quad m b a d c; quad m a b f e;
  quad m c d h g; quad m b c g f; quad m d a e h;
  m

(* ellipsoid (helmet dome proxy), centre + radii, Bevy coords *)
let ellipsoid cx cy cz rx ry rz =
  let m = new_mesh () in
  let lat = 24 and lon = 32 in
  let pt i j =
    let theta = pi *. float i /. float lat in
    let phi = 2. *. pi *. float j /. float lon in
    v m (cx +. rx *. sin theta *. cos phi,
         cy +. ry *. cos theta,
         cz +. rz *. sin theta *. sin phi) in
  let grid = Array.init (lat + 1) (fun i ->
    Array.init lon (fun j -> pt i j)) in
  for i = 0 to lat - 1 do
    for j = 0 to lon - 1 do
      let j1 = (j + 1) mod lon in
      quad m grid.(i).(j) grid.(i).(j1) grid.(i + 1).(j1) grid.(i + 1).(j)
    done
  done;
  m

(* torus ring (helmet rim proxy), in Bevy XZ plane at height cy *)
let ring cx cy cz big_r small_r =
  let m = new_mesh () in
  let seg = 40 and tube = 10 in
  let pt i j =
    let a = 2. *. pi *. float i /. float seg in
    let b = 2. *. pi *. float j /. float tube in
    let rr = big_r +. small_r *. cos b in
    v m (cx +. rr *. cos a, cy +. small_r *. sin b, cz +. rr *. sin a) in
  let grid = Array.init seg (fun i -> Array.init tube (fun j -> pt i j)) in
  for i = 0 to seg - 1 do
    for j = 0 to tube - 1 do
      let i1 = (i + 1) mod seg and j1 = (j + 1) mod tube in
      quad m grid.(i).(j) grid.(i1).(j) grid.(i1).(j1) grid.(i).(j1)
    done
  done;
  m

(* Upstream uv_debug_texture(): 8x8, palette rotated right by
   one colour per row (same writer as 3d_shapes). 64x64, 8px
   cells, generated each run, never committed. *)
let write_uv_debug () =
  let palette =
    [| (255,102,159); (255,159,102); (236,255,102); (121,255,102);
       (102,255,198); (102,198,255); (121,102,255); (236,102,255) |] in
  Texture_png.write_png "uv_debug.png" 64 64 (fun x y ->
      palette.((x / 8 + 8 - (y / 8)) mod 8))

let () =
  write_glb "plane.glb" (box 0. (-0.01) 0. 20. 0.02 20.);
  write_uv_debug ();
  (* Cubes via hb_geometry cuboid (has UVs for uv_debug);
     bevy (i*0.25-1, 0.125, -i*0.5) -> scene (x, i*0.5, 0.125). *)
  for i = 0 to 4 do
    Hb_geometry.box_scene (Printf.sprintf "cube%d.glb" i)
      (float i *. 0.25 -. 1., float i *. 0.5, 0.125)
      (0.25, 0.25, 0.25) 0.
  done;
  Bevy_asset.fetch "assets/models/FlightHelmet"
    [ ("FlightHelmet.gltf", 18511, "4c28b942352dcfcf6c73fdd3d7023f7e");
      ("FlightHelmet.bin", 3227148, "df18920bf2ceeb0ebe12418cee17f805");
      ("FlightHelmet_Materials_GlassPlasticMat_BaseColor.png", 217227,
       "151577847c706bdc6013e2e2ef57ae80");
      ("FlightHelmet_Materials_GlassPlasticMat_Normal.png", 248241,
       "11ab59d7e0498410a5c7f2ca4ffcae05");
      ("FlightHelmet_Materials_GlassPlasticMat_OcclusionRoughMetal.png",
       289819, "ba8e0e0bc13c68fc7ae046b609d31278");
      ("FlightHelmet_Materials_LeatherPartsMat_BaseColor.png", 313659,
       "57608f440f2348720a058d9b0bfbb994");
      ("FlightHelmet_Materials_LeatherPartsMat_Normal.png", 365647,
       "7c8d21a0e4f7fbdd8a60fd0d2564a53d");
      ("FlightHelmet_Materials_LeatherPartsMat_OcclusionRoughMetal.png",
       335246, "9aba89fa197fbc49d0dc4f8eef6dbdf8");
      ("FlightHelmet_Materials_LensesMat_BaseColor.png", 244032,
       "1ecb9b0f5ffd8f622d2232663f082228");
      ("FlightHelmet_Materials_LensesMat_Normal.png", 1322,
       "4a3df689dfbc3581bce07631ac441e67");
      ("FlightHelmet_Materials_LensesMat_OcclusionRoughMetal.png",
       183549, "93c3f9c72b405c7cec78644757d55450");
      ("FlightHelmet_Materials_MetalPartsMat_BaseColor.png", 294185,
       "3f64bc62c864924468853a9171c8a219");
      ("FlightHelmet_Materials_MetalPartsMat_Normal.png", 297070,
       "67cfe304a454c44fcbbbecb859c1241c");
      ("FlightHelmet_Materials_MetalPartsMat_OcclusionRoughMetal.png",
       317273, "81d356505ce1cfb21c842f19fbabf965");
      ("FlightHelmet_Materials_RubberWoodMat_BaseColor.png", 255194,
       "194943aa67d8ebd204fcd9da78fbffe9");
      ("FlightHelmet_Materials_RubberWoodMat_Normal.png", 259025,
       "b4d62794316e542fecad706dbafed690");
      ("FlightHelmet_Materials_RubberWoodMat_OcclusionRoughMetal.png",
       301613, "fede4016ca9a2693d2c9aa7e357070b5") ];
  print_endline "anti_aliasing: plane/cubes + FlightHelmet asset ready"
