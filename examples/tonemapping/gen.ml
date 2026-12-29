(* Generator for examples/tonemapping: Bevy
   examples/3d/tonemapping.rs semantic copy (MIT/Apache-2.0
   bevy). Upstream compares 9 Tonemapping methods (keys 1-9:
   Linear, Reinhard, ReinhardLuminance, AcesFitted, AgX,
   SomewhatBoringDisplayTransform, TonyMcMapface, BlenderFilmic,
   KhronosPbrNeutral) with per-method ColorGrading (exposure /
   gamma / saturation / post-saturation, arrow keys; Enter =
   basic-scene recommendation, Space = reset) across 3 scenes
   (Q/W/E): (1) TonemappingTest + FlightHelmet glTF models,
   DirectionalLight illuminance 15000 with cascade shadows,
   DistanceFog srgb(43,44,47) linear 1..8, pisa EnvironmentMap
   intensity 2000, HDR camera at Bevy (0.7,0.7,1) looking at
   (0,0.3,0); (2) a custom-shader colour-gradient quad
   (tonemapping_test_patterns.wesl); (3) a drag-and-drop HDR/EXR
   image viewer. UI text shows the current settings.
   Bob/project form (rig=none + GLB parts) has one fixed
   display transform and no HDR pipeline, custom shader, glTF
   textures, fog or input, so all 9 methods are shown side by
   side as columns of patches whose colours are the method's
   curve applied to known HDR inputs (grey ramp + saturated
   colours), with the example's own per-method recommended
   exposure applied. Curves: Linear/Reinhard/ReinhardLuminance/
   KhronosPbrNeutral implemented from their definitions, ACES
   via the Narkowicz fitted approximation, AgX / SomewhatBoring
   / TonyMcMapface / BlenderFilmic as documented sigmoid
   approximations (AgX also desaturates highlights, its
   signature behaviour). Scene 1 is proxied by a helmet-like
   form + material spheres in front of the board; scene 2's
   gradient is the ramp itself; scene 3 blocked.
   Parts are GLB (AGENTS.md default), written via tools/glb.ml;
   run with cwd = this directory:
   (cd examples/tonemapping && ocaml gen.ml) *)
#use "../../tools/glb.ml";;

let pi = acos (-1.)
let dir = Filename.dirname Sys.argv.(0)

(* Flat-shaded GLB from 1-based polygon faces: fan-triangulated
   with duplicated vertices carrying the face normal, same
   verts/winding as the old OBJ parts. Scene Z-up coordinates
   (glb.ml converts to glTF Y-up). *)
type vec = float * float * float

let sub (a, b, c) (d, e, f) : vec = (a -. d, b -. e, c -. f)

let cross (a, b, c) (d, e, f) : vec =
  ((b *. f) -. (c *. e), (c *. d) -. (a *. f), (a *. e) -. (b *. d))

let write_mesh name verts faces =
  let va = Array.of_list verts in
  let out = ref [] and tris = ref [] and next = ref 0 in
  List.iter
    (fun face ->
      match face with
      | a :: rest ->
          let rec fan = function
            | b :: c :: tl ->
                let pa = va.(a - 1) and pb = va.(b - 1) in
                let pc = va.(c - 1) in
                let nx, ny, nz = cross (sub pb pa) (sub pc pa) in
                let l = sqrt ((nx *. nx) +. (ny *. ny) +. (nz *. nz)) in
                let l = if l < 1e-12 then 1. else l in
                let n = (nx /. l, ny /. l, nz /. l) in
                List.iter (fun p -> out := (p, n) :: !out) [ pa; pb; pc ];
                tris := (!next, !next + 1, !next + 2) :: !tris;
                next := !next + 3;
                fan (c :: tl)
            | _ -> ()
          in
          fan rest
      | [] -> failwith ("tonemapping gen: empty face in " ^ name))
    faces;
  Glb.write (dir ^ "/" ^ name) (List.rev !out) (List.rev !tris)

let box name cx cy cz sx sy sz =
  let x0 = cx -. sx /. 2. and x1 = cx +. sx /. 2. in
  let y0 = cy -. sy /. 2. and y1 = cy +. sy /. 2. in
  let z0 = cz -. sz /. 2. and z1 = cz +. sz /. 2. in
  write_mesh name
    [ (x0, y0, z0); (x1, y0, z0); (x1, y1, z0); (x0, y1, z0);
      (x0, y0, z1); (x1, y0, z1); (x1, y1, z1); (x0, y1, z1) ]
    [ [ 5; 6; 7; 8 ]; [ 2; 1; 4; 3 ]; [ 1; 2; 6; 5 ];
      [ 3; 4; 8; 7 ]; [ 2; 3; 7; 6 ]; [ 4; 1; 5; 8 ] ]

let ellipsoid name cx cy cz rx ry rz =
  let segs = 28 and rings = 18 in
  let verts = ref [] in
  for j = 0 to rings do
    let phi = pi *. float_of_int j /. float_of_int rings in
    for i = 0 to segs do
      let th = 2. *. pi *. float_of_int i /. float_of_int segs in
      let nx = sin phi *. cos th and ny = sin phi *. sin th in
      let nz = cos phi in
      verts :=
        ( (cx +. rx *. nx, cy +. ry *. ny, cz +. rz *. nz),
          (nx, ny, nz) )
        :: !verts
    done
  done;
  let idx i j = (j * (segs + 1)) + i in
  let tris = ref [] in
  for j = 0 to rings - 1 do
    for i = 0 to segs - 1 do
      let a = idx i j and b = idx i (j + 1) in
      let c = idx (i + 1) (j + 1) and d = idx (i + 1) j in
      tris := (a, c, d) :: (a, b, c) :: !tris
    done
  done;
  Glb.write (dir ^ "/" ^ name) (List.rev !verts) (List.rev !tris)

(* ---- tonemapping curves: HDR (r,g,b) -> display (r,g,b) ---- *)

let clamp01 x = max 0. (min 1. x)
let lum (r, g, b) = (0.2126 *. r) +. (0.7152 *. g) +. (0.0722 *. b)
let map3 f (r, g, b) = (clamp01 (f r), clamp01 (f g), clamp01 (f b))

let sigmoid slope mid x =
  if x <= 0. then 0.
  else 1. /. (1. +. exp (-.slope *. (log (x /. mid) /. log 2.)))

let khronos (r, g, b) =
  (* Khronos PBR Neutral, from its published definition *)
  let start = 0.8 -. 0.04 and desat = 0.15 in
  let peak = max r (max g b) in
  if peak < start then (clamp01 r, clamp01 g, clamp01 b)
  else
    let d = 1. -. start in
    let new_peak = 1. -. (d *. d /. (peak +. d -. start)) in
    let s = new_peak /. peak in
    let gmix = 1. -. (1. /. ((desat *. (peak -. new_peak)) +. 1.)) in
    let mix c =
      let c = c *. s in
      clamp01 (c +. ((new_peak -. c) *. gmix))
    in
    (mix r, mix g, mix b)

let desaturate amount c =
  let l = lum c in
  let (r, g, b) = c in
  ( clamp01 (r +. ((l -. r) *. amount)),
    clamp01 (g +. ((l -. g) *. amount)),
    clamp01 (b +. ((l -. b) *. amount)) )

(* method name, recommended exposure (basic_scene_recommendation
   in the upstream example), curve *)
let methods =
  [ ("linear", 0.0, fun c -> map3 (fun x -> x) c);
    ("reinhard", 0.5, fun c -> map3 (fun x -> x /. (1. +. x)) c);
    ( "reinhard_luminance", 0.5,
      fun c ->
        let l = lum c in
        if l <= 0. then (0., 0., 0.)
        else
          let s = (l /. (1. +. l)) /. l in
          let (r, g, b) = c in
          (clamp01 (r *. s), clamp01 (g *. s), clamp01 (b *. s)) );
    ( "aces_fitted", 0.35,
      fun c ->
        map3
          (fun x ->
            x *. ((2.51 *. x) +. 0.03)
            /. (x *. ((2.43 *. x) +. 0.59) +. 0.14))
          c );
    ( "agx", -0.2,
      fun c ->
        (* sigmoid approx + highlight desaturation; the example
           also recommends saturation 1.1 / post 1.1 for AgX,
           applied in [apply] below *)
        let out = map3 (sigmoid 0.9 0.18) c in
        desaturate (0.35 *. lum out) out );
    ( "somewhat_boring", 0.0,
      fun c -> map3 (fun x -> (x /. (1. +. x)) ** 0.85) c );
    ( "tony_mcmapface", 0.0,
      fun c ->
        let out = map3 (sigmoid 1.05 0.22) c in
        desaturate (0.15 *. lum out) out );
    ("blender_filmic", 0.0, fun c -> map3 (sigmoid 0.72 0.16) c);
    ("khronos_pbr_neutral", 0.0, khronos) ]

let apply (name, exposure, curve) (r, g, b) =
  let e = 2. ** exposure in
  let out = curve (r *. e, g *. e, b *. e) in
  if name = "agx" then desaturate (-0.1) out (* saturation 1.1 *)
  else out

(* HDR inputs: grey ramp (scene 2 gradient, discretised) then
   saturated colours, where methods visibly diverge *)
let grey_hdr =
  [ 10.; 5.6; 3.2; 1.8; 1.0; 0.6; 0.35; 0.2; 0.1; 0.05; 0.02 ]

let colour_hdr =
  [ (3.0, 0.15, 0.10); (0.15, 2.5, 0.20); (0.20, 0.40, 3.0);
    (3.0, 2.0, 0.20) ]

let () =
  let oc = open_out (dir ^ "/tonemapping.humanoc") in
  output_string oc
    "# Bevy examples/3d/tonemapping.rs semantic copy\n\
     # (MIT/Apache-2.0 bevy): compares 9 Tonemapping methods\n\
     # (keys 1-9) + per-method ColorGrading across 3 scenes\n\
     # (Q/W/E): (1) TonemappingTest + FlightHelmet glTF,\n\
     # DirectionalLight 15000 cascade shadows, DistanceFog\n\
     # srgb(43,44,47) 1..8, pisa EnvironmentMapLight 2000, HDR\n\
     # camera bevy (0.7,0.7,1)->(0,0.3,0); (2) custom-shader\n\
     # colour-gradient quad; (3) drag-drop HDR/EXR viewer.\n\
     # Approximations / blocked (rig=none + GLB project form:\n\
     # one fixed display transform, no HDR pipeline / custom\n\
     # shader / glTF texture / fog / input / UI):\n\
     # - all 9 methods shown at once as columns (key toggle\n\
     #   blocked), left->right = keys 1..9: Linear, Reinhard,\n\
     #   ReinhardLuminance, AcesFitted, AgX,\n\
     #   SomewhatBoringDisplayTransform, TonyMcMapface,\n\
     #   BlenderFilmic, KhronosPbrNeutral. Patch colour = curve\n\
     #   applied to known HDR input (11-step grey ramp 10..0.02\n\
     #   over 4 saturated colours), with the example's own\n\
     #   recommended exposure per method (Reinhard +0.5, ACES\n\
     #   +0.35, AgX -0.2 & saturation 1.1). Linear/Reinhard/\n\
     #   ReinhardLuminance/Khronos exact definitions, ACES\n\
     #   Narkowicz fit, AgX/SomewhatBoring/Tony/BlenderFilmic\n\
     #   sigmoid approximations (see gen.ml); bob then applies\n\
     #   its own fixed transform on top -- comparison is of\n\
     #   relative curve shape, not a bit-exact HDR pipeline.\n\
     # - scene 1 models -> helmet-like form + material spheres\n\
     #   proxy (glTF + textures blocked); env map -> frontal\n\
     #   area light; fog -> board colour srgb(43,44,47), fog\n\
     #   falloff blocked; cascade shadows -> bob soft shadows.\n\
     # - scene 2 gradient shader -> the grey/colour ramp;\n\
     #   scene 3 HDR viewer + drag-drop + UI text blocked.\n\
     # - camera reframed to fit all 9 columns (upstream is a\n\
     #   close-up); colour-grading arrow keys blocked, fixed\n\
     #   at the basic-scene recommendation.\n\
     # Regenerate: (cd examples/tonemapping && ocaml gen.ml)\n\
     # Run (480p, 5 s video):\n\
     #   ocaml tools/humanoc.ml render --project examples/tonemapping/tonemapping.humanoc \\\n\
     #     --out build/examples/tonemapping --fast --size 854x480 \\\n\
     #     --frames 150 --fps 30 --render tonemapping.gif\n\
     schema=humanoc-project/1\n\
     character_id=8\n\
     topology=bevy-tonemapping/1\n\
     params_hash=tonemapping\n\
     rig=none\n\
     camera=0,-12.5,2.8:0,0,2.7:32\n\
     light=sun:-0.45,0.45,-0.77:1,1,1:1.1\n\
     light=area:0,-9,6:0,0,2.5:1,0.98,0.94:700:13,7\n";
  let part name file preset (r, g, b) =
    Printf.fprintf oc "part=%s:%s:%s:%.3f,%.3f,%.3f\n" name file
      preset r g b
  in
  (* board in the fog colour + ground *)
  box "board.glb" 0. 1.2 2.85 10.4 0.4 5.7;
  part "board" "board.glb" "matte" (0.169, 0.173, 0.184);
  box "ground.glb" 0. (-1.) (-0.15) 12. 8. 0.3;
  part "ground" "ground.glb" "matte" (0.25, 0.25, 0.27);
  (* 9 method columns x (11 grey + 4 colour) patches *)
  let rows =
    List.map (fun v -> (v, v, v)) grey_hdr @ colour_hdr
  in
  List.iteri
    (fun col method_ ->
      let (name, _, _) = method_ in
      let cx = float_of_int (col - 4) *. 1.05 in
      List.iteri
        (fun row hdr ->
          let cz = 5.05 -. (float_of_int row *. 0.30) in
          let file =
            Printf.sprintf "patch_c%d_r%02d.glb" col row
          in
          box file cx 0.92 cz 0.88 0.12 0.26;
          part
            (Printf.sprintf "m%d_%s_r%02d" (col + 1) name row)
            file "matte" (apply method_ hdr))
        rows)
    methods;
  (* scene-1 proxy: helmet-like form, right foreground *)
  ellipsoid "helmet_shell.glb" 3.3 (-2.4) 0.62 0.55 0.55 0.62;
  part "helmet_shell" "helmet_shell.glb" "plastic"
    (0.82, 0.83, 0.85);
  ellipsoid "helmet_visor.glb" 3.3 (-2.80) 0.78 0.44 0.20 0.26;
  part "helmet_visor" "helmet_visor.glb" "chrome"
    (0.16, 0.20, 0.26);
  box "helmet_stand.glb" 3.3 (-2.4) 0.08 0.5 0.5 0.16;
  part "helmet_stand" "helmet_stand.glb" "matte" (0.3, 0.3, 0.32);
  (* material spheres, left foreground (test-pattern proxy) *)
  List.iteri
    (fun i (cx, preset, colour) ->
      let file = Printf.sprintf "ball_%d.glb" i in
      ellipsoid file cx (-2.4) 0.34 0.34 0.34 0.34;
      part (Printf.sprintf "ball_%d" i) file preset colour)
    [ (-4.3, "chrome", (0.95, 0.95, 0.97));
      (-3.5, "gold", (1.0, 0.78, 0.35));
      (-2.7, "matte", (0.85, 0.18, 0.14));
      (-1.9, "plastic", (0.15, 0.35, 0.9)) ];
  close_out oc;
  Printf.printf "tonemapping: %d parts + tonemapping.humanoc written\n"
    (2 + (9 * 15) + 3 + 4)
