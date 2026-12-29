(* Generator for examples/color_grading: Bevy examples/3d/
   color_grading.rs semantic copy (MIT/Apache-2.0 bevy).
   Upstream: Hdr camera (0.7,0.7,1)->(0,0.3,0) with a
   ColorGrading component edited live from a Feathers UI --
   global exposure / temperature / tint / hue plus per-section
   (highlights / midtones / shadows) saturation / contrast /
   gamma / gain / lift, all defaulting to identity. Scene:
   TonemappingTest glTF + FlightHelmet glTF at (0.5,0,-0.5)
   rotated -0.15pi, DirectionalLight 15000 cascade shadows,
   DistanceFog srgb_u8(43,44,47) linear 1..8, pisa
   EnvironmentMapLight intensity 2000.
   Blocked / approximated (static rig=none project, preset+
   colour only, no HDR post pipeline / UI / glTF textures):
   - ColorGrading post pass + number-input UI: no project
     form. The grading maths is instead baked into a colour
     chart (gen.ml applies exposure, temperature/tint gains,
     hue rotation, saturation, contrast, gamma and
     luminance-weighted lift/gain to known inputs): 4 columns
     = Default (upstream identity) / Warm exposure / Cool
     shadow-lift / Vivid, over a 5-step grey ramp + 5
     saturated patches. bob then applies its own fixed
     display transform, so this compares relative grading
     effect, not a bit-exact HDR pipeline; per-section
     weights are simplified to shadow/mid/high luminance
     ramps (documented in grade below).
   - TonemappingTest + FlightHelmet glTF/textures: blocked;
     helmet-like shell/visor/stand proxy + material spheres.
   - DistanceFog: board in fog colour, falloff blocked;
     pisa env map: frontal area light; cascade shadows:
     bob soft shadows; camera reframed to fit chart+scene.
   Run: (cd examples/color_grading && ocaml gen.ml)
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

let sphere (cx, cy, cz) r segs rings =
  let verts = ref [] in
  for j = 0 to rings do
    let phi = pi *. float_of_int j /. float_of_int rings in
    for i = 0 to segs - 1 do
      let th = 2. *. pi *. float_of_int i /. float_of_int segs in
      verts :=
        ( cx +. (r *. sin phi *. cos th),
          cy +. (r *. sin phi *. sin th),
          cz +. (r *. cos phi) )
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

(* Ellipsoid via scaled sphere vertices (helmet shell). *)
let ellipsoid (cx, cy, cz) (rx, ry, rz) segs rings =
  let verts, faces = sphere (0., 0., 0.) 1. segs rings in
  ( List.map (fun (x, y, z) -> (cx +. (rx *. x), cy +. (ry *. y), cz +. (rz *. z))) verts,
    faces )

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

(* --- Simplified ColorGrading maths, baked into patch colours.
   Order: exposure (stops) -> temperature/tint channel gains
   -> hue rotation (YIQ-style matrix) -> saturation ->
   contrast around 0.5 -> gamma -> lift (shadow-weighted)
   and gain (highlight-weighted). Section weighting by
   luminance ramps is a simplification of bevy's
   highlights/midtones/shadows sections. --- *)
type grading = {
  exposure : float; (* stops *)
  temperature : float; (* -1 cool .. +1 warm *)
  tint : float; (* green gain offset *)
  hue_deg : float;
  saturation : float;
  contrast : float;
  gamma : float;
  lift : float;
  gain : float;
}

let clamp01 v = max 0. (min 1. v)

let grade g (r, gr, b) =
  let e = 2. ** g.exposure in
  let r = r *. e *. (1. +. (0.14 *. g.temperature)) in
  let gr = gr *. e *. (1. +. g.tint) in
  let b = b *. e *. (1. -. (0.14 *. g.temperature)) in
  let th = g.hue_deg *. pi /. 180. in
  let c = cos th and s = sin th in
  (* hue rotation matrix (luminance-preserving approximation) *)
  let r' =
    (r *. (0.299 +. (0.701 *. c) +. (0.168 *. s)))
    +. (gr *. (0.587 -. (0.587 *. c) +. (0.330 *. s)))
    +. (b *. (0.114 -. (0.114 *. c) -. (0.500 *. s)))
  in
  let g' =
    (r *. (0.299 -. (0.299 *. c) -. (0.328 *. s)))
    +. (gr *. (0.587 +. (0.413 *. c) +. (0.035 *. s)))
    +. (b *. (0.114 -. (0.114 *. c) +. (0.292 *. s)))
  in
  let b' =
    (r *. (0.299 -. (0.300 *. c) +. (1.250 *. s)))
    +. (gr *. (0.587 -. (0.588 *. c) -. (1.050 *. s)))
    +. (b *. (0.114 +. (0.886 *. c) -. (0.203 *. s)))
  in
  let lum = (0.2126 *. r') +. (0.7152 *. g') +. (0.0722 *. b') in
  let sat v = lum +. ((v -. lum) *. g.saturation) in
  let con v = ((v -. 0.5) *. g.contrast) +. 0.5 in
  let gam v = (max 0. v) ** (1. /. g.gamma) in
  let shadow_w = clamp01 (1. -. (lum *. 2.)) in
  let high_w = clamp01 ((lum -. 0.5) *. 2.) in
  let finish v =
    clamp01 ((gam (con (sat v)) *. (1. +. ((g.gain -. 1.) *. high_w)))
             +. (g.lift *. shadow_w))
  in
  (finish r', finish g', finish b')

let identity =
  { exposure = 0.; temperature = 0.; tint = 0.; hue_deg = 0.;
    saturation = 1.; contrast = 1.; gamma = 1.; lift = 0.; gain = 1. }

let variants =
  [ ("default", identity, "0.75,0.75,0.78");
    ( "warm",
      { identity with exposure = 0.35; temperature = 0.8; tint = -0.03 },
      "1,0.62,0.30" );
    ( "cool_lift",
      { identity with
        temperature = -0.8; saturation = 0.85; lift = 0.14; gamma = 1.1 },
      "0.40,0.65,1" );
    ( "vivid",
      { identity with
        hue_deg = 12.; saturation = 1.4; contrast = 1.22; gain = 1.12 },
      "0.85,0.25,0.75" ) ]

let () =
  let dir = Filename.dirname Sys.argv.(0) in
  let write name m = write_mesh (dir ^ "/" ^ name) m in
  let one name solid =
    let m = new_mesh () in
    add_solid m solid;
    write name m
  in
  one "board.glb" (box (0., 0.6, 3.) (14., 0.2, 6.2));
  one "ground.glb" (box (0., -3., -0.05) (16., 8., 0.1));
  (* FlightHelmet proxy, right of centre above the chart *)
  one "helmet_shell.glb" (ellipsoid (3.6, 0., 4.15) (1.05, 1.15, 1.25) 48 32);
  one "helmet_visor.glb" (box (3.6, -1.02, 4.3) (1.35, 0.35, 0.62));
  one "helmet_stand.glb" (box (3.6, 0., 2.95) (0.28, 0.28, 0.5));
  (* TonemappingTest proxy: material spheres, left *)
  let balls =
    [ ("ball_chrome", -5.4, "chrome", "0.95,0.95,0.97");
      ("ball_gold", -3.9, "gold", "1,0.78,0.35");
      ("ball_red", -2.4, "plastic", "0.85,0.18,0.14");
      ("ball_blue", -0.9, "plastic", "0.15,0.35,0.9") ]
  in
  List.iter
    (fun (name, x, _, _) -> one (name ^ ".glb") (sphere (x, 0., 4.1) 0.62 44 30))
    balls;
  let parts = Buffer.create 8192 in
  let add_part name preset colour =
    Buffer.add_string parts
      (Printf.sprintf "part=%s:%s.glb:%s:%s\n" name name preset colour)
  in
  add_part "board" "matte" "0.169,0.173,0.184";
  add_part "ground" "matte" "0.25,0.25,0.27";
  add_part "helmet_shell" "plastic" "0.82,0.83,0.85";
  add_part "helmet_visor" "chrome" "0.16,0.20,0.26";
  add_part "helmet_stand" "matte" "0.30,0.30,0.32";
  List.iter (fun (name, _, preset, colour) -> add_part name preset colour) balls;
  (* grading chart: 4 variant columns x (grey ramp + colours) *)
  let greys = [ 0.03; 0.12; 0.30; 0.55; 0.88 ] in
  let colours =
    [ (0.85, 0.15, 0.10); (0.15, 0.80, 0.25); (0.15, 0.35, 0.95);
      (0.92, 0.72, 0.55); (0.98, 0.80, 0.15) ]
  in
  List.iteri
    (fun col (vname, g, accent) ->
      let cx = -4.95 +. (float_of_int col *. 3.3) in
      let bar = Printf.sprintf "bar_%s" vname in
      one (bar ^ ".glb") (box (cx, -0.15, 2.42) (2.9, 0.12, 0.20));
      add_part bar "matte" accent;
      let patch row i rgb =
        let name = Printf.sprintf "patch_%s_r%d_%d" vname row i in
        let x = cx -. 1.16 +. (float_of_int i *. 0.58) in
        let z = if row = 0 then 1.78 else 1.12 in
        one (name ^ ".glb") (box (x, -0.15, z) (0.5, 0.12, 0.56));
        let r, gr, b = grade g rgb in
        add_part name "matte" (Printf.sprintf "%.3f,%.3f,%.3f" r gr b)
      in
      List.iteri (fun i v -> patch 0 i (v, v, v)) greys;
      List.iteri (fun i rgb -> patch 1 i rgb) colours)
    variants;
  let oc = open_out (dir ^ "/color_grading.humanoc") in
  output_string oc
    "# Bevy examples/3d/color_grading.rs semantic copy\n\
     # (MIT/Apache-2.0 bevy): Hdr camera (0.7,0.7,1)->(0,0.3,0)\n\
     # with ColorGrading edited from Feathers UI -- global\n\
     # exposure/temperature/tint/hue + highlights/midtones/\n\
     # shadows saturation/contrast/gamma/gain/lift, default\n\
     # identity; TonemappingTest + FlightHelmet glTF,\n\
     # DirectionalLight 15000 cascade shadows, DistanceFog\n\
     # srgb_u8(43,44,47) 1..8, pisa EnvironmentMapLight 2000.\n\
     # Approximations / blocked (preset+colour project form):\n\
     # - ColorGrading HDR post pass + number-input UI: no\n\
     #   project form; grading maths baked into chart patch\n\
     #   colours in gen.ml (exposure, temp/tint, hue, saturation,\n\
     #   contrast, gamma, luminance-weighted lift/gain;\n\
     #   section weights simplified). Columns left->right:\n\
     #   Default identity / Warm exposure+temperature /\n\
     #   Cool shadow-lift / Vivid saturation+contrast+hue,\n\
     #   over grey ramp + saturated patches. bob applies its\n\
     #   own fixed transform on top: relative effect only.\n\
     # - glTF models/textures blocked: helmet proxy + material\n\
     #   spheres; fog -> board in fog colour, falloff blocked;\n\
     #   pisa env -> frontal area; camera reframed for chart.\n\
     # Regenerate: (cd examples/color_grading && ocaml gen.ml)\n\
     # Run (480p, 5 s video):\n\
     #   ocaml tools/humanoc.ml render --project examples/color_grading/color_grading.humanoc \\\n\
     #     --out build/examples/color_grading --fast --size 854x480 \\\n\
     #     --frames 150 --fps 30 --render color_grading.gif\n\
     schema=humanoc-project/1\n\
     character_id=13\n\
     topology=bevy-color-grading/1\n\
     params_hash=color_grading\n\
     rig=none\n\
     camera=0,-12,3.4:0,0,2.9:36\n\
     light=sun:-0.45,0.45,-0.77:1,1,1:2.2\n\
     light=area:0,-9,6.5:0,0,2.8:1,0.98,0.94:650:13,7\n";
  output_string oc (Buffer.contents parts);
  close_out oc;
  Printf.printf "color_grading: helmet/balls + 4-column grading chart written\n"
