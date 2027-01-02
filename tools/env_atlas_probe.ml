(* env_atlas_probe: true PlayCanvas envAtlas sampling A/B
   (line3, 2027-01-01). Reads the REAL prefiltered RGBP
   atlas assets from the refs clone
   (examples/assets/cubemaps/studio-env-atlas.png for
   welcome, car-showroom-env-atlas.png for car;
   TEXTURETYPE_RGBP, mipmaps=false upstream), decodes
   PNG -> raw RGBA8 with ffmpeg (labelled decode step,
   same precedent as the hdr pc-render extract; no
   Python/JS), and samples them with the exact upstream
   lit-chunk arithmetic mirrored in
   crates/hb_gpu/src/env_atlas.rt (decodeRGBP,
   mapRoughnessUv/mapShinyUv with the 512-fixed seam,
   toSphericalUv with the vec3(-1,1,1) flip, ambient
   rect, cubeMapProject BOX). This probe is the CPU
   quantification face; the GPU face is the pc-render
   sampler upload. bob traced stays sole acceptance
   truth: numbers here never enter preview/ledger/
   verify/similarity.

   A/B faces, all deterministic (fibonacci sphere dirs):
     welcome studio 512, skyboxIntensity 0.25, no box:
       intensity 0 / 0.25 / 1, gloss sweep, ambient
       up/front/down, and vs the cleared-neutral sampler
       compensation [0.9,0.86,0.8,1] pc-render used
       before the asset was fetched.
     car showroom 1024, skyboxIntensity 2.6 (=2*1.3),
       roomBox centre [0,2.5,0] half [9,2.5,11]:
       box vs no-box over in-room points, useSkybox
       false exact zero, gloss sweep.
   Checks gate the semantics (off exact zero, intensity
   linear, peak falls as gloss falls, box changes the
   sample off-centre, ambient up > down); the printed
   means/peaks are the quantified A/B evidence.

   Usage:
     ocaml tools/env_atlas_probe.ml [refs-playcanvas-dir]
   Default refs: ~/workspace/refs/playcanvas.
   Exit 0 ok, 1 check failure, 2 usage/decode failure. *)
#load "unix.cma";;

let failures = ref 0
let checks = ref 0
let check name cond =
  incr checks;
  if cond then Printf.printf "ok   %s\n%!" name
  else begin incr failures; Printf.printf "FAIL %s\n%!" name end

let pi = 3.141592653589793
let clamp v lo hi = max lo (min hi v)
let mix a b t = a +. (b -. a) *. t

type vec = float * float * float
let vnorm (x, y, z) : vec =
  let l = sqrt (x *. x +. y *. y +. z *. z) in
  (x /. l, y /. l, z /. l)
let lum (r, g, b) = 0.2126 *. r +. 0.7152 *. g +. 0.0722 *. b

(* ---------- atlas ---------- *)
type atlas = { size : int; rgba : bytes }

let decode_png ~refs ~name ~size =
  let src =
    Filename.concat refs
      ("examples/assets/cubemaps/" ^ name)
  in
  if not (Sys.file_exists src) then begin
    Printf.eprintf "env_atlas_probe: missing asset %s\n%!" src;
    exit 2
  end;
  let dir = "build/env-atlas" in
  (try Unix.mkdir "build" 0o755 with Unix.Unix_error _ -> ());
  (try Unix.mkdir dir 0o755 with Unix.Unix_error _ -> ());
  let raw = Filename.concat dir (name ^ ".rgba") in
  let cmd =
    Printf.sprintf
      "ffmpeg -v error -y -i %s -f rawvideo -pix_fmt rgba %s"
      (Filename.quote src) (Filename.quote raw)
  in
  if Sys.command cmd <> 0 then begin
    Printf.eprintf "env_atlas_probe: ffmpeg decode failed: %s\n%!"
      src;
    exit 2
  end;
  let ic = open_in_bin raw in
  let len = in_channel_length ic in
  let rgba = Bytes.create len in
  really_input ic rgba 0 len;
  close_in ic;
  if len <> size * size * 4 then begin
    Printf.eprintf
      "env_atlas_probe: %s decoded %d bytes, want %dx%d RGBA\n%!"
      name len size size;
    exit 2
  end;
  Printf.printf "asset %s %dx%d RGBP (%d bytes raw)\n%!"
    name size size len;
  { size; rgba }

let texel a x y =
  let i = (y * a.size + x) * 4 in
  let f k = float_of_int (Char.code (Bytes.get a.rgba (i + k)))
            /. 255.0 in
  (f 0, f 1, f 2, f 3)

(* Bilinear clamp-to-edge, flipY=false (row 0 = v 0);
   RGBP decode after the filter, as texture2D+chunk. *)
let sample_rgbp a (u, v) : vec =
  let s = float_of_int a.size in
  let fx = clamp (u *. s -. 0.5) 0.0 (s -. 1.0) in
  let fy = clamp (v *. s -. 0.5) 0.0 (s -. 1.0) in
  let x0 = int_of_float (floor fx) in
  let y0 = int_of_float (floor fy) in
  let x1 = min (x0 + 1) (a.size - 1) in
  let y1 = min (y0 + 1) (a.size - 1) in
  let tx = fx -. float_of_int x0 in
  let ty = fy -. float_of_int y0 in
  let mix4 (a0, a1, a2, a3) (b0, b1, b2, b3) t =
    (mix a0 b0 t, mix a1 b1 t, mix a2 b2 t, mix a3 b3 t)
  in
  let (r, g, b, al) =
    mix4
      (mix4 (texel a x0 y0) (texel a x1 y0) tx)
      (mix4 (texel a x0 y1) (texel a x1 y1) tx)
      ty
  in
  let sc = 8.0 -. 7.0 *. al in
  ((r *. sc) ** 2.0, (g *. sc) ** 2.0, (b *. sc) ** 2.0)

let seam = 1.0 /. 512.0
let map_uv (u, v) (x, y, w, h) =
  (mix (x +. seam) (x +. w -. seam) u,
   mix (y +. seam) (y +. h -. seam) v)
let map_roughness_uv uv level =
  let t = 1.0 /. (2.0 ** level) in
  map_uv uv (0.0, 1.0 -. t, t, t *. 0.5)
let map_shiny_uv uv level =
  let t = 1.0 /. (2.0 ** level) in
  map_uv uv (1.0 -. t, 1.0 -. t, t, t *. 0.5)

let to_spherical_uv (x, y, z) =
  let az = if x = 0.0 && z = 0.0 then 0.0 else atan2 x z in
  let el = asin (clamp y (-1.0) 1.0) in
  (az /. (2.0 *. pi) +. 0.5, 1.0 -. (el /. pi +. 0.5))

let box_project (dx, dy, dz) (wx, wy, wz) =
  (* car roomBox: centre [0,2.5,0], half [9,2.5,11] *)
  let axis d w lo hi =
    (* exact-axis guard: upstream GLSL divides by the
       zero component and NaNs there (measure-zero in
       shader); CPU face treats it as unconstrained *)
    if d = 0.0 then infinity
    else
      let rbmax = (hi -. w) /. d in
      let rbmin = (lo -. w) /. d in
      if d > 0.0 then rbmax else rbmin
  in
  let fa =
    min (axis dx wx (-9.0) 9.0)
      (min (axis dy wy 0.0 5.0) (axis dz wz (-11.0) 11.0))
  in
  vnorm (wx +. dx *. fa, wy +. dy *. fa -. 2.5,
         wz +. dz *. fa)

(* calcReflection (reflectionEnv, non-HQ), shiny_level 0
   stated (CPU face; shader derives it from dFdx/dFdy). *)
let reflection a dir ~gloss ~box =
  let (x, y, z) =
    match box with
    | Some world -> box_project dir world
    | None -> dir
  in
  let uv = to_spherical_uv (vnorm (-.x, y, z)) in
  let level = clamp (1.0 -. gloss) 0.0 1.0 *. 5.0 in
  let ilevel = floor level in
  let vmix (r0, g0, b0) (r1, g1, b1) t =
    (mix r0 r1 t, mix g0 g1 t, mix b0 b1 t)
  in
  let linear0 =
    if ilevel = 0.0 then sample_rgbp a (map_shiny_uv uv 0.0)
    else sample_rgbp a (map_roughness_uv uv ilevel)
  in
  let linear1 =
    sample_rgbp a (map_roughness_uv uv (ilevel +. 1.0))
  in
  vmix linear0 linear1 (level -. ilevel)

let ambient a (x, y, z) =
  let (x, y, z) = vnorm (x, y, z) in
  let uv =
    map_uv (to_spherical_uv (vnorm (-.x, y, z)))
      (128.0 /. 512.0, 384.0 /. 512.0,
       64.0 /. 512.0, 32.0 /. 512.0)
  in
  sample_rgbp a uv

let process col ~use_skybox ~intensity : vec =
  if not use_skybox then (0.0, 0.0, 0.0)
  else
    let (r, g, b) = col in
    (r *. intensity, g *. intensity, b *. intensity)

(* ---------- stats over fibonacci dirs ---------- *)
let dirs n =
  let golden = pi *. (3.0 -. sqrt 5.0) in
  Array.init n (fun i ->
    let y = 1.0 -. (float_of_int i /. float_of_int (n - 1)) *. 2.0 in
    let r = sqrt (max 0.0 (1.0 -. y *. y)) in
    let th = golden *. float_of_int i in
    (cos th *. r, y, sin th *. r))

let stats samples =
  let n = float_of_int (Array.length samples) in
  let mean = ref (0.0, 0.0, 0.0) in
  let peak = ref 0.0 in
  Array.iter
    (fun c ->
      let (mr, mg, mb) = !mean in
      let (r, g, b) = c in
      mean := (mr +. r /. n, mg +. g /. n, mb +. b /. n);
      peak := max !peak (lum c))
    samples;
  (!mean, !peak)

let show label samples =
  let ((r, g, b), peak) = stats samples in
  Printf.printf
    "%-44s mean (%.4f,%.4f,%.4f) lum %.4f peak_lum %.4f\n%!"
    label r g b (lum (r, g, b)) peak;
  (lum (r, g, b), peak)

let () =
  let refs =
    if Array.length Sys.argv > 1 then Sys.argv.(1)
    else
      Filename.concat (Sys.getenv "HOME")
        "workspace/refs/playcanvas"
  in
  let studio =
    decode_png ~refs ~name:"studio-env-atlas.png" ~size:512
  in
  let car =
    decode_png ~refs ~name:"car-showroom-env-atlas.png"
      ~size:1024
  in
  let grid = dirs 2048 in

  Printf.printf "\n-- welcome: studio atlas, I=0.25, no box --\n%!";
  let gloss_sweep a ~intensity ~box label =
    List.map
      (fun gloss ->
        let samples =
          Array.map
            (fun d ->
              process
                (reflection a d ~gloss ~box)
                ~use_skybox:true ~intensity)
            grid
        in
        let (mean_lum, peak) =
          show
            (Printf.sprintf "%s gloss %.2f" label gloss)
            samples
        in
        (gloss, mean_lum, peak))
      [1.0; 0.8; 0.5; 0.2; 0.0]
  in
  let welcome = gloss_sweep studio ~intensity:0.25 ~box:None
      "welcome I=0.25" in
  let (_, _, peak_sharp) = List.hd welcome in
  let (_, _, peak_rough) =
    List.nth welcome (List.length welcome - 1)
  in
  check "welcome peak falls as gloss falls (prefilter)"
    (peak_rough < peak_sharp);
  let off =
    Array.map
      (fun d ->
        process (reflection studio d ~gloss:0.5 ~box:None)
          ~use_skybox:true ~intensity:0.0)
      grid
  in
  let (off_mean, off_peak) = show "welcome I=0 (off)" off in
  check "welcome intensity 0 exact zero"
    (off_mean = 0.0 && off_peak = 0.0);
  let one =
    Array.map
      (fun d ->
        process (reflection studio d ~gloss:0.5 ~box:None)
          ~use_skybox:true ~intensity:1.0)
      grid
  in
  let (one_mean, _) = show "welcome I=1 gloss 0.50" one in
  let (_, quarter_mean, _) = List.nth welcome 2 in
  check "welcome intensity linear 0.25 = I1/4"
    (abs_float (quarter_mean -. one_mean /. 4.0) < 1e-9);
  (* vs cleared-neutral compensation pc-render used *)
  let neutral =
    let sc = 8.0 -. 7.0 *. 1.0 in
    ((0.9 *. sc) ** 2.0, (0.86 *. sc) ** 2.0,
     (0.8 *. sc) ** 2.0)
  in
  let mad =
    let acc = ref 0.0 in
    Array.iter
      (fun d ->
        let c = reflection studio d ~gloss:0.5 ~box:None in
        acc := !acc +. abs_float (lum c -. lum neutral))
      grid;
    !acc /. float_of_int (Array.length grid)
  in
  Printf.printf
    "welcome gloss0.5 vs cleared-neutral compensation: \
     mean|lum diff| %.4f (neutral lum %.4f)\n%!"
    mad (lum neutral);
  check "true atlas differs from neutral compensation"
    (mad > 0.05);
  let amb_up = ambient studio (0.0, 1.0, 0.0) in
  let amb_front = ambient studio (0.0, 0.0, 1.0) in
  let amb_down = ambient studio (0.0, -1.0, 0.0) in
  Printf.printf
    "welcome ambient x0.25 up lum %.4f front %.4f down %.4f\n%!"
    (lum amb_up *. 0.25) (lum amb_front *. 0.25)
    (lum amb_down *. 0.25);
  check "welcome ambient up > down"
    (lum amb_up > lum amb_down);

  Printf.printf
    "\n-- car: showroom atlas, I=2.6, roomBox --\n%!";
  let car_sweep = gloss_sweep car ~intensity:2.6 ~box:None
      "car I=2.6 no-box" in
  let (_, _, car_peak_sharp) = List.hd car_sweep in
  let (_, _, car_peak_rough) =
    List.nth car_sweep (List.length car_sweep - 1)
  in
  check "car peak falls as gloss falls (prefilter)"
    (car_peak_rough < car_peak_sharp);
  (* box vs no-box over in-room points *)
  let points =
    let acc = ref [] in
    List.iter
      (fun x ->
        List.iter
          (fun y ->
            List.iter
              (fun z -> acc := (x, y, z) :: !acc)
              [-8.0; -4.0; 0.0; 4.0; 8.0])
          [0.5; 1.5; 3.0])
      [-6.0; -3.0; 0.0; 3.0; 6.0];
    !acc
  in
  let sub = dirs 512 in
  let diff_acc = ref 0.0 in
  let count = ref 0 in
  let boxed = ref [] in
  let plain = ref [] in
  List.iter
    (fun p ->
      Array.iter
        (fun d ->
          let b =
            process
              (reflection car d ~gloss:0.8 ~box:(Some p))
              ~use_skybox:true ~intensity:2.6
          in
          let q =
            process
              (reflection car d ~gloss:0.8 ~box:None)
              ~use_skybox:true ~intensity:2.6
          in
          boxed := b :: !boxed;
          plain := q :: !plain;
          diff_acc :=
            !diff_acc +. abs_float (lum b -. lum q);
          incr count)
        sub)
    points;
  let _ = show "car I=2.6 box gloss 0.80"
      (Array.of_list !boxed) in
  let _ = show "car I=2.6 no-box gloss 0.80 (same pts)"
      (Array.of_list !plain) in
  let box_mad = !diff_acc /. float_of_int !count in
  Printf.printf
    "car box-vs-no-box mean|lum diff| %.4f over %d \
     point-dir pairs\n%!"
    box_mad !count;
  check "car box projection changes sample off-centre"
    (box_mad > 0.01);
  let no_sky =
    Array.map
      (fun d ->
        process (reflection car d ~gloss:0.8 ~box:None)
          ~use_skybox:false ~intensity:2.6)
      grid
  in
  let (ns_mean, ns_peak) =
    show "car useSkybox=false" no_sky
  in
  check "useSkybox=false exact zero"
    (ns_mean = 0.0 && ns_peak = 0.0);
  let car_amb_up = ambient car (0.0, 1.0, 0.0) in
  let car_amb_down = ambient car (0.0, -1.0, 0.0) in
  Printf.printf "car ambient x2.6 up lum %.4f down %.4f\n%!"
    (lum car_amb_up *. 2.6) (lum car_amb_down *. 2.6);
  (* measured: down > up — bright showroom floor/platform
     in the atlas, ceiling strips excluded upstream *)
  check "car ambient directional (down > up, measured)"
    (lum car_amb_down > lum car_amb_up);

  Printf.printf "\nenv_atlas_probe: %d checks, %d failures\n%!"
    !checks !failures;
  if !failures > 0 then exit 1
