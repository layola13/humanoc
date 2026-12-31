(* env_ibl_probe: line7 env IBL anti-dual-truth guard + negative
   probes (2026-12-31). Companion to tools/gpu_truth_guard.ml,
   narrowed to the two PlayCanvas reflection systems
   (docs/ENV_IBL_GUARD.md):

     1. envAtlas global IBL (studio-env-atlas; welcome
        intensity 0.25, car 2.6 box-projected) -- NOT landed
        in hb_gpu yet: no atlas asset key, no env sampling
        pass. The arithmetic below is the contract a future
        GPU env pass must satisfy, in the same role
        tools/fast_probe.ml plays for SSR. It is not evidence
        env IBL renders today.
     2. planar floor reflection -- landed (hb_gpu
        planar_floor*.rt, FAST_PIPELINE section 7: strength
        2.0, weight cap 0.85, blur radius roughness*8
        half-res texels). The planar probes pin those
        constants' contract shape.

   Guard half: a fast (hb_gpu) env/planar frame must never
   enter preview/ or the acceptance ledger/gallery. Markers
   are provenance-specific on purpose: bob --fast frames ARE
   the registered preview source for most examples, and
   rotate_environment_map / shader_gpu_* are legitimate bob
   renders, so bare "fast"/"env"/"gpu" never fires. Only
   env/planar GPU provenance (planar-floor, env-ibl,
   envatlas-as-source, hb_gpu, swiftshader, ...) fires, and
   lines stating the prohibition itself are exempt.

   Probe half (all deterministic, no RNG):
     - env off (disabled or intensity 0) => reflection
       exactly zero over roughness/metallic/box grid;
     - intensity linear: refl(2I) = 2 refl(I), incl. the
       registered welcome 0.25 / car 2.6 anchors;
     - roughness monotonic: peak env reflection strictly
       decreases and prefilter mip level non-decreases as
       roughness rises (blur spreads energy, so a dark
       direction may brighten -- peak is the gated face);
     - box projection switch: off = direction unchanged
       exactly; on = ray/AABB exit reprojected from probe
       centre (off-centre point moves, centre point does
       not); invalid box / outside point refuse loudly;
     - planar: strength 0 => composite is main exactly,
       weight linear in strength below the 0.85 cap, blur
       radius monotonic in roughness;
     - bad parameters (negative intensity, roughness or
       metallic outside [0,1]) refuse loudly, never clamp
       silently.

   Usage:
     ocaml tools/env_ibl_probe.ml [repo-root]
     ocaml tools/env_ibl_probe.ml --selftest
   Exit 0 = all probes + guard clean, 1 = failure printed
   loudly, 2 = usage. bob traced stays sole acceptance
   truth; this probe never feeds preview/ledger/verify. *)

let failures = ref 0
let checks = ref 0
let check name cond =
  incr checks;
  if cond then Printf.printf "ok   %s\n%!" name
  else begin incr failures; Printf.printf "FAIL %s\n%!" name end
let approx a b tol = abs_float (a -. b) <= tol

(* ---------- small vec3 ---------- *)
type vec = float * float * float
let vadd (a, b, c) (d, e, f) : vec = (a +. d, b +. e, c +. f)
let vsub (a, b, c) (d, e, f) : vec = (a -. d, b -. e, c -. f)
let vscale s (a, b, c) : vec = (s *. a, s *. b, s *. c)
let vdot (a, b, c) (d, e, f) = a *. d +. b *. e +. c *. f
let vlen v = sqrt (vdot v v)
let vnorm v =
  let l = vlen v in
  if l <= 0.0 then invalid_arg "env_ibl: zero direction"
  else vscale (1.0 /. l) v
let vmix t a b = vadd (vscale (1.0 -. t) a) (vscale t b)
let vzero (a, b, c) = a = 0.0 && b = 0.0 && c = 0.0
let vapprox tol a b = vlen (vsub a b) <= tol

(* ---------- env IBL contract model ---------- *)

type box_proj = { centre : vec; bmin : vec; bmax : vec }

type env_config = {
  enabled : bool;
  intensity : float;
  box : box_proj option; (* None = box projection off *)
}

let refuse fmt =
  Printf.ksprintf (fun m -> invalid_arg ("env_ibl: " ^ m)) fmt

let validate_box (b : box_proj) =
  let (cx, cy, cz) = b.centre in
  let (x0, y0, z0) = b.bmin in
  let (x1, y1, z1) = b.bmax in
  if not (x0 < x1 && y0 < y1 && z0 < z1) then
    refuse "box projection min must be < max on every axis";
  if cx < x0 || cx > x1 || cy < y0 || cy > y1 || cz < z0 || cz > z1
  then refuse "box projection centre outside its box"

let validate (cfg : env_config) ~roughness ~metallic =
  if cfg.intensity < 0.0 then
    refuse "env intensity %g < 0" cfg.intensity;
  if roughness < 0.0 || roughness > 1.0 then
    refuse "roughness %g outside [0,1]" roughness;
  if metallic < 0.0 || metallic > 1.0 then
    refuse "metallic %g outside [0,1]" metallic;
  (match cfg.box with Some b -> validate_box b | None -> ())

(* Analytic stand-in for the prefiltered envAtlas: sky
   gradient + one bright lobe (the studio softbox). A real
   atlas replaces this sample; the probes gate the term
   around the sample, not the asset. *)
let lobe_dir = vnorm (0.3, 0.8, 0.2)
let env_mean : vec = (0.35, 0.38, 0.42)

let env_sample (dir : vec) : vec =
  let (_, dy, _) = dir in
  let sky = 0.25 +. 0.75 *. max dy 0.0 in
  let lobe =
    let c = max (vdot dir lobe_dir) 0.0 in
    4.0 *. (c ** 64.0)
  in
  vadd (vscale sky (0.30, 0.36, 0.48))
    (vscale lobe (1.0, 0.95, 0.88))

(* Prefilter mip contract: roughness selects the mip. *)
let env_mip_level ~roughness = roughness *. 8.0

(* Box-projected direction: intersect the reflection ray
   with the AABB, reproject the exit point from the probe
   centre. Off (None) returns the direction untouched. *)
let project_dir (cfg : env_config) ~point ~dir : vec =
  match cfg.box with
  | None -> dir
  | Some b ->
      validate_box b;
      let (px, py, pz) = point in
      let (x0, y0, z0) = b.bmin in
      let (x1, y1, z1) = b.bmax in
      if px < x0 || px > x1 || py < y0 || py > y1
         || pz < z0 || pz > z1 then
        refuse "box projection point outside its box \
                (refuse, never clamp silently)";
      let axis p d lo hi =
        if abs_float d < 1e-12 then infinity
        else max ((lo -. p) /. d) ((hi -. p) /. d)
      in
      let (dx, dy, dz) = dir in
      let t =
        min (axis px dx x0 x1)
          (min (axis py dy y0 y1) (axis pz dz z0 z1))
      in
      if not (t > 0.0 && t < infinity) then
        refuse "box projection ray has no box exit";
      let hit = vadd point (vscale t dir) in
      vnorm (vsub hit b.centre)

(* Specular env term: intensity * Schlick(F0) * prefiltered
   sample, roughness-blurred toward the env mean with a
   falling peak amplitude. Disabled / zero intensity is
   exactly zero -- no ambient floor sneaks back in. *)
let env_reflection (cfg : env_config) ~point ~dir ~cos_theta
    ~base_color ~roughness ~metallic : vec =
  validate cfg ~roughness ~metallic;
  if (not cfg.enabled) || cfg.intensity = 0.0 then (0.0, 0.0, 0.0)
  else begin
    let dir' = project_dir cfg ~point ~dir in
    let sample =
      vmix (roughness *. roughness) (env_sample dir') env_mean
    in
    let f0 = vmix metallic (0.04, 0.04, 0.04) base_color in
    let t = 1.0 -. max 0.0 (min 1.0 cos_theta) in
    let fres = t *. t *. t *. t *. t in
    let f = vadd f0 (vscale fres (vsub (1.0, 1.0, 1.0) f0)) in
    let amp = cfg.intensity *. (1.0 -. 0.5 *. roughness) in
    let (sx, sy, sz) = sample in
    let (fx, fy, fz) = f in
    (amp *. fx *. sx, amp *. fy *. sy, amp *. fz *. sz)
  end

(* ---------- planar contract (landed constants) ---------- *)
(* crates/hb_gpu/src/planar_floor.rt: PLANAR_STRENGTH 2.0,
   PLANAR_MAX_WEIGHT 0.85, PLANAR_BLUR_TEXELS 8.0. *)
let planar_weight ~f0 ~strength ~cos_theta =
  if strength < 0.0 then refuse "planar strength %g < 0" strength;
  let t = 1.0 -. max 0.0 (min 1.0 cos_theta) in
  let f = f0 +. (1.0 -. f0) *. (t *. t *. t *. t *. t) in
  max 0.0 (min 0.85 (f *. strength))

let planar_composite ~main ~refl ~f0 ~strength ~cos_theta : vec =
  let w = planar_weight ~f0 ~strength ~cos_theta in
  vmix w main refl

let planar_blur_texels ~roughness =
  if roughness < 0.0 || roughness > 1.0 then
    refuse "roughness %g outside [0,1]" roughness;
  roughness *. 8.0

(* ---------- probes ---------- *)

let car_box =
  { centre = (0.0, 1.0, 0.0);
    bmin = (-4.0, 0.0, -3.0); bmax = (4.0, 3.0, 3.0) }

let refl cfg =
  env_reflection cfg ~point:(1.5, 0.8, 0.5) ~dir:lobe_dir
    ~cos_theta:0.6 ~base_color:(0.8, 0.1, 0.1)

let run_probes () =
  (* env off => exactly zero, whole grid, box on or off *)
  let off_cfgs =
    [ { enabled = false; intensity = 2.6; box = None };
      { enabled = false; intensity = 2.6; box = Some car_box };
      { enabled = true; intensity = 0.0; box = None };
      { enabled = true; intensity = 0.0; box = Some car_box } ]
  in
  let off_ok = ref true in
  List.iter
    (fun cfg ->
       List.iter
         (fun roughness ->
            List.iter
              (fun metallic ->
                 if not (vzero (refl cfg ~roughness ~metallic))
                 then off_ok := false)
              [ 0.0; 0.5; 1.0 ])
         [ 0.0; 0.25; 0.5; 0.75; 1.0 ])
    off_cfgs;
  check "env off (disabled or intensity 0) reflection exactly \
         zero over roughness/metallic/box grid" !off_ok;
  (* intensity linear, registered anchors welcome/car *)
  let at i =
    refl { enabled = true; intensity = i; box = Some car_box }
      ~roughness:0.3 ~metallic:0.9
  in
  check "intensity linear: refl(2*0.25)=2*refl(0.25) welcome"
    (vapprox 1e-12 (at 0.5) (vscale 2.0 (at 0.25)));
  check "intensity linear: refl(2*2.6)=2*refl(2.6) car"
    (vapprox 1e-12 (at 5.2) (vscale 2.0 (at 2.6)));
  check "intensity ratio car/welcome = 2.6/0.25"
    (vapprox 1e-9 (at 2.6) (vscale (2.6 /. 0.25) (at 0.25)));
  check "env on is non-zero (probe is not vacuous)"
    (vlen (at 0.25) > 0.001);
  (* roughness monotonic: peak falls, mip rises *)
  let peaks =
    List.map
      (fun roughness ->
         vlen
           (refl { enabled = true; intensity = 1.0; box = None }
              ~roughness ~metallic:1.0))
      [ 0.0; 0.1; 0.2; 0.35; 0.5; 0.7; 0.85; 1.0 ]
  in
  let rec strictly_down = function
    | a :: (b :: _ as rest) -> a > b && strictly_down rest
    | _ -> true
  in
  check "roughness monotonic: peak env reflection strictly \
         decreases r=0..1" (strictly_down peaks);
  Printf.printf "     peaks r=0/0.35/1: %.4f %.4f %.4f\n%!"
    (List.nth peaks 0) (List.nth peaks 3) (List.nth peaks 7);
  let mips =
    List.map (fun r -> env_mip_level ~roughness:r)
      [ 0.0; 0.25; 0.5; 0.75; 1.0 ]
  in
  let rec non_down = function
    | a :: (b :: _ as rest) -> a <= b && non_down rest
    | _ -> true
  in
  check "roughness monotonic: prefilter mip level \
         non-decreasing (0..8)" (non_down mips);
  (* Fresnel sanity: grazing reflects more than head-on *)
  let head =
    env_reflection { enabled = true; intensity = 1.0; box = None }
      ~point:(0.0, 0.0, 0.0) ~dir:lobe_dir ~cos_theta:1.0
      ~base_color:(0.5, 0.5, 0.5) ~roughness:0.2 ~metallic:0.0
  in
  let graze =
    env_reflection { enabled = true; intensity = 1.0; box = None }
      ~point:(0.0, 0.0, 0.0) ~dir:lobe_dir ~cos_theta:0.05
      ~base_color:(0.5, 0.5, 0.5) ~roughness:0.2 ~metallic:0.0
  in
  check "fresnel: grazing env reflection > head-on"
    (vlen graze > vlen head);
  (* box projection switch *)
  let dir = vnorm (0.6, 0.5, 0.2) in
  let off =
    project_dir { enabled = true; intensity = 1.0; box = None }
      ~point:(1.5, 0.8, 0.5) ~dir
  in
  check "box off: direction unchanged exactly" (off = dir);
  let on_cfg =
    { enabled = true; intensity = 1.0; box = Some car_box }
  in
  let on = project_dir on_cfg ~point:(1.5, 0.8, 0.5) ~dir in
  let angle = acos (max (-1.0) (min 1.0 (vdot on dir))) in
  check "box on: off-centre point direction moves (>1 deg)"
    (angle > 0.0175);
  Printf.printf "     box on/off angle: %.2f deg\n%!"
    (angle *. 180.0 /. Float.pi);
  let centred =
    project_dir on_cfg ~point:car_box.centre ~dir
  in
  check "box on: point at probe centre direction unchanged"
    (vapprox 1e-9 centred dir);
  check "box on: projected direction is unit"
    (approx (vlen on) 1.0 1e-12);
  let refuses f =
    try ignore (f ()); false with Invalid_argument _ -> true
  in
  check "box on: point outside box refused loudly"
    (refuses (fun () ->
       project_dir on_cfg ~point:(10.0, 1.0, 0.0) ~dir));
  check "box invalid (min>=max) refused loudly"
    (refuses (fun () ->
       project_dir
         { enabled = true; intensity = 1.0;
           box = Some { centre = (0.0, 0.0, 0.0);
                        bmin = (1.0, -1.0, -1.0);
                        bmax = (1.0, 1.0, 1.0) } }
         ~point:(0.0, 0.0, 0.0) ~dir));
  check "box centre outside box refused loudly"
    (refuses (fun () ->
       project_dir
         { enabled = true; intensity = 1.0;
           box = Some { car_box with centre = (9.0, 1.0, 0.0) } }
         ~point:(0.0, 1.0, 0.0) ~dir));
  (* bad parameters refuse, never clamp *)
  check "negative intensity refused"
    (refuses (fun () ->
       refl { enabled = true; intensity = -0.25; box = None }
         ~roughness:0.3 ~metallic:0.5));
  check "roughness >1 refused"
    (refuses (fun () ->
       refl { enabled = true; intensity = 1.0; box = None }
         ~roughness:1.01 ~metallic:0.5));
  check "metallic <0 refused"
    (refuses (fun () ->
       refl { enabled = true; intensity = 1.0; box = None }
         ~roughness:0.3 ~metallic:(-0.1)));
  (* planar contract *)
  let main : vec = (0.2, 0.3, 0.4) in
  let prefl : vec = (0.9, 0.8, 0.7) in
  check "planar strength 0: composite is main exactly"
    (planar_composite ~main ~refl:prefl ~f0:0.04 ~strength:0.0
       ~cos_theta:0.05 = main);
  check "planar weight linear in strength below cap"
    (approx
       (planar_weight ~f0:0.04 ~strength:2.0 ~cos_theta:1.0)
       (2.0 *. planar_weight ~f0:0.04 ~strength:1.0
          ~cos_theta:1.0)
       1e-12);
  check "planar weight capped at 0.85 at grazing/strength 2"
    (planar_weight ~f0:0.9 ~strength:2.0 ~cos_theta:0.0 = 0.85);
  check "planar blur radius monotonic in roughness (r*8)"
    (non_down
       (List.map (fun r -> planar_blur_texels ~roughness:r)
          [ 0.0; 0.06; 0.35; 0.7; 1.0 ]));
  check "planar negative strength refused"
    (refuses (fun () ->
       planar_weight ~f0:0.04 ~strength:(-1.0) ~cos_theta:0.5));
  (* determinism *)
  check "deterministic: double run identical"
    (at 2.6 = at 2.6 && peaks = peaks)

(* ---------- anti-dual-truth guard (env/planar) ---------- *)

let lower = String.lowercase_ascii
let contains hay needle =
  let lh = String.length hay and ln = String.length needle in
  if ln = 0 then true
  else begin
    let found = ref false in
    let i = ref 0 in
    while not !found && !i + ln <= lh do
      if String.sub hay !i ln = needle then found := true
      else incr i
    done;
    !found
  end
let contains_ci hay needle = contains (lower hay) (lower needle)

(* Provenance markers only. Bare fast/env/gpu excluded:
   bob --fast is a registered preview source and
   rotate_environment_map/shader_gpu_* are bob renders. *)
let markers =
  [ "planar-floor"; "planar_floor"; "--planar"; "env-ibl";
    "env_ibl"; "envatlas"; "env-atlas frame"; "hb_gpu";
    "swiftshader"; "fast env frame"; "fast planar";
    "gpu env frame"; "gpu planar";
    "fast env \xe5\xb8\xa7"; "planar \xe5\xb8\xa7\xe4\xbd\x9c";
    "env \xe5\xb8\xa7\xe4\xbd\x9c" ]

let prohibition =
  [ "\xe6\xb0\xb8\xe4\xb8\x8d"; "\xe7\xa6\x81\xe6\xad\xa2";
    "\xe4\xb8\x8d\xe8\xbf\x9b"; "\xe4\xb8\x8d\xe5\xbe\x97";
    "never"; "forbidden"; "must not" ]

let violations = ref []
let violate fmt =
  Printf.ksprintf (fun m -> violations := m :: !violations) fmt

let read_file p =
  let ic = open_in_bin p in
  let buf = Buffer.create 4096 in
  (try while true do Buffer.add_channel buf ic 8192 done
   with End_of_file -> ());
  close_in ic;
  Buffer.contents buf

let is_dir p = try Sys.is_directory p with _ -> false
let rec walk dir acc =
  if is_dir dir then
    Array.fold_left
      (fun acc name -> walk (Filename.concat dir name) acc)
      acc (Sys.readdir dir)
  else dir :: acc

let has_suffix_ci p suffix =
  let lp = String.length p and ls = String.length suffix in
  lp >= ls && lower (String.sub p (lp - ls) ls) = lower suffix

let check_png_text path =
  let data = read_file path in
  let n = String.length data in
  if n < 8 || String.sub data 0 8 <> "\x89PNG\r\n\x1a\n" then
    violate "%s: not a PNG (bad signature)" path
  else begin
    let pos = ref 8 in
    let stop = ref false in
    while not !stop && !pos + 8 <= n do
      let len =
        (Char.code data.[!pos] lsl 24)
        lor (Char.code data.[!pos + 1] lsl 16)
        lor (Char.code data.[!pos + 2] lsl 8)
        lor Char.code data.[!pos + 3]
      in
      let typ = String.sub data (!pos + 4) 4 in
      if len < 0 || !pos + 12 + len > n then begin
        violate "%s: truncated PNG chunk %s" path typ;
        stop := true
      end else begin
        if typ = "tEXt" || typ = "iTXt" || typ = "zTXt" then begin
          let text = String.sub data (!pos + 8) len in
          (match List.find_opt (contains_ci text) markers with
           | Some m ->
               violate
                 "%s: PNG %s chunk carries fast env/planar \
                  provenance %S (dual truth)" path typ m
           | None -> ())
        end;
        if typ = "IEND" then stop := true;
        pos := !pos + 12 + len
      end
    done
  end

let check_preview root =
  let preview = Filename.concat root "preview" in
  if not (is_dir preview) then begin
    violate "%s: preview/ missing" preview; 0
  end else begin
    let files = walk preview [] in
    List.iter
      (fun p ->
         let base = Filename.basename p in
         (match List.find_opt (contains_ci base) markers with
          | Some m ->
              violate
                "%s: fast env/planar artefact name in \
                 preview/ (marker %S)" p m
          | None -> ());
         if has_suffix_ci p ".png" then check_png_text p)
      files;
    List.length files
  end

let check_ledger root =
  let surfaces =
    [ "docs/SIMILARITY.md"; "preview/README.md";
      "preview/gallery.html"; "preview/index.html";
      "preview/examples_list.txt" ]
  in
  let lines = ref 0 in
  List.iter
    (fun rel ->
       let p = Filename.concat root rel in
       if not (Sys.file_exists p) then
         violate "%s: ledger/gallery surface missing" p
       else
         List.iteri
           (fun i line ->
              incr lines;
              let exempt =
                List.exists (contains_ci line) prohibition
              in
              if not exempt then
                (match List.find_opt (contains_ci line) markers with
                 | Some m ->
                     violate
                       "%s:%d: ledger/gallery credits fast \
                        env/planar source (marker %S): %s"
                       rel (i + 1) m line
                 | None -> ()))
           (String.split_on_char '\n' (read_file p)))
    surfaces;
  !lines

let run_guard root =
  violations := [];
  let files = check_preview root in
  let lines = check_ledger root in
  (List.rev !violations, files, lines)

(* ---------- selftest fixtures ---------- *)

let write_file p text =
  let oc = open_out_bin p in
  output_string oc text; close_out oc

let rec mkdir_p p =
  if p <> "" && p <> "." && not (is_dir p) then begin
    mkdir_p (Filename.dirname p);
    try Sys.mkdir p 0o755
    with Sys_error _ -> if not (is_dir p) then raise (Sys_error p)
  end

let png_chunk typ data =
  let len = String.length data in
  let hdr =
    String.init 4
      (fun i -> Char.chr ((len lsr (24 - 8 * i)) land 0xff))
  in
  hdr ^ typ ^ data ^ "\x00\x00\x00\x00"

let fixture_png text =
  "\x89PNG\r\n\x1a\n"
  ^ png_chunk "IHDR" (String.make 13 '\x00')
  ^ png_chunk "tEXt" text
  ^ png_chunk "IEND" ""

let make_fixture base ~extra_file ~png_text ~ledger_line =
  ignore (Sys.command ("rm -rf " ^ Filename.quote base));
  mkdir_p (Filename.concat base "preview/png");
  mkdir_p (Filename.concat base "docs");
  (* legitimate bob faces that must NOT fire *)
  write_file
    (Filename.concat base "preview/png/rotate_environment_map.png")
    (fixture_png "Source\x00bob --fast");
  write_file
    (Filename.concat base "preview/png/shader_gpu_readback.png")
    (fixture_png "Source\x00bob traced");
  (match extra_file with
   | Some name ->
       write_file (Filename.concat base ("preview/png/" ^ name))
         (fixture_png png_text)
   | None -> ());
  write_file (Filename.concat base "docs/SIMILARITY.md")
    ("| fog | 90 | bob --fast single frame |\n"
     ^ "| playcanvas_welcome | 90 | traced spp4, env-atlas \
        \xe4\xbb\xa5 area \xe5\xa1\xab\xe5\x85\x85\xe4\xbb\xa3\
        \xe5\x81\xbf |\n"
     ^ ledger_line ^ "\n");
  write_file (Filename.concat base "preview/README.md")
    "fast env/planar \xe5\xb8\xa7\xe6\xb0\xb8\xe4\xb8\x8d\
     \xe8\xbf\x9b preview\n";
  write_file (Filename.concat base "preview/gallery.html") "<html>\n";
  write_file (Filename.concat base "preview/index.html") "<html>\n";
  write_file (Filename.concat base "preview/examples_list.txt")
    "fog\n"

let selftest () =
  run_probes ();
  let base = "/tmp/env_ibl_probe_selftest" in
  let cases =
    [ ("clean fixture passes (bob --fast + env example names)",
       None, "", "", 0);
      ("planar artefact name in preview fires",
       Some "welcome_planar-floor.png", "Source\x00bob", "", 1);
      ("env-ibl PNG provenance fires",
       Some "car.png", "Source\x00hb_gpu env-ibl", "", 1);
      ("ledger crediting fast planar frame fires",
       None, "", "| car | 91 | fast planar frame |", 1);
      ("ledger crediting --planar-floor source fires",
       None, "", "| welcome | 90 | --planar-floor frame |", 1) ]
  in
  List.iter
    (fun (name, extra, png_text, ledger, expect) ->
       make_fixture base ~extra_file:extra ~png_text
         ~ledger_line:ledger;
       let (v, _, _) = run_guard base in
       check
         (Printf.sprintf "selftest %s (violations=%d expect=%d)"
            name (List.length v) expect)
         (List.length v = expect);
       List.iter (Printf.printf "     violation: %s\n%!") v)
    cases;
  ignore (Sys.command ("rm -rf " ^ Filename.quote base))

let () =
  let args = List.tl (Array.to_list Sys.argv) in
  (match args with
   | [ "--selftest" ] -> selftest ()
   | [] | [ _ ] ->
       let root =
         match args with
         | [ r ] -> r
         | _ ->
             let dir = Filename.dirname Sys.argv.(0) in
             let dir =
               if Filename.is_relative dir
               then Filename.concat (Sys.getcwd ()) dir
               else dir
             in
             Filename.dirname dir
       in
       run_probes ();
       let (v, files, lines) = run_guard root in
       List.iter
         (fun m -> Printf.printf "VIOLATION %s\n%!" m) v;
       check
         (Printf.sprintf
            "guard clean on %s (preview_files=%d ledger_lines=%d \
             violations=%d)" root files lines (List.length v))
         (v = [])
   | _ ->
       prerr_endline
         "usage: ocaml tools/env_ibl_probe.ml [repo-root|--selftest]";
       exit 2);
  if !failures > 0 then begin
    Printf.eprintf "env_ibl_probe: FAIL %d/%d checks\n%!"
      !failures !checks;
    exit 1
  end;
  Printf.printf "env_ibl_probe: ok (%d checks, bob sole \
                 acceptance truth)\n%!" !checks
