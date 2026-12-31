(* fast_probe.ml -- line5 fast de-raytracing slice 1.
   (a) Audit: classify tools/preview/traced_examples.txt (the only
       examples whose registered render is bob path tracing, not
       --fast drawn) by the effect that forces tracing, so the
       fast pipeline backlog is counted, not guessed.
   (b) SSR reference: deterministic screen-space raymarch (fixed
       steps + binary refine, no Monte Carlo, no RNG) -- the
       arithmetic truth a future hb_gpu SSR pass must match, in
       the same role hb_volumetric_fog CPU reference plays for
       fog (docs/FOG_CHANNEL.md). PlayCanvas anchor: screen-space
       reflection march + edge fade + roughness blur, clean frame
       over physical truth. bob traced stays sole acceptance
       truth; this probe never feeds preview/ledger/verify.
   Run: ocaml tools/fast_probe.ml [repo-root] *)

let failures = ref 0
let check name cond =
  if cond then Printf.printf "ok   %s\n" name
  else begin incr failures; Printf.printf "FAIL %s\n" name end
let approx a b tol = abs_float (a -. b) <= tol

(* ---------- (a) traced-registry audit ---------- *)

type category =
  | Fog_inscatter | Reflection | Denoise_artifact | Shadow
  | Ambient_occlusion | Subsurface | Lens | Specular_disc | Env_metal

let category_name = function
  | Fog_inscatter -> "fog-inscatter" | Reflection -> "reflection"
  | Denoise_artifact -> "fast-denoise-artifact" | Shadow -> "shadow"
  | Ambient_occlusion -> "ao" | Subsurface -> "sss" | Lens -> "lens"
  | Specular_disc -> "specular-disc" | Env_metal -> "env-metal"

(* Classification is explicit per example; an unclassified new
   traced entry fails loud instead of silently joining a bucket. *)
let classify = function
  | "volumetric_fog" | "fog" | "fog_volumes" | "scrolling_fog"
  | "playcanvas_volumetric_fog_shafts" -> Some Fog_inscatter
  | "ssr" | "reflection_probes" | "pccm" | "rotate_environment_map"
  | "playcanvas_welcome" | "playcanvas_car" | "solari_reflections"
    -> Some Reflection
  | "pan_orbit_camera_cad" | "pan_orbit_camera_custom_input_plugin"
  | "skybox" -> Some Denoise_artifact
  | "shadow_caster_receiver" | "light_textures" -> Some Shadow
  | "ssao" -> Some Ambient_occlusion
  | "sheen_subsurface" -> Some Subsurface
  | "depth_of_field" | "motion_blur" -> Some Lens
  | "spherical_area_lights" -> Some Specular_disc
  | "pan_orbit_camera_minimal" -> Some Env_metal
  | _ -> None

let audit root =
  let path = root ^ "/tools/preview/traced_examples.txt" in
  let ic = open_in path in
  let counts = Hashtbl.create 16 in
  let total = ref 0 in
  (try while true do
     let line = input_line ic in
     let line = String.trim line in
     if line <> "" && line.[0] <> '#' then begin
       let name = List.hd (String.split_on_char ' ' line) in
       incr total;
       match classify name with
       | Some c ->
         let k = category_name c in
         Hashtbl.replace counts k
           (1 + (try Hashtbl.find counts k with Not_found -> 0))
       | None ->
         check ("classified: " ^ name) false
     end
   done with End_of_file -> ());
  close_in ic;
  Printf.printf "traced-registered examples: %d (rest default --fast drawn)\n"
    !total;
  Hashtbl.iter (fun k v -> Printf.printf "  %-22s %d\n" k v) counts;
  check "audit total = 23" (!total = 23);
  check "reflection bucket = 7"
    (try Hashtbl.find counts "reflection" = 7 with Not_found -> false);
  check "fog bucket = 5"
    (try Hashtbl.find counts "fog-inscatter" = 5 with Not_found -> false)

(* ---------- (b) deterministic SSR raymarch reference ---------- *)
(* View space: camera at origin looking +z, depth buffer gives
   surface z at NDC (x,y) in [-1,1]; None = sky. March the
   reflected ray in fixed steps; a hit is ray z crossing behind
   surface z by less than [thickness] (rejects marching through
   thin occluders into geometry behind them). Binary refine
   4 iterations. Edge fade kills hits near screen border where
   reflected content is off-screen (PlayCanvas form). *)

type vec = { x : float; y : float; z : float }
let add a b = { x = a.x +. b.x; y = a.y +. b.y; z = a.z +. b.z }
let scale s a = { x = s *. a.x; y = s *. a.y; z = s *. a.z }
let dot a b = a.x *. b.x +. a.y *. b.y +. a.z *. b.z
let normalize a =
  let l = sqrt (dot a a) in
  if l <= 0. then invalid_arg "ssr: zero vector" else scale (1. /. l) a
let reflect d n = add d (scale (-2. *. dot d n) n)

type ssr_params = {
  steps : int;          (* fixed march steps, budget-countable *)
  max_distance : float; (* view-space metres *)
  thickness : float;
  edge_fade : float;    (* NDC margin over which fade ramps 0..1 *)
}
let default_params =
  { steps = 32; max_distance = 30.; thickness = 0.5; edge_fade = 0.15 }

let validate p =
  if p.steps < 4 || p.steps > 128 then invalid_arg "ssr: steps 4..128";
  if p.max_distance <= 0. then invalid_arg "ssr: max_distance > 0";
  if p.thickness <= 0. then invalid_arg "ssr: thickness > 0";
  if p.edge_fade <= 0. || p.edge_fade > 1. then
    invalid_arg "ssr: edge_fade (0,1]"

(* Project view point to NDC with unit focal length. *)
let project p = (p.x /. p.z, p.y /. p.z)

let edge_weight p ndc_x ndc_y =
  let m = min (1. -. abs_float ndc_x) (1. -. abs_float ndc_y) in
  if m <= 0. then 0. else min 1. (m /. p.edge_fade)

type hit = { point : vec; weight : float; steps_used : int }

let march p ~depth ~origin ~dir =
  validate p;
  let dir = normalize dir in
  if dir.z <= 0. then None (* marching toward camera: no screen hit *)
  else begin
    let step_len = p.max_distance /. float_of_int p.steps in
    (* Effective thickness floor = one step: thinner than the
       step, a crossing can fall entirely between samples and
       the hit is missed (probe-caught). *)
    let thickness = max p.thickness step_len in
    let crossed t =
      let pos = add origin (scale t dir) in
      if pos.z <= 0. then None
      else
        let (nx, ny) = project pos in
        if abs_float nx > 1. || abs_float ny > 1. then None
        else match depth nx ny with
          | None -> None
          | Some surf_z ->
            let behind = pos.z -. surf_z in
            if behind >= 0. && behind <= thickness
            then Some (pos, nx, ny) else None
    in
    let rec loop i =
      if i > p.steps then None
      else
        let t = float_of_int i *. step_len in
        match crossed t with
        | Some _ ->
          (* binary refine between previous sample and t *)
          let lo = ref (t -. step_len) and hi = ref t in
          for _ = 1 to 4 do
            let mid = (!lo +. !hi) /. 2. in
            match crossed mid with
            | Some _ -> hi := mid | None -> lo := mid
          done;
          (match crossed !hi with
           | Some (pos, nx, ny) ->
             Some { point = pos; weight = edge_weight p nx ny;
                    steps_used = i }
           | None -> loop (i + 1))
        | None -> loop (i + 1)
    in
    loop 1
  end

(* Schlick Fresnel, F0 for dielectric/metal supplied by material. *)
let fresnel f0 cos_theta =
  let m = 1. -. max 0. (min 1. cos_theta) in
  f0 +. (1. -. f0) *. (m *. m *. m *. m *. m)

let probe_ssr () =
  (* Reflector floor point, reflected ray rises to a wall z=10
     covering centre screen; analytic hit where ray z = 10. *)
  let origin = { x = 0.; y = -1.; z = 5. } in
  let view = normalize { x = 0.; y = -0.2; z = 1. } in
  let normal = { x = 0.; y = 1.; z = 0. } in
  let dir = reflect view normal in
  let wall nx ny =
    if abs_float nx < 0.8 && abs_float ny < 0.8 then Some 10. else None in
  (match march default_params ~depth:wall ~origin ~dir with
   | Some h ->
     check "ssr wall hit z~10" (approx h.point.z 10. 0.6);
     check "ssr hit weight in (0,1]" (h.weight > 0. && h.weight <= 1.);
     check "ssr steps within budget" (h.steps_used <= 32);
     Printf.printf "ssr hit z=%.3f weight=%.3f steps=%d\n"
       h.point.z h.weight h.steps_used
   | None -> check "ssr wall hit" false);
  (* Sky: no depth anywhere -> miss, caller falls back to env. *)
  check "ssr sky miss"
    (march default_params ~depth:(fun _ _ -> None) ~origin ~dir = None);
  (* Thin occluder: surface far behind ray at crossing samples
     (behind > thickness) must not register as hit. *)
  let far _ _ = Some 2. in
  check "ssr thickness rejects"
    (march default_params ~depth:far ~origin ~dir = None);
  (* Edge fade monotonic toward border, zero outside. *)
  let w c = edge_weight default_params c 0. in
  check "ssr edge fade monotonic" (w 0. > w 0.9 && w 0.9 > w 0.99);
  check "ssr edge fade zero outside" (w 1.0 = 0. && w 1.2 = 0.);
  (* Determinism: identical inputs, identical hit (no RNG). *)
  let run () = march default_params ~depth:wall ~origin ~dir in
  check "ssr deterministic" (run () = run ());
  (* Fresnel endpoints. *)
  check "fresnel normal = F0" (approx (fresnel 0.04 1.) 0.04 1e-9);
  check "fresnel grazing = 1" (approx (fresnel 0.04 0.) 1. 1e-9);
  (* Loud refusal on bad params, no silent default. *)
  check "ssr bad steps refused"
    (try ignore (march { default_params with steps = 0 }
                   ~depth:wall ~origin ~dir); false
     with Invalid_argument _ -> true);
  (* Sample budget at 854x480 half-res reflector mask 25%:
     countable, like FOG_CHANNEL section 6. *)
  let samples = 427 * 240 / 4 * default_params.steps in
  Printf.printf "ssr budget: %d march samples/frame (half-res, 25%% mask)\n"
    samples;
  check "ssr budget < 1M samples" (samples < 1_000_000)

let () =
  let root = if Array.length Sys.argv > 1 then Sys.argv.(1) else "." in
  audit root;
  probe_ssr ();
  if !failures > 0 then begin
    Printf.printf "fast_probe: %d FAILURES\n" !failures; exit 1
  end else Printf.printf "fast_probe: all ok\n"
