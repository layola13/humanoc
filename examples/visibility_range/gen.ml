(* Generator for examples/visibility_range: Bevy
   examples/3d/visibility_range.rs semantic copy
   (MIT/Apache-2.0 bevy). Upstream HLOD demo: 50x50
   plane srgb(0.1,0.2,0.1); FlightHelmet (high-poly) and
   FlightHelmetLowPoly glTF scenes both at the origin
   with VisibilityRange high start 0..0 end 3..4, low
   start 3..4 end 8..9 (use_aabb=false), cross-fading by
   camera distance; keys 1/2/3 force both/high-only/
   low-only, WASD/wheel zoom+pan (min distance 0.5),
   Space toggles Depth+Normal prepass, optional
   --no-cpu-culling (NoCpuCulling). DirectionalLight
   FULL_DAYLIGHT shadows, cascade max 30; camera
   (0.7,0.7,1)->(0,0.3,0), pisa env light 150.
   Bevy Y-up (x,y,z) -> humanoc Z-up (x,-z,y).
   Baked state: default camera distance ~1.28 < 3, so
   upstream shows ONLY the high-poly helmet and the
   low-poly one is range-hidden; this static project
   therefore contains the high-poly proxy and omits the
   low-poly model, which is the correct default frame.
   PIPELINE BLOCKED, not faked: bob project form has no
   VisibilityRange/HLOD cross-fade, camera-distance
   switching, CPU/GPU culling mode, or prepass toggle,
   and no interactive camera -- zooming out past 3..4
   (low-poly) or 8..9 (culled) cannot happen here.
   Approximations: FlightHelmet glTF + pisa env maps
   not copied (detailed proxy dome/visor/pods/ridge/
   stripe/base parts, area fill); bob default world
   approximates default clear colour; help text UI
   excluded.
   Run: (cd examples/visibility_range && ocaml gen.ml)
   Parts are GLB via tools/glb.ml (AGENTS.md default). *)
#use "../../tools/glb.ml";;

let pi = acos (-1.)
type vec = float * float * float
let sub (a, b, c) (d, e, f) : vec = (a -. d, b -. e, c -. f)
let cross (a, b, c) (d, e, f) : vec =
  ((b *. f) -. (c *. e), (c *. d) -. (a *. f), (a *. e) -. (b *. d))

type mesh = { mutable verts : vec list; mutable faces : (int * int * int) list }
let new_mesh () = { verts = []; faces = [] }
let add_solid m (verts, faces) =
  let base = List.length m.verts in
  m.verts <- m.verts @ verts;
  m.faces <-
    m.faces @ List.map (fun (a, b, c) -> (a + base, b + base, c + base)) faces

let box (cx, cy, cz) (sx, sy, sz) =
  let x0 = cx -. sx /. 2. and x1 = cx +. sx /. 2. in
  let y0 = cy -. sy /. 2. and y1 = cy +. sy /. 2. in
  let z0 = cz -. sz /. 2. and z1 = cz +. sz /. 2. in
  ( [ (x0, y0, z0); (x1, y0, z0); (x1, y1, z0); (x0, y1, z0);
      (x0, y0, z1); (x1, y0, z1); (x1, y1, z1); (x0, y1, z1) ],
    [ (0, 2, 1); (0, 3, 2); (4, 5, 6); (4, 6, 7); (0, 1, 5); (0, 5, 4);
      (2, 3, 7); (2, 7, 6); (0, 4, 7); (0, 7, 3); (1, 2, 6); (1, 6, 5) ] )

let ellipsoid (cx, cy, cz) (rx, ry, rz) segs rings =
  let verts = ref [] in
  for j = 0 to rings do
    let phi = pi *. float_of_int j /. float_of_int rings in
    for i = 0 to segs - 1 do
      let th = 2. *. pi *. float_of_int i /. float_of_int segs in
      verts :=
        ( cx +. (rx *. sin phi *. cos th),
          cy +. (ry *. sin phi *. sin th),
          cz +. (rz *. cos phi) )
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
  (List.rev !verts, List.rev !faces)

let write_mesh path m =
  let verts = Array.of_list m.verts in
  let nv = Array.length verts in
  let normals = Array.make nv (0., 0., 0.) in
  List.iter
    (fun (a, b, c) ->
      let n = cross (sub verts.(b) verts.(a)) (sub verts.(c) verts.(a)) in
      List.iter
        (fun i ->
          let x, y, z = normals.(i) in
          let nx, ny, nz = n in
          normals.(i) <- (x +. nx, y +. ny, z +. nz))
        [ a; b; c ])
    m.faces;
  let vertices =
    Array.to_list
      (Array.mapi
         (fun i p ->
           let x, y, z = normals.(i) in
           let l = sqrt ((x *. x) +. (y *. y) +. (z *. z)) in
           let l = if l < 1e-12 then 1. else l in
           (p, (x /. l, y /. l, z /. l)))
         verts)
  in
  Glb.write path vertices m.faces

let header = {|
# Bevy examples/3d/visibility_range.rs semantic copy
# (MIT/Apache-2.0 bevy): 50x50 plane srgb(0.1,0.2,0.1);
# FlightHelmet high-poly VisibilityRange start 0..0
# end 3..4 and FlightHelmetLowPoly start 3..4 end 8..9,
# both at origin, cross-fade by camera distance; keys
# 1/2/3 both/high/low, WASD+wheel zoom/pan, Space
# Depth+Normal prepass, --no-cpu-culling option;
# DirectionalLight FULL_DAYLIGHT shadows, camera bevy
# (0.7,0.7,1)->(0,0.3,0) fov 45, pisa env light 150.
# Bevy Y-up -> humanoc Z-up (x,-z,y); gen.ml bakes parts.
# Baked state: default camera distance ~1.28 < 3, so
# upstream shows only high-poly; low-poly is range-
# hidden and omitted here -- the correct default frame.
# PIPELINE BLOCKED: no VisibilityRange/HLOD cross-fade,
# distance switching, CPU/GPU culling mode, prepass
# toggle or interactive camera in bob project form;
# zoom past 3..4 / 8..9 cannot occur. Not HLOD execution.
# Approximations: helmet glTF + pisa env maps not
# copied (proxy dome/visor/pods/ridge/stripe/base, area
# fill); bob default world ~ default clear colour
# (backdrop sphere shadowed sun, removed); UI excluded.
# Regenerate: (cd examples/visibility_range && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/visibility_range/visibility_range.humanoc \
#     --out build/examples/visibility_range --fast --size 854x480 \
#     --frames 150 --fps 30 --render visibility_range.gif
schema=humanoc-project/1
character_id=19
topology=bevy-visibility-range/1
params_hash=visibility_range
rig=none
camera=0.7,-1,0.7:0,0,0.3:45
light=sun:-0.45,0.45,-0.77:1,0.98,0.94:3.2
light=area:0.7,-2.2,1.6:0,0,0.3:0.9,0.95,1:6:3,2
|}

let () =
  let dir = Filename.dirname Sys.argv.(0) in
  let parts = ref [] in
  let emit name preset colour solid =
    let m = new_mesh () in
    add_solid m solid;
    write_mesh (dir ^ "/" ^ name ^ ".glb") m;
    parts := Printf.sprintf "part=%s:%s.glb:%s:%s\n" name name preset colour
             :: !parts
  in
  emit "plane" "matte" "0.1,0.2,0.1" (box (0., 0., -0.025) (50., 50., 0.05));
  (* high-poly helmet proxy (visible at default distance) *)
  emit "helmet_dome" "plastic" "0.85,0.86,0.88"
    (ellipsoid (0., 0., 0.32) (0.27, 0.29, 0.32) 48 34);
  emit "helmet_visor" "plastic" "0.08,0.1,0.14"
    (box (0., -0.24, 0.36) (0.36, 0.14, 0.24));
  emit "helmet_pod_l" "matte" "0.55,0.56,0.58"
    (box (-0.3, 0., 0.3) (0.12, 0.3, 0.3));
  emit "helmet_pod_r" "matte" "0.55,0.56,0.58"
    (box (0.3, 0., 0.3) (0.12, 0.3, 0.3));
  emit "helmet_ridge" "matte" "0.65,0.66,0.68"
    (box (0., 0.02, 0.64) (0.14, 0.44, 0.1));
  emit "helmet_stripe" "plastic" "0.9,0.45,0.1"
    (box (0., -0.24, 0.52) (0.38, 0.08, 0.07));
  emit "helmet_base" "matte" "0.45,0.46,0.48"
    (box (0., 0., 0.07) (0.42, 0.44, 0.14));
  let oc = open_out (dir ^ "/visibility_range.humanoc") in
  output_string oc (String.sub header 1 (String.length header - 1));
  List.iter (output_string oc) (List.rev !parts);
  close_out oc;
  Printf.printf "visibility_range: %d parts + .humanoc written\n"
    (List.length !parts)
