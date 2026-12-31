(* Generator for examples/gltf_load_gltf_extras: fetch the
   real upstream asset pinned+verified (tools/bevy_asset.ml);
   fetched file is gitignored, never committed. Scene and
   blocked register: gltf_load_gltf_extras.humanoc header.
   Run: (cd examples/gltf_load_gltf_extras && ocaml gen.ml)

   Line4 residual redo 2026-12-31: the upstream UI Text list
   (extras values per entity) is UI-excluded/blocked, so the
   four real extras payloads are compensated as honest 3D
   geometry, NOT as UI: a chip + label bar + seven-segment
   digit bars per row (scene=42, node=39, mesh=0.5, material
   string shown as three word bars), laid out in the camera
   screen plane at the cube's depth, upper-left where the
   upstream text sits. Each bar is its own GLB part (bob
   verify rejects intersecting components in one part).
   Camera constants below must match main.rt setup. *)
#use "../../tools/bevy_asset.ml";;
#use "../../tools/glb.ml";;

type v3 = float * float * float

let add (a, b, c) (d, e, f) : v3 = (a +. d, b +. e, c +. f)
let sub (a, b, c) (d, e, f) : v3 = (a -. d, b -. e, c -. f)
let scale s (a, b, c) : v3 = (s *. a, s *. b, s *. c)
let cross (a, b, c) (d, e, f) : v3 =
  (b *. f -. c *. e, c *. d -. a *. f, a *. e -. b *. d)
let dot (a, b, c) (d, e, f) = a *. d +. b *. e +. c *. f
let normalize v =
  let l = sqrt (dot v v) in
  if l < 1e-12 then failwith "gen: zero vector" else scale (1. /. l) v

(* Camera (main.rt): pos -> target, fov 45. Screen basis:
   right r, up u, forward f; label plane through target. *)
let cam_pos : v3 = (1.65, -1.65, 1.65)
let cam_target : v3 = (-0.2, -0.2, 0.16)
let fwd = normalize (sub cam_target cam_pos)
let right = normalize (cross fwd (0., 0., 1.))
let up = cross right fwd
let screen x y : v3 =
  add cam_target (add (scale x right) (scale y up))

let parts : string list ref = ref []

(* Oriented thin box in the screen plane: centre (x,y) in
   screen coords, size (w,h), thickness along -fwd. *)
let bar name x y w h colour =
  let c = screen x y in
  let hw = w /. 2. and hh = h /. 2. and ht = 0.012 in
  let corner sx sy sz =
    add c
      (add (scale (sx *. hw) right)
         (add (scale (sy *. hh) up) (scale (sz *. ht) fwd)))
  in
  let verts =
    [ (corner (-1.) (-1.) (-1.), scale (-1.) fwd);
      (corner 1. (-1.) (-1.), scale (-1.) fwd);
      (corner 1. 1. (-1.), scale (-1.) fwd);
      (corner (-1.) 1. (-1.), scale (-1.) fwd);
      (corner (-1.) (-1.) 1., fwd);
      (corner 1. (-1.) 1., fwd);
      (corner 1. 1. 1., fwd);
      (corner (-1.) 1. 1., fwd) ]
  in
  (* Face normals are approximated by the view axis; the
     parts use the neon preset (unlit), so only the
     silhouette matters. Winding CCW from outside in the
     (right, up, fwd) frame (right-handed: right x up =
     -fwd, so the -fwd face is the camera-facing one). *)
  let tris =
    [ (0, 1, 2); (0, 2, 3); (* camera face *)
      (4, 6, 5); (4, 7, 6); (* back *)
      (0, 5, 1); (0, 4, 5); (* bottom *)
      (3, 6, 7); (3, 2, 6); (* top *)
      (0, 7, 4); (0, 3, 7); (* left *)
      (1, 6, 2); (1, 5, 6) (* right *) ]
  in
  Glb.write (name ^ ".glb") verts tris;
  parts :=
    Printf.sprintf "part=%s:%s.glb:neon:%s" name name colour
    :: !parts

(* Seven-segment digit: local box (x0, y0) lower-left,
   width dw, height dh. Segment rects as (cx, cy, w, h)
   in unit digit space. *)
let seg_rects = function
  | 'a' -> (0.5, 0.97, 0.86, 0.13)
  | 'b' -> (0.93, 0.74, 0.14, 0.42)
  | 'c' -> (0.93, 0.26, 0.14, 0.42)
  | 'd' -> (0.5, 0.03, 0.86, 0.13)
  | 'e' -> (0.07, 0.26, 0.14, 0.42)
  | 'f' -> (0.07, 0.74, 0.14, 0.42)
  | 'g' -> (0.5, 0.5, 0.86, 0.13)
  | _ -> failwith "gen: bad segment"

let digit_segs = function
  | '0' -> "abcdef"
  | '2' -> "abged"
  | '3' -> "abgcd"
  | '4' -> "fgbc"
  | '5' -> "afgcd"
  | '9' -> "abcdfg"
  | c -> failwith (Printf.sprintf "gen: no digit %c" c)

let counter = ref 0

let digit prefix x0 y0 dw dh c =
  let segs = digit_segs c in
  String.iter
    (fun s ->
       let (cx, cy, w, h) = seg_rects s in
       incr counter;
       bar
         (Printf.sprintf "%s_seg%d" prefix !counter)
         (x0 +. (cx *. dw)) (y0 +. (cy *. dh))
         (w *. dw) (h *. dh) "0.66,0.68,0.7")
    segs

(* One extras row: chip, label bar, then value glyphs.
   [value] is digits (with optional '.') or, when it starts
   with '"', three word bars for the material string. *)
let row name y label_len value =
  let x0 = -1.92 in
  bar (name ^ "_chip") (x0 +. 0.045) y 0.09 0.09
    "0.38,0.44,0.52";
  bar (name ^ "_label")
    (x0 +. 0.16 +. (label_len /. 2.)) y label_len 0.038
    "0.52,0.54,0.58";
  let vx = x0 +. 1.04 in
  if String.length value > 0 && value.[0] = '"' then begin
    let lens = [ 0.13; 0.22; 0.24 ] in
    let _ =
      List.fold_left
        (fun x len ->
           incr counter;
           bar
             (Printf.sprintf "%s_word%d" name !counter)
             (x +. (len /. 2.)) y len 0.05 "0.66,0.68,0.7";
           x +. len +. 0.07)
        vx lens
    in
    ()
  end else begin
    let _ =
      String.fold_left
        (fun x c ->
           if c = '.' then begin
             incr counter;
             bar
               (Printf.sprintf "%s_dot%d" name !counter)
               (x +. 0.02) (y -. 0.055) 0.035 0.035
               "0.66,0.68,0.7";
             x +. 0.07
           end else begin
             digit name x (y -. 0.075) 0.085 0.15 c;
             x +. 0.115
           end)
        vx value
    in
    ()
  end

let () =
  Bevy_asset.fetch "assets/models/extras"
    [ ("gltf_extras.glb", 2200, "b5cd9c654da3e06a594dbf6ba30dd519") ];
  (* Real payloads: scene my_scene_property=42, node
     my_custom_object_property=39, mesh
     some_custom_mesh_property=0.5, material
     my_material_property="some important information". *)
  row "extras_scene" 0.98 0.62 "42";
  row "extras_node" 0.76 0.78 "39";
  row "extras_mesh" 0.54 0.7 "0.5";
  row "extras_material" 0.32 0.66 "\"some important information\"";
  List.iter print_endline (List.rev !parts);
  print_endline "gltf_load_gltf_extras: gltf_extras.glb + tag parts ready"
