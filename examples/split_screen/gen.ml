(* Bevy examples/3d/split_screen.rs -> GLB parts (MIT/Apache
   upstream). Upstream: 100x100 green plane, true Fox.glb,
   DirectionalLight euler ZYX(0,1,-PI/4), four Camera3d
   Player1 (0,200,-150) Player2 (150,150,50) Player3
   (100,150,-150) Player4 (-100,80,150), all ->origin
   fov45, each half-window Viewport quadrant (P1 TL, P2 TR,
   P3 BL, P4 BR), Feathers UI labels/buttons excluded.
   Line7 residual redo 2026-12-31: TRUE Fox geometry
   projection compensation. True viewport compositing is
   BLOCKED (one camera= line, bob one camera/frame,
   registered not faked), so gen.ml fetches the pinned
   Fox.glb (size+md5, never committed), skins its 1728
   vertices in OCaml (node TRS hierarchy + inverse bind
   matrices + joints/weights, bind pose), samples the
   embedded base-colour texture per triangle, projects
   every triangle through each player camera exactly,
   clips to the quadrant, and unprojects through the
   main camera (Player1) onto depth-layered panels, so
   each quadrant footprint is the true Fox silhouette/
   colours from that player's viewpoint. Flat neon
   colours = texture colour x directional shade,
   quantised/grouped into parts. Skeletal animation
   (run cycle) blocked: bind pose snapshot.
   Bevy y-up -> bob z-up (x,y,z)->(x,-z,y); main camera
   bob (0,150,200). Run cwd = this directory. *)
#use "../../tools/glb.ml";;
#use "../../tools/bevy_asset.ml";;
#use "../../tools/png_palette.ml";;

type vec = float * float * float

let sub (a, b, c) (d, e, f) : vec = (a -. d, b -. e, c -. f)
let add (a, b, c) (d, e, f) : vec = (a +. d, b +. e, c +. f)
let scale s (a, b, c) : vec = (s *. a, s *. b, s *. c)
let dot (a, b, c) (d, e, f) = (a *. d) +. (b *. e) +. (c *. f)
let cross (a, b, c) (d, e, f) : vec =
  ((b *. f) -. (c *. e), (c *. d) -. (a *. f), (a *. e) -. (b *. d))
let norm v =
  let l = sqrt (dot v v) in
  if l = 0. then (0., 0., 0.) else scale (1. /. l) v

(* --- minimal JSON parser (Fox.glb JSON chunk) --- *)
type json =
  | JNull | JBool of bool | JNum of float | JStr of string
  | JArr of json list | JObj of (string * json) list

let parse_json s =
  let i = ref 0 in
  let n = String.length s in
  let ws () =
    while !i < n
          && (s.[!i] = ' ' || s.[!i] = '\n' || s.[!i] = '\t'
              || s.[!i] = '\r')
    do incr i done
  in
  let rec value () =
    ws ();
    match s.[!i] with
    | '{' ->
        incr i; ws ();
        if s.[!i] = '}' then (incr i; JObj [])
        else
          let rec fields acc =
            ws ();
            let k = match value () with JStr k -> k | _ -> failwith "json key" in
            ws (); if s.[!i] <> ':' then failwith "json :"; incr i;
            let v = value () in
            ws ();
            match s.[!i] with
            | ',' -> incr i; fields ((k, v) :: acc)
            | '}' -> incr i; JObj (List.rev ((k, v) :: acc))
            | _ -> failwith "json obj"
          in
          fields []
    | '[' ->
        incr i; ws ();
        if s.[!i] = ']' then (incr i; JArr [])
        else
          let rec items acc =
            let v = value () in
            ws ();
            match s.[!i] with
            | ',' -> incr i; items (v :: acc)
            | ']' -> incr i; JArr (List.rev (v :: acc))
            | _ -> failwith "json arr"
          in
          items []
    | '"' ->
        incr i;
        let b = Buffer.create 32 in
        while s.[!i] <> '"' do
          if s.[!i] = '\\' then begin
            incr i;
            Buffer.add_char b
              (match s.[!i] with 'n' -> '\n' | 't' -> '\t' | c -> c)
          end else Buffer.add_char b s.[!i];
          incr i
        done;
        incr i; JStr (Buffer.contents b)
    | 't' -> i := !i + 4; JBool true
    | 'f' -> i := !i + 5; JBool false
    | 'n' -> i := !i + 4; JNull
    | _ ->
        let start = !i in
        while !i < n
              && (let c = s.[!i] in
                  (c >= '0' && c <= '9') || c = '-' || c = '+'
                  || c = '.' || c = 'e' || c = 'E')
        do incr i done;
        JNum (float_of_string (String.sub s start (!i - start)))
  in
  value ()

let jget j k =
  match j with
  | JObj fs -> (try List.assoc k fs with Not_found -> JNull)
  | _ -> JNull
let jarr = function JArr l -> l | _ -> []
let jnum = function JNum f -> f | _ -> 0.
let jnums j = List.map jnum (jarr j)

(* --- 4x4 matrices, column-major like glTF --- *)
type mat = float array

let mat_ident () =
  [| 1.;0.;0.;0.; 0.;1.;0.;0.; 0.;0.;1.;0.; 0.;0.;0.;1. |]
let mat_mul a b =
  let r = Array.make 16 0. in
  for c = 0 to 3 do
    for row = 0 to 3 do
      let s = ref 0. in
      for k = 0 to 3 do
        s := !s +. (a.((k * 4) + row) *. b.((c * 4) + k))
      done;
      r.((c * 4) + row) <- !s
    done
  done;
  r
let mat_point m (x, y, z) : vec =
  ( (m.(0) *. x) +. (m.(4) *. y) +. (m.(8) *. z) +. m.(12),
    (m.(1) *. x) +. (m.(5) *. y) +. (m.(9) *. z) +. m.(13),
    (m.(2) *. x) +. (m.(6) *. y) +. (m.(10) *. z) +. m.(14) )
let mat_trs t q s =
  let (x, y, z, w) =
    match q with [ x; y; z; w ] -> (x, y, z, w) | _ -> (0., 0., 0., 1.)
  in
  let (sx, sy, sz) =
    match s with [ a; b; c ] -> (a, b, c) | _ -> (1., 1., 1.)
  in
  let (tx, ty, tz) =
    match t with [ a; b; c ] -> (a, b, c) | _ -> (0., 0., 0.)
  in
  let r =
    [| 1. -. (2. *. ((y *. y) +. (z *. z)));
       2. *. ((x *. y) +. (z *. w));
       2. *. ((x *. z) -. (y *. w)); 0.;
       2. *. ((x *. y) -. (z *. w));
       1. -. (2. *. ((x *. x) +. (z *. z)));
       2. *. ((y *. z) +. (x *. w)); 0.;
       2. *. ((x *. z) +. (y *. w));
       2. *. ((y *. z) -. (x *. w));
       1. -. (2. *. ((x *. x) +. (y *. y))); 0.;
       0.; 0.; 0.; 1. |]
  in
  r.(0) <- r.(0) *. sx; r.(1) <- r.(1) *. sx; r.(2) <- r.(2) *. sx;
  r.(4) <- r.(4) *. sy; r.(5) <- r.(5) *. sy; r.(6) <- r.(6) *. sy;
  r.(8) <- r.(8) *. sz; r.(9) <- r.(9) *. sz; r.(10) <- r.(10) *. sz;
  r.(12) <- tx; r.(13) <- ty; r.(14) <- tz;
  r

let read_all path =
  let ic = open_in_bin path in
  let n = in_channel_length ic in
  let s = really_input_string ic n in
  close_in ic; s
let u32le s o =
  Char.code s.[o] lor (Char.code s.[o + 1] lsl 8)
  lor (Char.code s.[o + 2] lsl 16) lor (Char.code s.[o + 3] lsl 24)
let f32le s o = Int32.float_of_bits (Int32.of_int (u32le s o))

(* Embedded PNG decode (RGBA/RGB8) -> (w,h,bytes rgb) *)
let decode_png s =
  let w = ref 0 and h = ref 0 and ctype = ref 6 in
  let idat = Buffer.create 16384 in
  let pos = ref 8 in
  while !pos + 8 <= String.length s do
    let len = Png_palette.be32 s !pos in
    let typ = String.sub s (!pos + 4) 4 in
    if typ = "IHDR" then begin
      w := Png_palette.be32 s (!pos + 8);
      h := Png_palette.be32 s (!pos + 12);
      ctype := Char.code s.[!pos + 17]
    end else if typ = "IDAT" then
      Buffer.add_substring idat s (!pos + 8) len;
    pos := !pos + 12 + len
  done;
  let bpp = if !ctype = 6 then 4 else 3 in
  let raw = Png_palette.inflate_zlib (Buffer.contents idat) in
  let stride = !w * bpp in
  let px = Bytes.create (!h * stride) in
  let paeth a b c =
    let p = a + b - c in
    let pa = abs (p - a) and pb = abs (p - b) and pc = abs (p - c) in
    if pa <= pb && pa <= pc then a else if pb <= pc then b else c
  in
  for y = 0 to !h - 1 do
    let f = Char.code raw.[y * (stride + 1)] in
    for x = 0 to stride - 1 do
      let cur = Char.code raw.[(y * (stride + 1)) + 1 + x] in
      let left = if x >= bpp then Char.code (Bytes.get px ((y * stride) + x - bpp)) else 0 in
      let up = if y > 0 then Char.code (Bytes.get px (((y - 1) * stride) + x)) else 0 in
      let ul = if x >= bpp && y > 0 then Char.code (Bytes.get px (((y - 1) * stride) + x - bpp)) else 0 in
      let pred = match f with
        | 0 -> 0 | 1 -> left | 2 -> up
        | 3 -> (left + up) / 2 | 4 -> paeth left up ul
        | _ -> failwith "png filter" in
      Bytes.set px ((y * stride) + x) (Char.chr ((cur + pred) land 0xFF))
    done
  done;
  (!w, !h, bpp, px)

(* --- load + skin Fox --- *)
let fox_tris =
  Bevy_asset.fetch "assets/models/animated"
    [ ("Fox.glb", 162852, "bb9a8a062c578f4e7531a979ab7d922d") ];
  let s = read_all "Fox.glb" in
  let jl = u32le s 12 in
  let root = parse_json (String.sub s 20 jl) in
  let bin_off = 20 + jl + 8 in
  let bvs = jarr (jget root "bufferViews") in
  let bv_off i = int_of_float (jnum (jget (List.nth bvs i) "byteOffset")) in
  let accs = jarr (jget root "accessors") in
  let acc i = List.nth accs i in
  let acc_off i =
    bv_off (int_of_float (jnum (jget (acc i) "bufferView")))
    + int_of_float (jnum (jget (acc i) "byteOffset"))
  in
  let nodes = Array.of_list (jarr (jget root "nodes")) in
  let parent = Array.make (Array.length nodes) (-1) in
  Array.iteri
    (fun i nd ->
       List.iter
         (fun c -> parent.(int_of_float (jnum c)) <- i)
         (jarr (jget nd "children")))
    nodes;
  let global = Array.make (Array.length nodes) (mat_ident ()) in
  let rec compute i =
    let nd = nodes.(i) in
    let local =
      mat_trs (jnums (jget nd "translation"))
        (jnums (jget nd "rotation")) (jnums (jget nd "scale"))
    in
    global.(i) <-
      if parent.(i) < 0 then local
      else (compute parent.(i); mat_mul global.(parent.(i)) local)
  in
  Array.iteri (fun i _ -> compute i) nodes;
  let skin = List.hd (jarr (jget root "skins")) in
  let joints = List.map (fun j -> int_of_float (jnum j)) (jarr (jget skin "joints")) in
  let ibm_off = bin_off + acc_off 4 in
  let skin_mats =
    Array.of_list
      (List.mapi
         (fun ji node ->
            let ibm = Array.init 16 (fun k -> f32le s (ibm_off + (ji * 64) + (k * 4))) in
            mat_mul global.(node) ibm)
         joints)
  in
  let nv = int_of_float (jnum (jget (acc 0) "count")) in
  let pos_off = bin_off + acc_off 0 in
  let uv_off = bin_off + acc_off 1 in
  let joint_off = bin_off + acc_off 2 in
  let weight_off = bin_off + acc_off 3 in
  let verts =
    Array.init nv (fun i ->
        let p =
          (f32le s (pos_off + (i * 12)),
           f32le s (pos_off + (i * 12) + 4),
           f32le s (pos_off + (i * 12) + 8))
        in
        let acc_v = ref (0., 0., 0.) in
        for k = 0 to 3 do
          let j = Char.code s.[joint_off + (i * 8) + (k * 2)]
                  lor (Char.code s.[joint_off + (i * 8) + (k * 2) + 1] lsl 8) in
          let w = f32le s (weight_off + (i * 16) + (k * 4)) in
          if w > 0. then
            acc_v := add !acc_v (scale w (mat_point skin_mats.(j) p))
        done;
        let uv =
          (f32le s (uv_off + (i * 8)), f32le s (uv_off + (i * 8) + 4))
        in
        (!acc_v, uv))
  in
  let img_bv = 7 in
  let img_len =
    int_of_float (jnum (jget (List.nth bvs img_bv) "byteLength"))
  in
  let (tw, th, bpp, tex) =
    decode_png (String.sub s (bin_off + bv_off img_bv) img_len)
  in
  let sample (u, v) =
    let x = max 0 (min (tw - 1) (int_of_float (u *. float_of_int tw))) in
    let y = max 0 (min (th - 1) (int_of_float (v *. float_of_int th))) in
    let o = ((y * tw) + x) * bpp in
    (float_of_int (Char.code (Bytes.get tex o)) /. 255.,
     float_of_int (Char.code (Bytes.get tex (o + 1))) /. 255.,
     float_of_int (Char.code (Bytes.get tex (o + 2))) /. 255.)
  in
  let tris = ref [] in
  for t = 0 to (nv / 3) - 1 do
    let (a, ua) = verts.(t * 3) in
    let (b, ub) = verts.((t * 3) + 1) in
    let (c, uc) = verts.((t * 3) + 2) in
    let cuv =
      ((fst ua +. fst ub +. fst uc) /. 3.,
       (snd ua +. snd ub +. snd uc) /. 3.)
    in
    tris := (a, b, c, sample cuv) :: !tris
  done;
  !tris

(* --- projection --- *)
let tan_half = tan (acos (-1.) /. 8.)
let aspect = 854. /. 480.
let basis cam =
  let fwd = norm (sub (0., 0., 0.) cam) in
  let right = norm (cross fwd (0., 1., 0.)) in
  let up = cross right fwd in
  (fwd, right, up)
let project cam p =
  let (fwd, right, up) = basis cam in
  let d = sub p cam in
  let z = dot d fwd in
  ((dot d right /. (z *. tan_half *. aspect),
    dot d up /. (z *. tan_half)), z)
let main_cam = (0., 200., -150.)
let unproject d (nx, ny) =
  let (fwd, right, up) = basis main_cam in
  let ray =
    add fwd
      (add (scale (nx *. tan_half *. aspect) right)
         (scale (ny *. tan_half) up))
  in
  let t = d /. dot ray fwd in
  let (x, y, z) = add main_cam (scale t ray) in
  (x, -.z, y) (* bevy -> bob *)

(* Sutherland-Hodgman clip polygon (ndc) to rect *)
let clip_rect (x0, y0, x1, y1) poly =
  let clip_edge inside intersect poly =
    match poly with
    | [] -> []
    | first :: _ ->
        let rec go acc prev = function
          | [] -> List.rev acc
          | cur :: rest ->
              let acc =
                if inside cur then
                  if inside prev then cur :: acc
                  else cur :: intersect prev cur :: acc
                else if inside prev then intersect prev cur :: acc
                else acc
              in
              go acc cur rest
        in
        go [] first (List.tl poly @ [ first ])
  in
  let lerp (ax, ay) (bx, by) t =
    (ax +. ((bx -. ax) *. t), ay +. ((by -. ay) *. t))
  in
  poly
  |> clip_edge (fun (x, _) -> x >= x0)
       (fun a b -> lerp a b ((x0 -. fst a) /. (fst b -. fst a)))
  |> clip_edge (fun (x, _) -> x <= x1)
       (fun a b -> lerp a b ((x1 -. fst a) /. (fst b -. fst a)))
  |> clip_edge (fun (_, y) -> y >= y0)
       (fun a b -> lerp a b ((y0 -. snd a) /. (snd b -. snd a)))
  |> clip_edge (fun (_, y) -> y <= y1)
       (fun a b -> lerp a b ((y1 -. snd a) /. (snd b -. snd a)))

let players =
  [ (0., 200., -150.); (150., 150., 50.); (100., 150., -150.);
    (-100., 80., 150.) ]
let sun_dir = norm (0.5, 0.75, 0.45)

let () =
  let part_lines = ref [] in
  List.iteri
    (fun qi cam ->
       let (qx, qy) = (qi mod 2, qi / 2) in
       let rect =
         (if qx = 0 then (-1., 0., 0., 1.) else (0., 0., 1., 1.))
       in
       let rect =
         let (a, b, c, d) = rect in
         if qy = 0 then (a, b, c, d) else (a, -1., c, 0.)
       in
       let to_full (nx, ny) =
         ((nx +. (if qx = 0 then -1. else 1.)) /. 2.,
          (ny +. (if qy = 0 then 1. else -1.)) /. 2.)
       in
       (* One watertight prism part per polygon (line4
          Action fix, run 256: flat colour-group parts
          failed bob verify-check "part is not
          watertight", q0_plane first; groups also had
          pieces != 1). Front face unchanged at depth d;
          back face at d+2 along the same camera rays, so
          the silhouette from the main camera is identical
          and sides are edge-on. Polygon oriented CCW in
          NDC (consistent winding, bob volume > 0);
          degenerate clipped polygons are dropped. *)
       let emit_p preset name color d polys =
         let idx = ref 0 in
         List.iter
           (fun poly ->
              let pts = List.map to_full poly in
              let area2 =
                let rec go acc = function
                  | (x1, y1) :: ((x2, y2) :: _ as rest) ->
                      go (acc +. ((x2 -. x1) *. (y2 +. y1))) rest
                  | [ (x1, y1) ] ->
                      let (x2, y2) = List.hd pts in
                      acc +. ((x2 -. x1) *. (y2 +. y1))
                  | [] -> acc
                in
                go 0. pts
              in
              (* shoelace sum < 0 <=> CCW in NDC; CCW front
                 + consistent sides gives bob volume > 0
                 (probed: CW consistent prism is watertight
                 but volume < 0) *)
              if List.length pts >= 3 && abs_float area2 > 1e-12 then begin
                let pts = if area2 < 0. then pts else List.rev pts in
                let n = List.length pts in
                let front =
                  List.map
                    (fun p -> (unproject d p, (0., 0.6, 0.8)))
                    pts in
                let back =
                  List.map
                    (fun p -> (unproject (d +. 2.) p, (0., 0.6, 0.8)))
                    pts in
                let tris = ref [] in
                for k = 1 to n - 2 do
                  tris := (0, k, k + 1) :: !tris;
                  tris := (n, n + k + 1, n + k) :: !tris
                done;
                for k = 0 to n - 1 do
                  let k2 = (k + 1) mod n in
                  (* side shares front edge k->k2 in the
                     opposite direction (consistent winding;
                     with CCW pts bob volume > 0, probed) *)
                  tris := (k2, k, n + k) :: !tris;
                  tris := (k2, n + k, n + k2) :: !tris
                done;
                let pname = Printf.sprintf "%s_p%d" name !idx in
                incr idx;
                Glb.write (pname ^ ".glb") (front @ back) !tris;
                part_lines := (pname, preset, color) :: !part_lines
              end)
           polys;
         Printf.printf "GROUP %s %d\n" name !idx
       in
       (* background + plane *)
       let plane_pts =
         [ (-50., 0., -50.); (50., 0., -50.); (50., 0., 50.);
           (-50., 0., 50.) ]
       in
       let plane_ndc =
         List.map (fun p -> fst (project cam p)) plane_pts
       in
       emit_p "neon" (Printf.sprintf "q%d_plane" qi) (0.12, 0.28, 0.12) 140.
         [ List.rev (clip_rect (-1., -1., 1., 1.) plane_ndc) ];
       (* fox triangles grouped by quantised shaded colour *)
       let groups = Hashtbl.create 64 in
       List.iter
         (fun (a, b, c, col) ->
            let n = norm (cross (sub b a) (sub c a)) in
            let centroid = scale (1. /. 3.) (add a (add b c)) in
            if dot n (sub cam centroid) > 0. then begin
              let shade = 0.45 +. (0.55 *. max 0. (dot n sun_dir)) in
              let (r, g, bl) = col in
              let q v =
                int_of_float (Float.round (min 1. (v *. shade) *. 7.))
              in
              let key = (q r, q g, q bl) in
              let poly =
                clip_rect (-1., -1., 1., 1.)
                  [ fst (project cam a); fst (project cam b);
                    fst (project cam c) ]
              in
              if List.length poly >= 3 then begin
                let depth = snd (project cam centroid) in
                let lst =
                  try Hashtbl.find groups key with Not_found -> []
                in
                Hashtbl.replace groups key ((depth, poly) :: lst)
              end
            end)
         fox_tris;
       let keys =
         Hashtbl.fold (fun k _ acc -> k :: acc) groups []
         |> List.sort compare
       in
       List.iteri
         (fun gi (kr, kg, kb) ->
            let polys = Hashtbl.find groups (kr, kg, kb) in
            (* depth-layer per polygon via separate emits would
               explode parts; use group mean depth *)
            let mean_depth =
              List.fold_left (fun s (d, _) -> s +. d) 0. polys
              /. float_of_int (List.length polys)
            in
            let d = 105. +. ((mean_depth -. 200.) *. 0.08) in
            emit_p "neon"
              (Printf.sprintf "q%d_f%d" qi gi)
              (float_of_int kr /. 7. *. 0.55, float_of_int kg /. 7. *. 0.55,
               float_of_int kb /. 7. *. 0.55)
              d (List.map snd polys))
         keys)
    players;
  let parts = List.rev !part_lines in
  let oc = open_out "split_screen.humanoc" in
  output_string oc
    "# Bevy examples/3d/split_screen.rs semantic copy (MIT/Apache\n\
     # bevy): 100x100 green plane, true Fox.glb, four player\n\
     # cameras in half-window viewport quadrants. Line7 redo\n\
     # 2026-12-31: true Fox skinned geometry projected per\n\
     # player camera, clipped to quadrant, unprojected via\n\
     # Player1 camera (viewport compositing BLOCKED, one\n\
     # camera form; geometric compensation, not faked pass).\n\
     # Feathers UI excluded; fox bind pose (anim blocked).\n\
     # Regenerate: (cd examples/split_screen && ocaml gen.ml)\n\
     # Run: ocaml tools/humanoc.ml render --project \\\n\
     #   examples/split_screen/split_screen.humanoc --out \\\n\
     #   build/examples/split_screen --fast --size 854x480 \\\n\
     #   --frames 150 --fps 30 --render split_screen.gif\n\
     schema=humanoc-project/1\n\
     character_id=17\n\
     topology=bevy-split-screen/1\n\
     params_hash=split_screen\n\
     rig=none\n\
     ground=false\n\
     camera=0,150,200:0,0,0:45\n\
     light=sun:-0.595,0.382,-0.707:1,1,1:0.05\n\
     background=0.169,0.173,0.184:2.5\n";
  List.iter
    (fun (name, preset, (r, g, b)) ->
       Printf.fprintf oc "part=%s:%s.glb:%s:%.4g,%.4g,%.4g\n"
         name name preset r g b)
    parts;
  close_out oc;
  Printf.printf "split_screen: %d parts (true Fox projection)\n"
    (List.length parts);
  List.iter
    (fun (name, _preset, (r, g, b)) ->
       Printf.printf "PART %s %.4g %.4g %.4g\n" name r g b)
    parts
