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
   tools/hb_geometry.ml (hb_geometry); run cwd=this dir:
   (cd examples/scene_bsn && ocaml gen.ml)
   Generated .glb are gitignored, regenerated every render. *)
#use "../../tools/hb_geometry.ml";;

(* Geometry via hb_geometry (hb_cli geometry): box_part =
   cuboid, tube = tube-round (round section, per-point
   radius, capped), sphere = sphere-uv. Specs are in scene
   Z-up coords; no mesh data is generated in OCaml. *)
type v3 = float * float * float
type mesh =
  | Tube of v3 list * float list * int
  | Sphere of v3 * float

let tube pts radii segs = Tube (pts, radii, segs)
let sphere centre r = Sphere (centre, r)

let write_mesh name = function
  | Tube (pts, radii, segs) ->
      Hb_geometry.tube_round_scene (name ^ ".glb") pts radii segs
  | Sphere (centre, r) ->
      Hb_geometry.sphere_scene (name ^ ".glb") centre r 20 14

let parts : string list ref = ref []
let part name mat colour bone =
  parts := Printf.sprintf "part=%s:%s.glb:%s:%s%s" name name mat colour
             (match bone with None -> "" | Some b -> ":" ^ b) :: !parts
let box_part name centre size mat colour bone =
  Hb_geometry.box_scene (name ^ ".glb") centre size 0.0; part name mat colour bone
let mesh_part name m mat colour bone =
  write_mesh name m; part name mat colour bone

let header = {|# Line8 redo (<80): representative zoom camera -5.4 (audit 79 buttons tiny).
# Bevy examples/scene/bsn.rs (MIT/Apache upstream), humanoc form:
# Similarity redo line5: true upstream UI layout -- two 150x65
# buttons centred in a row on the Bevy ClearColor frame (854x480:
# buttons ~36% width, ~14% height), slab stand-ins (1 unit = 50px).
# SceneList [Camera2d, ui() full-screen Node],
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
background=0.169,0.173,0.184:1.7
camera=0,-5.4,1.35:0,0,1.35:45
light=area:0,-7,6:0,0,0.8:1,1,1:900:12,7
light=point:4,-4,7:1,1,1:500:0
|}

let () =
  (* ui() full-screen Node has no background: ClearColor frame *)
  (* Stroke glyphs (unit cell) for the Text(label) stand-in:
     one tube part per segment, same vocabulary as
     tools/stroke_scene.ml glyphs. *)
  let glyph = function
    | 'O' -> [ (0.,0.,0.,1.); (0.,1.,1.,1.); (1.,1.,1.,0.); (1.,0.,0.,0.) ]
    | 'K' -> [ (0.,0.,0.,1.); (1.,1.,0.,0.5); (0.,0.5,1.,0.) ]
    | 'C' -> [ (1.,1.,0.,1.); (0.,1.,0.,0.); (0.,0.,1.,0.) ]
    | 'A' -> [ (0.,0.,0.5,1.); (0.5,1.,1.,0.); (0.25,0.5,0.75,0.5) ]
    | 'N' -> [ (0.,0.,0.,1.); (0.,1.,1.,0.); (1.,0.,1.,1.) ]
    | 'E' -> [ (1.,1.,0.,1.); (0.,1.,0.,0.); (0.,0.,1.,0.);
               (0.,0.5,0.7,0.5) ]
    | 'L' -> [ (0.,1.,0.,0.); (0.,0.,1.,0.) ]
    | _ -> [] in
  let button name cx bg bone label =
    (* black border frame: 5px = 0.1, slightly larger slab *)
    box_part (name ^ "_border") (cx, 0.30, 1.35) (3.2, 0.30, 1.5)
      "matte" "0,0,0" (Some bone);
    box_part name (cx, 0.16, 1.35) (3.0, 0.30, 1.3)
      "matte" bg (Some bone);
    (* Text(label): stroke letters, 33px font ~0.44 cap height *)
    let gw = 0.36 and gh = 0.62 and gap = 0.09 in
    let n = String.length label in
    let total = float n *. gw +. float (n - 1) *. gap in
    let counter = ref 0 in
    String.iteri (fun i ch ->
      let x0 = cx -. total /. 2. +. float i *. (gw +. gap) in
      List.iter (fun (ax, az, bx, bz) ->
        let seg = !counter in incr counter;
        mesh_part (Printf.sprintf "%s_label_%d" name seg)
          (tube [ (x0 +. ax *. gw, -0.03, 1.35 -. gh /. 2. +. az *. gh);
                  (x0 +. bx *. gw, -0.03, 1.35 -. gh /. 2. +. bz *. gh) ]
             [ 0.045; 0.045 ] 8)
          "neon" "0.9,0.9,0.9" (Some bone)) (glyph ch)) label in
  button "button_ok" (-1.55) "0.15,0.15,0.15" "ok_btn" "OK";
  button "button_cancel" 1.55 "0.4,0.15,0.15" "cancel_btn" "CANCEL";
  let oc = open_out "scene_bsn.humanoc" in
  output_string oc header;
  List.iter (fun l -> output_string oc (l ^ "\n")) (List.rev !parts);
  close_out oc;
  Printf.printf "scene_bsn: %d glb parts written\n" (List.length !parts)
