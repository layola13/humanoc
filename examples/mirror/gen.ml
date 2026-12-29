(* Bevy examples/3d/mirror.rs -> GLB parts (MIT/Apache upstream).
   Semantics copied, scaled 1/50 (upstream units are metres at
   orbit distance 500): mirror plane 300x150 at bevy (-25,75,0)
   rot_x(-90deg) facing -z; green Circle r=200 at (-25,0,0);
   animated Fox.glb at (-50,0,-100); directional light 5000 lux
   from (-85,16,-200) looking at (-50,0,100); main camera orbit
   start normalize(-2,1,-2)*500 looking at (-25,20,0), fov 45.
   Bevy y-up -> bob z-up: (x,y,z)->(x,-z,y); geometry below is
   already scene z-up (mirror wall x in [-3.5,2.5], y=0,
   z in [0,3]; ground disc r=4 at (-0.5,0,0); fox at (-1,2,0)).
   This script also writes mirror.humanoc (bloom_3d precedent).
   Approximations / blocked (also in the .humanoc header):
   - MIRROR MECHANISM DIFFERS: upstream renders the scene with a
     second reflected camera to a texture and samples it
     screen-space in an ExtendedMaterial shader. bob project
     form has no render-target/second-camera/screen-space
     shader surface (blocked, not faked), and bob metal
     presets give no sharp planar reflection of diffuse
     geometry (probe-verified: chrome reflects env/lights
     only, aluminum/steel blur the fox to a faint smudge).
     So the mirror image is mirrored fox GEOMETRY (refl_*
     parts, y negated) behind a bob "glass" mirror plane --
     the same mirror-world idea upstream renders, as real
     geometry bob path-traces. Same visual result, different
     mechanism; no oblique near-clip / culling subtleties.
   - Fox.glb (animated glTF scene) blocked: no asset/scene/
     animation surface in project form; a low-poly box fox
     stand-in (body/head/snout/ears/legs/tail, one part each)
     stands at the upstream position, static.
   - mouse orbit camera + MoveCamera/MoveMirror UI buttons:
     static project; camera snapshot is orbited to the
     right-front so the fox and its mirror image separate on
     screen (at the exact start the reflection hides behind
     the fox); UI excluded per AGENTS.md. Dark backdrop
     sphere: bob's bright world washes the reflection out
     (probe-verified); directional light -> area panels.
   Parts are GLB (AGENTS.md default, not OBJ) via tools/glb.ml;
   run with cwd = this directory: (cd examples/mirror && ocaml gen.ml)
   Generated .glb parts are gitignored, regenerated every render. *)
#use "../../tools/glb.ml";;

type v3 = float * float * float

let add (a, b, c) (d, e, f) : v3 = (a +. d, b +. e, c +. f)
let scale s (a, b, c) : v3 = (s *. a, s *. b, s *. c)
let neg v = scale (-1.) v

(* Oriented box: centre, orthonormal axes u v w (right-handed,
   u x v = w), half extents along each axis. 24 verts, flat
   outward normals, CCW from outside. *)
let write_obox path centre axes (hu, hv, hw) =
  let ax = Array.of_list axes and ext = [| hu; hv; hw |] in
  (* (normal axis, sign, tangent a, tangent b) with a x b = sign*n *)
  let specs =
    [ (2, 1., 0, 1); (2, -1., 1, 0); (0, 1., 1, 2);
      (0, -1., 2, 1); (1, 1., 2, 0); (1, -1., 0, 2) ] in
  let verts =
    List.concat_map
      (fun (n, s, a, b) ->
         let nrm = scale s ax.(n) in
         let base = add centre (scale (s *. ext.(n)) ax.(n)) in
         List.map
           (fun (sa, sb) ->
              (add base
                 (add (scale (sa *. ext.(a)) ax.(a))
                    (scale (sb *. ext.(b)) ax.(b))),
               nrm))
           [ (-1., -1.); (1., -1.); (1., 1.); (-1., 1.) ])
      specs in
  let tris =
    List.concat_map
      (fun f -> let b = 4 * f in [ (b, b + 1, b + 2); (b, b + 2, b + 3) ])
      [ 0; 1; 2; 3; 4; 5 ] in
  Glb.write path verts tris

(* Axis-aligned box shorthand (scene z-up). *)
let box path (cx, cy, cz) (sx, sy, sz) =
  write_obox path (cx, cy, cz)
    [ (1., 0., 0.); (0., 1., 0.); (0., 0., 1.) ]
    (sx /. 2., sy /. 2., sz /. 2.)

(* Box pitched about scene Y by [deg] (fox head/tail/ears). *)
let pitched_box path centre (sx, sy, sz) deg =
  let th = deg *. acos (-1.) /. 180. in
  let c = cos th and s = sin th in
  write_obox path centre
    [ (c, 0., -.s); (0., 1., 0.); (s, 0., c) ]
    (sx /. 2., sy /. 2., sz /. 2.)

(* Ground disc: cylinder axis z, flat top/bottom, radial side
   normals; upstream Circle r=200 gets 0.04 thickness so bob
   sees a closed solid (orthographic precedent). *)
let write_disc path (cx, cy, cz) r h segs =
  let pi = acos (-1.) in
  let ring z =
    List.init segs (fun i ->
      let th = 2. *. pi *. float_of_int i /. float_of_int segs in
      (cx +. r *. cos th, cy +. r *. sin th, z, cos th, sin th)) in
  let top = ring (cz +. h /. 2.) and bot = ring (cz -. h /. 2.) in
  let side_v =
    List.concat_map
      (fun (x, y, z, nx, ny) -> [ ((x, y, z), (nx, ny, 0.)) ])
      (top @ bot) in
  let cap_v z nz ring_pts =
    ((cx, cy, z), (0., 0., nz))
    :: List.map (fun (x, y, _, _, _) -> ((x, y, z), (0., 0., nz))) ring_pts in
  let verts =
    side_v @ cap_v (cz +. h /. 2.) 1. top @ cap_v (cz -. h /. 2.) (-1.) bot in
  let side_tris =
    List.concat_map
      (fun i ->
         let j = (i + 1) mod segs in
         [ (i, segs + i, segs + j); (i, segs + j, j) ])
      (List.init segs Fun.id) in
  let top_base = 2 * segs and bot_base = 2 * segs + 1 + segs in
  let cap_tris base flip =
    List.init segs (fun i ->
      let j = (i + 1) mod segs in
      if flip then (base, base + 1 + j, base + 1 + i)
      else (base, base + 1 + i, base + 1 + j)) in
  Glb.write path verts
    (side_tris @ cap_tris top_base false @ cap_tris bot_base true)

(* Backdrop sphere (pbr sphere helper, bloom backdrop idea):
   encloses the scene; bob's bright default world otherwise
   washes the mirror reflection out (verified by probe). *)
let write_sphere path (cx, cy, cz) r segs rings =
  let pi = acos (-1.) in
  let verts = ref [] in
  for j = 0 to rings do
    let phi = pi *. float_of_int j /. float_of_int rings in
    for i = 0 to segs - 1 do
      let th = 2. *. pi *. float_of_int i /. float_of_int segs in
      let nx = sin phi *. cos th and ny = sin phi *. sin th
      and nz = cos phi in
      verts :=
        ((cx +. r *. nx, cy +. r *. ny, cz +. r *. nz), (nx, ny, nz))
        :: !verts
    done
  done;
  let idx i j = (j * segs) + (i mod segs) in
  let faces = ref [] in
  for j = 0 to rings - 1 do
    for i = 0 to segs - 1 do
      let a = idx i j and b = idx i (j + 1) in
      let c = idx (i + 1) (j + 1) and d = idx (i + 1) j in
      faces := (a, b, c) :: (a, c, d) :: !faces
    done
  done;
  Glb.write path (List.rev !verts) !faces

let header = {|
# Bevy examples/3d/mirror.rs semantic copy (MIT/Apache-2.0
# bevy), scaled 1/50: mirror plane 300x150 at bevy (-25,75,0)
# rot_x(-90) facing the camera, green Circle r=200 ground,
# animated Fox.glb at (-50,0,-100), directional light 5000 lux
# from (-85,16,-200)->(-50,0,100), camera orbit start
# normalize(-2,1,-2)*500 -> target (-25,20,0) fov 45.
# Bevy Y-up -> bob Z-up: (x,y,z)->(x,-z,y); orbit-start camera
# maps to (-6.67,6.67,3.33)->(-0.5,0,0.4).
# Approximations / blocked (project form = preset+colour):
# - MIRROR MECHANISM: upstream second reflected camera +
#   render-target texture + screen-space ExtendedMaterial
#   shader is BLOCKED (no such surface in bob project form),
#   and bob metal presets give no sharp planar reflection of
#   diffuse geometry (probe: chrome env/lights only,
#   aluminum/steel faint blur). Mirror image = mirrored fox
#   geometry (refl_* parts) behind a bob glass plane: the
#   mirror world upstream renders, as real geometry. Same
#   image, different mechanism; no near-clip/culling issues.
# - Fox.glb animated glTF: blocked (asset/scene/animation);
#   low-poly box fox stand-in at the upstream spot, static.
# - mouse orbit + MoveCamera/MoveMirror UI: static project,
#   camera orbited to the right-front so fox and mirror image
#   separate (at exact start the reflection hides behind the
#   fox); UI excluded per AGENTS.md.
# - clear colour: dark backdrop sphere (bob bright world
#   washes the reflection out, probe-verified); directional
#   5000 lux -> two area panels (sun would be shadowed by
#   the backdrop sphere).
# Regenerate: (cd examples/mirror && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/mirror/mirror.humanoc \
#     --out build/examples/mirror --fast --size 854x480 \
#     --frames 150 --fps 30 --render mirror.gif
schema=humanoc-project/1
character_id=16
topology=bevy-mirror/1
params_hash=mirror
rig=none
camera=3.8,7.8,3.0:-0.5,0,0.4:45
light=area:5,7,4:-0.5,0,0.5:1,0.98,0.94:800:8,4
light=area:-3,3,8:-0.5,0,0:0.94,0.96,1:800:10,6
part=mirror_plane:mirror_plane.glb:glass:0.96,0.97,0.98
part=ground:ground.glb:matte:0,0.36,0
part=backdrop:backdrop.glb:matte:0.2,0.27,0.4
|}

(* Fox stand-in parts: (name, (preset, colour), centre, size,
   pitch deg about Y). Fox faces -x, feet on z=0 at the
   upstream spot scene (-1,2,0). Written twice: the fox itself
   and its mirror image across the mirror plane y=0 (centre y
   negated; pitch in the XZ plane is unchanged by that
   reflection), seen through the glass mirror plane. *)
let fox_parts =
  let orange = ("matte", "0.85,0.42,0.12") in
  let white = ("matte", "0.95,0.93,0.9") in
  let dark = ("matte", "0.16,0.13,0.11") in
  [ ("fox_body", orange, (-0.95, 2., 0.66), (1.15, 0.44, 0.52), 0.);
    ("fox_chest", white, (-1.52, 2., 0.6), (0.28, 0.4, 0.55), 0.);
    ("fox_head", orange, (-1.78, 2., 0.92), (0.42, 0.36, 0.38), 12.);
    ("fox_snout", white, (-2.08, 2., 0.82), (0.3, 0.2, 0.2), 12.);
    ("fox_nose", dark, (-2.24, 2., 0.86), (0.07, 0.1, 0.09), 0.);
    ("fox_ear_l", orange, (-1.68, 1.88, 1.24), (0.1, 0.07, 0.3), -14.);
    ("fox_ear_r", orange, (-1.68, 2.12, 1.24), (0.1, 0.07, 0.3), -14.);
    ("fox_leg_fl", dark, (-1.42, 1.86, 0.22), (0.13, 0.13, 0.44), 0.);
    ("fox_leg_fr", dark, (-1.42, 2.14, 0.22), (0.13, 0.13, 0.44), 0.);
    ("fox_leg_bl", dark, (-0.5, 1.86, 0.22), (0.15, 0.14, 0.44), 0.);
    ("fox_leg_br", dark, (-0.5, 2.14, 0.22), (0.15, 0.14, 0.44), 0.);
    ("fox_tail", orange, (-0.18, 2., 0.78), (0.62, 0.26, 0.3), -32.);
    ("fox_tail_tip", white, (0.14, 2., 0.98), (0.26, 0.22, 0.24), -32.) ]

let () =
  box "mirror_plane.glb" (-0.5, 0., 1.5) (6., 0.06, 3.);
  write_disc "ground.glb" (-0.5, 0., -0.02) 4. 0.04 48;
  write_sphere "backdrop.glb" (-0.5, 0., 0.) 14. 24 16;
  let oc = open_out "mirror.humanoc" in
  output_string oc (String.sub header 1 (String.length header - 1));
  List.iter
    (fun (prefix, y_sign) ->
       List.iter
         (fun (name, (preset, colour), (cx, cy, cz), size, pitch) ->
            let name = prefix ^ name in
            pitched_box (name ^ ".glb") (cx, y_sign *. cy, cz) size pitch;
            Printf.fprintf oc "part=%s:%s.glb:%s:%s\n"
              name name preset colour)
         fox_parts)
    [ ("", 1.); ("refl_", -1.) ];
  close_out oc;
  Printf.printf "mirror: %d glb parts written\n"
    (3 + (2 * List.length fox_parts))
