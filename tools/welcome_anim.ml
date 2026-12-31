(* welcome_anim.ml -- line5 fast animation frame sequence for
   examples/playcanvas_welcome (no ray tracing).

   What this is: a deterministic sampler for the PlayCanvas
   demos/welcome cube program animation (hop / squash-spring /
   yaw turn / blink), plus a generator that bakes each sampled
   frame into a standalone .humanoc project whose cube parts
   carry the flattened per-frame transform= TRS. Rendering the
   sequence is then one bob --fast (drawn, not traced) still
   per frame project; see docs/FAST_PIPELINE.md section 7.

   Parameter alignment (analysis of the upstream demo source,
   playcanvas/engine examples/src/examples/demos/welcome;
   no upstream code or assets copied, behaviour re-derived):
     hop duration 0.55 s, hop height 0.55 m (parabola
       4*t*(1-t)*height), every 4th hop (hopCount % 4 = 0)
       double height 1.1 m plus a +360 degree spin;
     rest between hops: first rest 1.0 s, then uniform
       0.6..1.8 s; crouch over the last 0.18 s of rest;
     squash spring: rest length 0.8 crouching / 1.0 else,
       stiffness 320, damping 14, velocity impulse +5 at
       take-off (+7 on the spin hop), -5 at landing;
       width = 1/sqrt(squash) (volume preserving);
     yaw: smoothstep t^2*(3-2t) shortest-arc turn in the air
       toward the camera azimuth plus uniform +-30 degrees;
     blink: first at 2.0 s, then every uniform 2..5 s, a
       0.15 s triangle down to eye scale max(blink, 0.1);
     integration step clamped to dt <= 1/30 s.
   The only deviation: upstream Math.random is replaced by a
   seeded LCG over the same uniform ranges, so a sequence is
   reproducible byte-for-byte (determinism rule, AGENTS.md).
   Camera azimuth defaults to the humanoc example camera
   (0.85,-3.6) -> atan2(0.85,3.6); upstream camera (1.1,5)
   would be atan2(1.1,5) = 12.407 deg (--camera-yaw).

   Hierarchy flattening: upstream cube root (position height,
   yaw) -> body (scale width,squash,width about the bottom
   pivot) -> logo/eyes/cheeks. Humanoc parts are baked in
   bob z-up world coords with the pivot at the origin, so one
   transform= per cube part reproduces the hierarchy exactly:
     scale=(width,width,squash) rot=(0,0,yaw) pos=(0,0,height)
   (pipe order scale -> rot -> move; yaw about +Y upstream is
   yaw about +Z here under (x,y,z)->(x,-z,y), a proper
   rotation, so the angle sign is preserved.) Eyes/sparkles
   additionally scale z by blink about the eye centre
   z=0.58: scale z = squash*blink and
   pos z = height + squash*0.58*(1-blink), which keeps the
   eye centre on the squashed body while the pupil (and the
   sparkle offset from the eye centre) flattens. Floor and
   softboxes are not cube children and get no transform.
   The traced clip channel (bone rotation only) is removed
   from generated frames: hop/squash/blink have no clip
   channel, which is exactly the registered blocked item
   this fast sequence routes around. Bob traced remains the
   sole acceptance truth; these fast frames never enter
   preview/gallery/similarity/verify, and the fast floor
   still shows no planar reflection (registered residual).

   Run:
     ocaml tools/welcome_anim.ml --selftest
     ocaml tools/welcome_anim.ml [--frames 360] [--fps 30]
       [--seed 20261231] [--camera-yaw DEG] [--tsv PATH]
       [--project-in examples/playcanvas_welcome/playcanvas_welcome.humanoc
        --out-dir build/welcome_anim]
   Default 360 frames at 30 fps = 12 s: long enough that the
   4th (spin) hop lands inside the sequence for every seed
   (worst-case rests: take-off by 8.6 s, landing by 9.15 s).
   Frame i is the state after i+1 integration steps of
   dt = 1/fps (clamped to 1/30), t = (i+1)/fps. *)

let hop_duration = 0.55
let hop_height = 0.55
let crouch_duration = 0.18
let crouch_rest = 0.8
let spring_k = 320.0
let spring_damping = 14.0
let impulse_takeoff = 5.0
let impulse_spin = 7.0
let impulse_landing = -5.0
let first_rest = 1.0
let rest_lo = 0.6
let rest_hi = 1.8
let yaw_spread = 30.0
let first_blink = 2.0
let blink_period_lo = 2.0
let blink_period_hi = 5.0
let blink_duration = 0.15
let blink_floor = 0.1
let max_dt = 1.0 /. 30.0
let eye_centre_z = 0.58
let pi = acos (-1.0)
let default_camera_yaw = atan2 0.85 3.6 *. 180.0 /. pi

(* ---------- deterministic RNG (seeded LCG, uniform ranges) ---------- *)

type rng = { mutable state : int64 }

let rng_of_seed seed =
  { state =
      Int64.logxor (Int64.of_int seed) 0x9E3779B97F4A7C15L }

let rng_unit r =
  r.state <-
    Int64.add
      (Int64.mul r.state 6364136223846793005L)
      1442695040888963407L;
  let bits = Int64.shift_right_logical r.state 11 in
  Int64.to_float bits /. 9007199254740992.0 (* 2^53 *)

let rng_range r lo hi = lo +. (rng_unit r *. (hi -. lo))

(* ---------- simulation ---------- *)

type frame = {
  index : int;
  t : float;
  height : float;
  yaw : float;
  squash : float;
  width : float;
  blink : float;
  airborne : bool;
  crouching : bool;
  hop_count : int;
  spin : bool;
}

type event =
  | Takeoff of int * int * bool * float (* frame, hop, spin, target yaw *)
  | Landing of int * int * float (* frame, hop, rest duration drawn *)

let normalize_deg d =
  let d = mod_float d 360.0 in
  if d > 180.0 then d -. 360.0
  else if d < -180.0 then d +. 360.0
  else d

let lerp_angle a b t = a +. (normalize_deg (b -. a) *. t)

let smoothstep t = t *. t *. (3.0 -. (2.0 *. t))

(* One integration step, upstream update order: hop/rest state
   machine, then squash spring, then blink. [dt] is clamped
   inside, exactly like the demo. *)
type sim = {
  rng : rng;
  camera_yaw : float;
  mutable sq : float;
  mutable squash_vel : float;
  mutable hop_time : float;
  mutable rest_time : float;
  mutable rest_duration : float;
  mutable hops : int;
  mutable air : bool;
  mutable yaw : float;
  mutable start_yaw : float;
  mutable target_yaw : float;
  mutable blink_time : float;
}

let sim_create ~seed ~camera_yaw =
  { rng = rng_of_seed seed; camera_yaw; sq = 1.0;
    squash_vel = 0.0; hop_time = 0.0; rest_time = 0.0;
    rest_duration = first_rest; hops = 0; air = false;
    yaw = 0.0; start_yaw = 0.0; target_yaw = 0.0;
    blink_time = first_blink }

let sim_step s ~index ~t ~dt_raw =
  let dt = min dt_raw max_dt in
  let height = ref 0.0 in
  let crouching = ref false in
  let events = ref [] in
  if s.air then begin
    s.hop_time <- s.hop_time +. dt;
    let u = min (s.hop_time /. hop_duration) 1.0 in
    let spin = s.hops mod 4 = 0 in
    height :=
      4.0 *. u *. (1.0 -. u) *. hop_height
      *. (if spin then 2.0 else 1.0);
    let turn = smoothstep u in
    s.yaw <-
      lerp_angle s.start_yaw s.target_yaw turn
      +. (if spin then turn *. 360.0 else 0.0);
    if u = 1.0 then begin
      s.air <- false;
      s.rest_time <- 0.0;
      s.rest_duration <- rng_range s.rng rest_lo rest_hi;
      s.yaw <- s.target_yaw;
      s.squash_vel <- s.squash_vel +. impulse_landing;
      events := Landing (index, s.hops, s.rest_duration) :: !events
    end
  end else begin
    s.rest_time <- s.rest_time +. dt;
    crouching := s.rest_time > s.rest_duration -. crouch_duration;
    if s.rest_time > s.rest_duration then begin
      s.air <- true;
      s.hop_time <- 0.0;
      s.hops <- s.hops + 1;
      let spin = s.hops mod 4 = 0 in
      s.squash_vel <-
        s.squash_vel
        +. (if spin then impulse_spin else impulse_takeoff);
      s.start_yaw <- mod_float s.yaw 360.0;
      s.target_yaw <-
        s.camera_yaw +. rng_range s.rng (-.yaw_spread) yaw_spread;
      events :=
        Takeoff (index, s.hops, spin, s.target_yaw) :: !events
    end
  end;
  let rest = if !crouching then crouch_rest else 1.0 in
  s.squash_vel <-
    s.squash_vel
    +. (((rest -. s.sq) *. spring_k)
        -. (s.squash_vel *. spring_damping))
       *. dt;
  s.sq <- s.sq +. (s.squash_vel *. dt);
  s.blink_time <- s.blink_time -. dt;
  if s.blink_time < 0.0 then
    s.blink_time <- rng_range s.rng blink_period_lo blink_period_hi;
  let blink =
    if s.blink_time < blink_duration then
      abs_float (s.blink_time /. (blink_duration /. 2.0) -. 1.0)
    else 1.0
  in
  let frame =
    { index; t; height = !height; yaw = s.yaw; squash = s.sq;
      width = 1.0 /. sqrt s.sq; blink = max blink blink_floor;
      airborne = s.air; crouching = !crouching;
      hop_count = s.hops;
      spin = s.air && s.hops mod 4 = 0 }
  in
  (frame, List.rev !events)

let simulate ~seed ~camera_yaw ~frames ~fps =
  if frames <= 0 then failwith "frames must be positive";
  if fps < 30.0 then
    failwith "fps must be >= 30 (dt clamp 1/30 slows below t)";
  let s = sim_create ~seed ~camera_yaw in
  let dt = 1.0 /. fps in
  let acc = ref [] and events = ref [] in
  for i = 0 to frames - 1 do
    let frame, ev =
      sim_step s ~index:i ~t:(float_of_int (i + 1) *. dt) ~dt_raw:dt
    in
    acc := frame :: !acc;
    events := List.rev_append ev !events
  done;
  (List.rev !acc, List.rev !events)

(* ---------- TSV ---------- *)

let tsv_header =
  "frame\tt\theight\tyaw\tsquash\twidth\tblink\tstate\thop\tspin"

let tsv_row (f : frame) =
  Printf.sprintf "%d\t%.4f\t%.6f\t%.4f\t%.6f\t%.6f\t%.4f\t%s\t%d\t%d"
    f.index f.t f.height f.yaw f.squash f.width f.blink
    (if f.airborne then "air"
     else if f.crouching then "crouch"
     else "rest")
    f.hop_count
    (if f.spin then 1 else 0)

let write_tsv oc frames =
  output_string oc (tsv_header ^ "\n");
  List.iter (fun f -> output_string oc (tsv_row f ^ "\n")) frames

(* ---------- per-frame project generation ---------- *)

let cube_parts_plain =
  [ "body"; "logo_ra"; "logo_rb"; "logo_la"; "logo_lb";
    "logo_ba"; "logo_bb"; "logo_ta"; "logo_tb";
    "cheek_l"; "cheek_r" ]

let cube_parts_blink = [ "eye_l"; "eye_r"; "sparkle_l"; "sparkle_r" ]

let transform_line (f : frame) part =
  let blink_part = List.mem part cube_parts_blink in
  let scale_z = f.squash *. (if blink_part then f.blink else 1.0) in
  let pos_z =
    if blink_part then
      f.height +. (f.squash *. eye_centre_z *. (1.0 -. f.blink))
    else f.height
  in
  Printf.sprintf
    "transform=%s;pos=0,0,%.6f;rot=0,0,%.6f;scale=%.6f,%.6f,%.6f"
    part pos_z f.yaw f.width f.width scale_z

let starts_with s prefix =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let read_lines path =
  let ic = open_in path in
  let rec loop acc =
    match input_line ic with
    | line -> loop (line :: acc)
    | exception End_of_file -> List.rev acc
  in
  let lines = loop [] in
  close_in ic;
  lines

let split_char c s =
  let rec loop start acc =
    match String.index_from_opt s start c with
    | Some i -> loop (i + 1) (String.sub s start (i - start) :: acc)
    | None ->
        List.rev (String.sub s start (String.length s - start) :: acc)
  in
  loop 0 []

(* Asset files a frame project needs beside it: part= mesh
   files and texture= picture files, exactly as declared. *)
let declared_assets lines =
  let assets = ref [] in
  List.iter
    (fun line ->
       if starts_with line "part=" then begin
         match split_char ':' (String.sub line 5 (String.length line - 5)) with
         | _name :: file :: _ -> assets := file :: !assets
         | _ -> failwith ("bad part line: " ^ line)
       end else if starts_with line "texture=" then
         List.iter
           (fun field ->
              if starts_with field "file=" then
                assets :=
                  String.sub field 5 (String.length field - 5)
                  :: !assets)
           (split_char ';' line))
    lines;
  List.sort_uniq String.compare !assets

let part_names lines =
  List.filter_map
    (fun line ->
       if starts_with line "part=" then
         match split_char ':' (String.sub line 5 (String.length line - 5)) with
         | name :: _ -> Some name
         | [] -> None
       else None)
    lines

let rec mkdir_p dir =
  if dir <> "" && dir <> "." && not (Sys.file_exists dir) then begin
    mkdir_p (Filename.dirname dir);
    Sys.mkdir dir 0o755
  end

let copy_file src dst =
  let ic = open_in_bin src in
  let oc = open_out_bin dst in
  let buf = Bytes.create 65536 in
  let rec loop () =
    let n = input ic buf 0 (Bytes.length buf) in
    if n > 0 then begin
      output oc buf 0 n;
      loop ()
    end
  in
  loop ();
  close_in ic;
  close_out oc

let generate_projects ~project_in ~out_dir ~seed frames =
  let lines = read_lines project_in in
  let names = part_names lines in
  List.iter
    (fun part ->
       if not (List.mem part names) then
         failwith ("project has no cube part: " ^ part))
    (cube_parts_plain @ cube_parts_blink);
  List.iter
    (fun part ->
       if not (List.mem part names) then
         failwith ("project has no static part: " ^ part))
    [ "floor"; "softbox_l"; "softbox_r" ];
  (* The clip channel carries bone rotation only; per-frame
     transform= replaces it, so clip lines are dropped. *)
  let kept =
    List.filter
      (fun line ->
         not
           (starts_with line "clip=" || starts_with line "clipdecl="
           || starts_with line "clippose="))
      lines
  in
  if List.length kept = List.length lines then
    failwith "project declares no clip lines to replace";
  mkdir_p out_dir;
  let src_dir = Filename.dirname project_in in
  List.iter
    (fun asset ->
       let src = Filename.concat src_dir asset in
       if not (Sys.file_exists src) then
         failwith
           (Printf.sprintf
              "missing asset %s (run gen.ml in %s first)" src src_dir);
       copy_file src (Filename.concat out_dir asset))
    (declared_assets lines);
  List.iter
    (fun f ->
       let path =
         Filename.concat out_dir
           (Printf.sprintf "frame_%04d.humanoc" f.index)
       in
       let oc = open_out path in
       Printf.fprintf oc
         "# welcome fast animation frame %d (tools/welcome_anim.ml,\n\
          # seed %d): height=%.6f yaw=%.4f squash=%.6f width=%.6f\n\
          # blink=%.4f hop=%d spin=%b. Cube hierarchy flattened to\n\
          # transform= TRS; clip channel removed. Render drawn,\n\
          # no ray tracing: bob --fast (docs/FAST_PIPELINE.md s7).\n"
         f.index seed f.height f.yaw f.squash f.width f.blink
         f.hop_count f.spin;
       List.iter (fun line -> output_string oc (line ^ "\n")) kept;
       List.iter
         (fun part -> output_string oc (transform_line f part ^ "\n"))
         (cube_parts_plain @ cube_parts_blink);
       close_out oc)
    frames;
  let oc = open_out (Filename.concat out_dir "frames.tsv") in
  write_tsv oc frames;
  close_out oc

(* ---------- summary / key frames ---------- *)

let argmax frames key =
  List.fold_left
    (fun best f -> if key f > key best then f else best)
    (List.hd frames) frames

let argmin frames key =
  List.fold_left
    (fun best f -> if key f < key best then f else best)
    (List.hd frames) frames

let summarize frames events =
  let takeoffs =
    List.filter_map
      (function Takeoff (i, h, spin, target) -> Some (i, h, spin, target)
              | Landing _ -> None)
      events
  in
  let apex = argmax frames (fun f -> f.height) in
  let first_hop =
    List.filter (fun f -> f.hop_count = 1) frames
  in
  let first_apex = argmax first_hop (fun f -> f.height) in
  let blink_min = argmin frames (fun f -> f.blink) in
  let squash_min = argmin frames (fun f -> f.squash) in
  let squash_max = argmax frames (fun f -> f.squash) in
  Printf.printf
    "welcome_anim: %d frames, %d takeoffs (%s), apex frame %d \
     height %.4f (hop %d%s), first-hop apex frame %d height %.4f, \
     blink min %.3f frame %d, squash range %.4f (frame %d) .. \
     %.4f (frame %d)\n"
    (List.length frames) (List.length takeoffs)
    (String.concat ", "
       (List.map
          (fun (i, h, spin, target) ->
             Printf.sprintf "hop%d@%d%s->yaw%.1f" h i
               (if spin then "/spin" else "") target)
          takeoffs))
    apex.index apex.height apex.hop_count
    (if apex.spin then "/spin" else "")
    first_apex.index first_apex.height blink_min.blink
    blink_min.index squash_min.squash squash_min.index
    squash_max.squash squash_max.index

(* ---------- selftest ---------- *)

let failures = ref 0

let check name cond =
  if cond then Printf.printf "ok   %s\n" name
  else begin
    incr failures;
    Printf.printf "FAIL %s\n" name
  end

let approx a b tol = abs_float (a -. b) <= tol

let selftest () =
  let frames, events =
    simulate ~seed:20261231 ~camera_yaw:default_camera_yaw
      ~frames:360 ~fps:30.0
  in
  let takeoffs =
    List.filter_map
      (function Takeoff (i, h, spin, target) -> Some (i, h, spin, target)
              | Landing _ -> None)
      events
  in
  let landings =
    List.filter_map
      (function Landing (i, h, rest) -> Some (i, h, rest)
              | Takeoff _ -> None)
      events
  in
  check "360 frames sampled" (List.length frames = 360);
  check "at least 4 hops in 12 s (spin hop included)"
    (List.length takeoffs >= 4);
  (match takeoffs with
   | (i, h, spin, _) :: _ ->
       check "first take-off after the 1.0 s first rest"
         (h = 1 && not spin && i >= 29 && i <= 31)
   | [] -> check "first take-off exists" false);
  check "spin flag exactly on hops divisible by 4"
    (List.for_all (fun (_, h, spin, _) -> spin = (h mod 4 = 0)) takeoffs);
  check "target yaw within camera azimuth +-30 deg"
    (List.for_all
       (fun (_, _, _, target) ->
          abs_float (target -. default_camera_yaw) <= yaw_spread)
       takeoffs);
  check "drawn rest durations within 0.6..1.8 s"
    (List.for_all (fun (_, _, rest) -> rest >= rest_lo && rest <= rest_hi)
       landings);
  let hop_frames h = List.filter (fun f -> f.hop_count = h) frames in
  let apex1 = argmax (hop_frames 1) (fun f -> f.height) in
  check "normal hop apex height ~= 0.55 m"
    (apex1.height > 0.54 && apex1.height <= hop_height +. 1e-9);
  let spin_apex = argmax (hop_frames 4) (fun f -> f.height) in
  check "spin hop apex height ~= 1.1 m (double)"
    (spin_apex.height > 1.08 && spin_apex.height <= 1.1 +. 1e-9);
  let spin_yaw_max = argmax (hop_frames 4) (fun f -> f.yaw) in
  check "spin hop yaw sweeps through +360 deg"
    (spin_yaw_max.yaw > 300.0);
  check "height is 0 on every rest/crouch frame"
    (List.for_all (fun f -> f.airborne || f.height = 0.0) frames);
  check "volume preserved: width^2 * squash = 1"
    (List.for_all
       (fun f -> approx (f.width *. f.width *. f.squash) 1.0 1e-9)
       frames);
  let before_first =
    List.filter (fun f -> f.hop_count = 0) frames
  in
  let crouch_min = argmin before_first (fun f -> f.squash) in
  check "crouch dips squash toward 0.8 before first take-off"
    (crouch_min.squash < 0.92 && crouch_min.crouching);
  let squash_max = argmax frames (fun f -> f.squash) in
  check "take-off impulse stretches squash above 1.05"
    (squash_max.squash > 1.05);
  let squash_min = argmin frames (fun f -> f.squash) in
  check "landing impulse squashes below 0.85"
    (squash_min.squash < 0.85);
  let blink_min = argmin frames (fun f -> f.blink) in
  check "blink reaches the 0.1 floor band"
    (blink_min.blink >= blink_floor && blink_min.blink < 0.2);
  check "blink is 1 outside blink windows"
    (List.exists (fun f -> f.blink = 1.0) frames);
  (* dt clamp: one huge step equals one 1/30 step *)
  let s1 = sim_create ~seed:7 ~camera_yaw:default_camera_yaw in
  let s2 = sim_create ~seed:7 ~camera_yaw:default_camera_yaw in
  let f1, _ = sim_step s1 ~index:0 ~t:0.0 ~dt_raw:5.0 in
  let f2, _ = sim_step s2 ~index:0 ~t:0.0 ~dt_raw:max_dt in
  check "dt clamped to 1/30" (f1 = f2);
  (* determinism: same seed identical, other seed diverges *)
  let frames2, _ =
    simulate ~seed:20261231 ~camera_yaw:default_camera_yaw
      ~frames:360 ~fps:30.0
  in
  check "same seed reproduces the sequence exactly" (frames = frames2);
  let frames3, _ =
    simulate ~seed:1 ~camera_yaw:default_camera_yaw ~frames:360
      ~fps:30.0
  in
  check "different seed draws different rests/targets"
    (frames <> frames3);
  (* flattened transform shape *)
  let f =
    { index = 0; t = 0.0; height = 0.55; yaw = 90.0; squash = 0.8;
      width = 1.0 /. sqrt 0.8; blink = 0.1; airborne = true;
      crouching = false; hop_count = 1; spin = false }
  in
  check "body transform flattens height/yaw/squash"
    (transform_line f "body"
     = "transform=body;pos=0,0,0.550000;rot=0,0,90.000000;\
        scale=1.118034,1.118034,0.800000");
  check "eye transform blinks about the eye centre"
    (transform_line f "eye_l"
     = "transform=eye_l;pos=0,0,0.967600;rot=0,0,90.000000;\
        scale=1.118034,1.118034,0.080000");
  check "15 cube parts carry transforms, floor/softboxes none"
    (List.length cube_parts_plain + List.length cube_parts_blink = 15
     && not (List.mem "floor" (cube_parts_plain @ cube_parts_blink)));
  if !failures > 0 then begin
    Printf.printf "welcome_anim selftest: %d FAILURES\n" !failures;
    exit 1
  end else
    Printf.printf "welcome_anim selftest ok\n"

(* ---------- CLI ---------- *)

let usage () =
  prerr_endline
    "usage: ocaml tools/welcome_anim.ml [--selftest] [--frames N] \
     [--fps F] [--seed S] [--camera-yaw DEG] [--tsv PATH|-] \
     [--project-in P --out-dir D]";
  exit 2

let () =
  let frames_n = ref 360 in
  let fps = ref 30.0 in
  let seed = ref 20261231 in
  let camera_yaw = ref default_camera_yaw in
  let tsv = ref None in
  let project_in = ref None in
  let out_dir = ref None in
  let selftest_only = ref false in
  let args = Array.to_list Sys.argv |> List.tl in
  let rec parse = function
    | [] -> ()
    | "--selftest" :: rest -> selftest_only := true; parse rest
    | "--frames" :: v :: rest ->
        frames_n := int_of_string v; parse rest
    | "--fps" :: v :: rest -> fps := float_of_string v; parse rest
    | "--seed" :: v :: rest -> seed := int_of_string v; parse rest
    | "--camera-yaw" :: v :: rest ->
        camera_yaw := float_of_string v; parse rest
    | "--tsv" :: v :: rest -> tsv := Some v; parse rest
    | "--project-in" :: v :: rest -> project_in := Some v; parse rest
    | "--out-dir" :: v :: rest -> out_dir := Some v; parse rest
    | _ -> usage ()
  in
  (try parse args with Failure _ -> usage ());
  if !selftest_only then selftest ()
  else
    try begin
    let frames, events =
      simulate ~seed:!seed ~camera_yaw:!camera_yaw
        ~frames:!frames_n ~fps:!fps
    in
    summarize frames events;
    (match !tsv with
     | Some "-" -> write_tsv stdout frames
     | Some path ->
         let oc = open_out path in
         write_tsv oc frames;
         close_out oc;
         Printf.printf "welcome_anim: wrote %s\n" path
     | None -> ());
    match (!project_in, !out_dir) with
    | Some project, Some dir ->
        generate_projects ~project_in:project ~out_dir:dir
          ~seed:!seed frames;
        Printf.printf
          "welcome_anim: wrote %d frame projects + frames.tsv to %s\n"
          (List.length frames) dir
    | None, None -> ()
    | _ -> usage ()
    end
    with Failure msg ->
      prerr_endline ("welcome_anim: " ^ msg);
      exit 2
