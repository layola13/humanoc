(* Bevy examples/scene/bsn.rs (MIT/Apache upstream) -> GLB parts
   + scene_bsn.humanoc. Upstream semantics: BSN (Bevy Scene
   Notation) composition -- scene() is a SceneList [Camera2d,
   ui()]; ui() is a full-screen Node (100% x 100%, centred row,
   column_gap 5px) with Children [button("Ok") patched with an
   on(PointerPress) observer printing "Ok pressed!", button(
   "Cancel") with the same observer and a BackgroundColor patch
   srgb(0.4,0.15,0.15)]; button(label) is a reusable Scene:
   Button + Node 150x65, border 5px, BorderRadius::MAX, centred,
   BorderColor black, BackgroundColor srgb(0.15,0.15,0.15),
   Children [Text(label), TextFont FiraSans-Bold 33px,
   TextColor srgb(0.9,0.9,0.9), TextShadow]. Spawned via
   Startup scene.spawn().
   Humanoc form: nested slabs encode the composition tree
   (1 unit = 50px): camera marker + full-screen panel (the
   SceneList), two button slabs from the same button() shape
   (Ok dark, Cancel patched reddish), black border frames,
   label bars (2 bars = "Ok", 6 bars = "Cancel"; no text
   surface). Clip "press" swings the two button bones in
   opposite phase as a PointerPress stand-in.
   BLOCKED / excluded (registered, not faked):
   - UI is excluded per AGENTS.md: Node layout, Button widget,
     Text/TextFont/TextShadow and Camera2d are not copied as
     UI; only the composition tree is visualised in 3D.
   - bsn!/bsn_list! macros, Scene/SceneList/Template traits,
     field patching and spawn_scene have no bob/project
     surface; reuse+patch shown by identical button geometry
     with the Cancel colour patch.
   - on(PointerPress) observers / printing: no input surface;
     press shown as alternating bone swing only.
   Parts are GLB (AGENTS.md default, not OBJ) via
   tools/glb.ml; run cwd=this dir:
   (cd examples/scene_bsn && ocaml gen.ml)
   Generated .glb are gitignored, regenerated every render. *)
#use "../../tools/glb.ml";;

let pi = 4.0 *. atan 1.0

type v3 = float * float * float

let add (a, b, c) (d, e, f) : v3 = (a +. d, b +. e, c +. f)
let sub (a, b, c) (d, e, f) : v3 = (a -. d, b -. e, c -. f)
let scale s (a, b, c) : v3 = (s *. a, s *. b, s *. c)
let dot (a, b, c) (d, e, f) = a *. d +. b *. e +. c *. f
let cross (a, b, c) (d, e, f) : v3 =
  (b *. f -. c *. e, c *. d -. a *. f, a *. e -. b *. d)
let norm v =
  let l = sqrt (dot v v) in
  if l < 1e-12 then failwith "degenerate vector" else scale (1. /. l) v

type mesh = { mutable verts : (v3 * v3) list;
              mutable tris : (int * int * int) list; mutable n : int }

let new_mesh () = { verts = []; tris = []; n = 0 }
let vert m p n =
  m.verts <- (p, n) :: m.verts; m.n <- m.n + 1; m.n - 1
let tri m a b c = m.tris <- (a, b, c) :: m.tris
let quad m a b c d = tri m a b c; tri m a c d

let write_mesh name m =
  let vs = Array.of_list (List.rev m.verts) in
  let vol = List.fold_left (fun acc (a, b, c) ->
    let (ax, ay, az) = fst vs.(a) and (bx, by, bz) = fst vs.(b)
    and (cx, cy, cz) = fst vs.(c) in
    acc +. (ax *. (by *. cz -. bz *. cy)
            -. ay *. (bx *. cz -. bz *. cx)
            +. az *. (bx *. cy -. by *. cx)) /. 6.) 0. m.tris in
  let tris = if vol < 0. then List.map (fun (a, b, c) -> (a, c, b)) m.tris
             else m.tris in
  Glb.write (name ^ ".glb") (Array.to_list vs) tris

(* tube along a polyline, per-point radius, capped ends *)
let tube pts radii segs =
  let m = new_mesh () in
  let pts = Array.of_list pts and radii = Array.of_list radii in
  let np = Array.length pts in
  let tangent i =
    let a = pts.(max 0 (i - 1)) and b = pts.(min (np - 1) (i + 1)) in
    norm (sub b a) in
  let t0 = tangent 0 in
  let seed = if abs_float (dot t0 (0., 0., 1.)) > 0.9
             then (1., 0., 0.) else (0., 0., 1.) in
  let normal = ref (norm (sub seed (scale (dot seed t0) t0))) in
  let rings = Array.init np (fun i ->
    let t = tangent i in
    normal := norm (sub !normal (scale (dot !normal t) t));
    let b = cross t !normal in
    Array.init segs (fun j ->
      let a = 2. *. pi *. float j /. float segs in
      let dir = add (scale (cos a) !normal) (scale (sin a) b) in
      vert m (add pts.(i) (scale radii.(i) dir)) dir)) in
  for i = 0 to np - 2 do
    for j = 0 to segs - 1 do
      let j1 = (j + 1) mod segs in
      quad m rings.(i).(j) rings.(i).(j1) rings.(i + 1).(j1) rings.(i + 1).(j)
    done
  done;
  let cap i flip =
    let t = tangent i in
    let c = vert m pts.(i) (scale flip t) in
    for j = 0 to segs - 1 do
      let j1 = (j + 1) mod segs in
      if flip < 0. then tri m c rings.(i).(j1) rings.(i).(j)
      else tri m c rings.(i).(j) rings.(i).(j1)
    done in
  cap 0 (-1.); cap (np - 1) 1.;
  m

let parts : string list ref = ref []
let part name mat colour bone =
  parts := Printf.sprintf "part=%s:%s.glb:%s:%s%s" name name mat colour
             (match bone with None -> "" | Some b -> ":" ^ b) :: !parts
let box_part name centre size mat colour bone =
  Glb.write_box (name ^ ".glb") centre size 0.0; part name mat colour bone
let mesh_part name m mat colour bone =
  write_mesh name m; part name mat colour bone

let header = {|# Bevy examples/scene/bsn.rs (MIT/Apache upstream), humanoc form:
# BSN composition visualised as nested slabs (1 unit = 50px):
# SceneList [Camera2d marker, ui() full-screen Node panel],
# Children [button("Ok"), button("Cancel") with BackgroundColor
# patch srgb(0.4,0.15,0.15)]; button() = 150x65 Node, 5px black
# border, BackgroundColor srgb(0.15,0.15,0.15), Text label bars
# (2 = Ok, 6 = Cancel). Clip "press" swings button bones in
# opposite phase (PointerPress stand-in). Scene Z-up.
# BLOCKED / excluded (registered, not faked):
# - UI excluded per AGENTS.md: Node/Button/Text/Camera2d not
#   copied as UI, composition tree only.
# - bsn!/bsn_list!/Scene/Template/patching/spawn_scene: no
#   bob/project surface; reuse+patch = same geometry, Cancel
#   colour patched.
# - on(PointerPress) observers + println: no input surface.
# Regenerate: (cd examples/scene_bsn && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/scene_bsn/scene_bsn.humanoc \
#     --out build/examples/scene_bsn --fast --size 854x480 \
#     --frames 150 --fps 30 --render scene_bsn.gif
schema=humanoc-project/1
character_id=701
topology=bevy-scene-bsn/1
params_hash=scene_bsn
rig=custom
bone=root:-:0,0,0:0,0,1
bone=ok_btn:root:-1.6,0,0.2:-1.6,0,1.2
bone=cancel_btn:root:1.6,0,0.2:1.6,0,1.2
clip=press
clipdecl=press:5
clippose=press:ok_btn:0,0,0:6,0,0
clippose=press:cancel_btn:6,0,0:0,0,0
ground=false
background=0.08,0.09,0.11:0.6
camera=0,-11,3.4:0,0,1.0:42
light=area:0,-7,6:0,0,0.8:1,1,1:900:12,7
light=point:4,-4,7:1,1,1:500:0
|}

let () =
  (* SceneList root plinth + Camera2d marker (left, small) *)
  box_part "base" (0., 0.35, -0.16) (10.4, 3.4, 0.32)
    "matte" "0.16,0.17,0.20" None;
  box_part "camera2d" (-4.3, 0., 0.55) (0.7, 0.5, 0.7)
    "plastic" "0.35,0.55,0.95" None;
  mesh_part "camera_lens"
    (tube [ (-4.3, -0.25, 0.55); (-4.3, -0.62, 0.55) ] [ 0.2; 0.26 ] 16)
    "plastic" "0.10,0.12,0.16" None;
  (* ui() full-screen Node panel: 100% x 100% centred row *)
  box_part "ui_panel" (0.4, 0.55, 1.35) (7.6, 0.35, 3.1)
    "matte" "0.22,0.23,0.27" None;
  (* button(label) reused twice: 150x65px = 3.0x1.3, gap 5px;
     centres x = 0.4 -/+ (1.5 + 0.05 + 1.5) + ... row centred
     on panel: total width 3+0.1+3 = 6.1, centres 0.4-/+1.55 *)
  let button name cx bg bone label_bars =
    (* black border frame: 5px = 0.1, slightly larger slab *)
    box_part (name ^ "_border") (cx, 0.30, 1.35) (3.2, 0.30, 1.5)
      "matte" "0,0,0" (Some bone);
    box_part name (cx, 0.16, 1.35) (3.0, 0.30, 1.3)
      "plastic" bg (Some bone);
    (* Text(label) bars: one bar per character, 33px font *)
    let bw = 0.30 in
    let total = float label_bars *. bw +. float (label_bars - 1) *. 0.09 in
    for i = 0 to label_bars - 1 do
      let x = cx -. total /. 2. +. bw /. 2. +. float i *. (bw +. 0.09) in
      box_part (Printf.sprintf "%s_label_%d" name i)
        (x, -0.03, 1.35) (bw, 0.08, 0.55)
        "neon" "0.9,0.9,0.9" (Some bone)
    done in
  button "button_ok" (-1.15) "0.15,0.15,0.15" "ok_btn" 2;
  button "button_cancel" 1.95 "0.4,0.15,0.15" "cancel_btn" 6;
  (* on(PointerPress) observer markers under each button *)
  mesh_part "observer_ok"
    (tube [ (-1.15, 0., 0.45); (-1.15, 0., 0.12) ] [ 0.05; 0.16 ] 12)
    "neon" "0.95,0.75,0.25" None;
  mesh_part "observer_cancel"
    (tube [ (1.95, 0., 0.45); (1.95, 0., 0.12) ] [ 0.05; 0.16 ] 12)
    "neon" "0.95,0.75,0.25" None;
  let oc = open_out "scene_bsn.humanoc" in
  output_string oc header;
  List.iter (fun l -> output_string oc (l ^ "\n")) (List.rev !parts);
  close_out oc;
  Printf.printf "scene_bsn: %d glb parts written\n" (List.length !parts)
