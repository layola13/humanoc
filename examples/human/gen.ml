(* Parametric human (line 7, human domain): minimal real data
   pipeline pack/load/morph-blend for the mpfb2 CC0 data.

   What this is: base mesh + macro morph blending, baked into GLB
   parts (default format, AGENTS.md) for examples/human/human.humanoc.
   Two parameter sets (A/B) are built side by side in one scene so
   the macro difference is directly measurable in one frame.

   Data (CC0 only, read-only, never copied into this repo):
     $MPFB_DATA/3dobjs/base.obj                 (19,158 verts)
     $MPFB_DATA/targets/macrodetails/...        (macro corners)
     $MPFB_DATA/targets/breast/...              (breast family)
   Default $MPFB_DATA = ~/workspace/refs/mpfb2/src/mpfb/data.
   Only the `body` group of base.obj is emitted (helper/joint
   groups are rigging aids, not skin); morph deltas are indexed by
   original vertex number and applied before compaction.

   Macro semantics mirror crates/hb_domain/src/macro_solve.rt
   (the Rattle solver is the authority; this OCaml glue re-expresses
   its segment table + five combination families because hb_cli
   exposes no macro-solve command yet -- that wiring is the
   registered next step, see human.humanoc header). Solving =
   multilinear interpolation over the corner targets of the cell
   the parameter point falls in, per family; identity anchors
   (height/proportions centre, breast centre, baby corners)
   emit no file and their mass is reported, not renormalised.

   Parameters are adjustable without editing this file:
     HUMANOC_HUMAN_A="gender=0,age=0.5,muscle=0.15,weight=0.1,height=0.42"
     HUMANOC_HUMAN_B="gender=1,age=0.5,muscle=0.9,weight=0.9,height=0.62"
   Axes: gender age muscle weight height proportions cupsize
   firmness, each in [0,1]; race_african/race_asian/race_caucasian
   in [0,1] summing to 1. Unknown keys / out-of-range values fail
   loudly (no silent clamping).

   Coordinates: base.obj is decimetres, Y up, +Z front, origin at
   body centre. Scene frame is metres, Z up, front toward -Y
   (camera side, as in smoke): (x, y, z) -> (0.1x, -0.1z,
   0.1(y - ymin)) so feet stand on z=0. The map is a proper
   rotation + scale, so OBJ outward winding stays outward.
   tools/glb.ml then converts scene Z-up to glTF Y-up.

   Run (cwd = this directory; tools/humanoc.ml does that on every
   build/render):  ocaml gen.ml
   Generated .glb parts are gitignored (examples/*/*.glb). *)
#load "unix.cma";;
#use "../../tools/glb.ml";;

let fail fmt =
  Printf.ksprintf (fun msg -> prerr_endline ("human gen: " ^ msg); exit 1) fmt

(* ---------- parameters ---------- *)

type params = (string * float) list

let axes =
  [ "gender"; "age"; "muscle"; "weight"; "height"; "proportions";
    "cupsize"; "firmness"; "race_african"; "race_asian";
    "race_caucasian" ]

let default_params : params =
  [ ("gender", 0.5); ("age", 0.5); ("muscle", 0.5); ("weight", 0.5);
    ("height", 0.5); ("proportions", 0.5); ("cupsize", 0.5);
    ("firmness", 0.5); ("race_african", 0.); ("race_asian", 0.);
    ("race_caucasian", 1.) ]

let get (p : params) key = List.assoc key p

let parse_params what (base : params) text : params =
  let p = ref base in
  List.iter
    (fun item ->
       if item = "" then fail "%s: empty item in %S" what text;
       match String.split_on_char '=' item with
       | [ key; value ] ->
           if not (List.mem key axes) then
             fail "%s: unknown macro axis %S (known: %s)" what key
               (String.concat " " axes);
           let v =
             try float_of_string value
             with _ -> fail "%s: bad number for %s: %S" what key value
           in
           if classify_float v = FP_nan || classify_float v = FP_infinite
              || v < 0. || v > 1. then
             fail "%s: %s=%g out of [0,1] (never clamped silently)"
               what key v;
           p := (key, v) :: List.remove_assoc key !p
       | _ -> fail "%s: want key=value items, got %S" what item)
    (String.split_on_char ',' text);
  let race_sum =
    get !p "race_african" +. get !p "race_asian"
    +. get !p "race_caucasian"
  in
  if abs_float (race_sum -. 1.) > 0.001 then
    fail "%s: race mix sums to %g, must be 1" what race_sum;
  !p

let params_of_env what env preset : params =
  let p = parse_params what default_params preset in
  match Sys.getenv_opt env with
  | None -> p
  | Some text -> parse_params (what ^ " $" ^ env) p text

let show_params (p : params) =
  String.concat " "
    (List.map (fun k -> Printf.sprintf "%s=%.3g" k (get p k)) axes)

(* ---------- macro solve (mirror of hb_domain macro_solve.rt) --- *)

(* Anchor segments transcribed from the CC0 macro.json data table,
   same values as hb_domain::macro_solve (authority). *)
let segments = function
  | "gender" -> [ (-0.01, 1.01, "female", "male") ]
  | "age" ->
      [ (-0.01, 0.1874998, "baby", "child");
        (0.1874999, 0.49998, "child", "young");
        (0.49999, 1.01, "young", "old") ]
  | "muscle" ->
      [ (-0.01, 0.49998, "minmuscle", "averagemuscle");
        (0.49999, 1.01, "averagemuscle", "maxmuscle") ]
  | "weight" ->
      [ (-0.01, 0.49998, "minweight", "averageweight");
        (0.49999, 1.01, "averageweight", "maxweight") ]
  | "height" ->
      [ (-0.01, 0.49, "minheight", ""); (0.51, 1.01, "", "maxheight") ]
  | "proportions" ->
      [ (-0.01, 0.4999, "uncommonproportions", "");
        (0.5, 1.01, "", "idealproportions") ]
  | "cupsize" ->
      [ (-0.01, 0.49998, "mincup", "averagecup");
        (0.49999, 1.01, "averagecup", "maxcup") ]
  | "firmness" ->
      [ (-0.01, 0.4998, "minfirmness", "averagefirmness");
        (0.4999, 1.01, "averagefirmness", "maxfirmness") ]
  | other -> fail "no segments for axis %S" other

(* Split one axis value over its neighbouring anchors; weights sum
   to 1. "" label = identity (no target file). Micro-gaps between
   segments sharing a non-empty anchor take that anchor at 1;
   wide centre gaps (height/proportions) are pure identity. *)
let axis_weights axis value : (string * float) list =
  let rec go prev = function
    | [] -> [ ("", 1.) ]
    | (lowest, highest, low, high) :: rest ->
        if value < lowest then
          match prev with
          | Some (_, _, _, prev_high)
            when prev_high <> "" && prev_high = low ->
              [ (low, 1.) ]
          | _ -> [ ("", 1.) ]
        else if value <= highest then begin
          let t = (value -. lowest) /. (highest -. lowest) in
          let t = max 0. (min 1. t) in
          let out =
            (if 1. -. t > 0. then [ (low, 1. -. t) ] else [])
            @ (if t > 0. then [ (high, t) ] else [])
          in
          if out = [] then [ ("", 1.) ] else out
        end
        else go (Some (lowest, highest, low, high)) rest
  in
  go None (segments axis)

(* Cartesian product of per-axis anchor weights. *)
let corners (axes_weights : (string * float) list list)
    : (string list * float) list =
  List.fold_left
    (fun rows weights ->
       List.concat_map
         (fun (labels, w) ->
            List.map (fun (label, aw) -> (labels @ [ label ], w *. aw))
              weights)
         rows)
    [ ([], 1.) ] axes_weights

type solved = {
  targets : (string * string * float) list; (* family, relpath, weight *)
  identity_mass : (string * float) list;
}

let solve (p : params) : solved =
  let aw axis = axis_weights axis (get p axis) in
  let gender = aw "gender" and age = aw "age" and muscle = aw "muscle"
  and weight = aw "weight" and height = aw "height"
  and proportions = aw "proportions" and cupsize = aw "cupsize"
  and firmness = aw "firmness" in
  let targets = ref [] and identity = ref [] in
  let emit family rows name_of =
    let id_mass = ref 0. in
    List.iter
      (fun (labels, w) ->
         if w > 0. then
           match name_of labels with
           | Some relpath -> targets := (family, relpath, w) :: !targets
           | None -> id_mass := !id_mass +. w)
      rows;
    identity := (family, !id_mass) :: !identity
  in
  let join parts = String.concat "-" parts in
  (* 1. race x gender x age *)
  emit "racegenderage"
    (corners
       [ [ ("african", get p "race_african");
           ("asian", get p "race_asian");
           ("caucasian", get p "race_caucasian") ];
         gender; age ])
    (fun labels ->
       Some ("targets/macrodetails/" ^ join labels ^ ".target.gz"));
  (* 2. universal gender x age x muscle x weight *)
  emit "genderagemuscleweight"
    (corners [ gender; age; muscle; weight ])
    (fun labels ->
       Some
         ("targets/macrodetails/universal-" ^ join labels
          ^ ".target.gz"));
  (* 3. + proportions (identity at centre / baby) *)
  emit "genderagemuscleweightproportions"
    (corners [ gender; age; muscle; weight; proportions ])
    (fun labels ->
       match labels with
       | [ _; age_l; _; _; prop_l ] when prop_l = "" || age_l = "baby" ->
           None
       | _ ->
           Some
             ("targets/macrodetails/proportions/" ^ join labels
              ^ ".target.gz"));
  (* 4. + height (identity at centre) *)
  emit "genderagemuscleweightheight"
    (corners [ gender; age; muscle; weight; height ])
    (fun labels ->
       match labels with
       | [ _; _; _; _; "" ] -> None
       | _ ->
           Some
             ("targets/macrodetails/height/" ^ join labels
              ^ ".target.gz"));
  (* 5. breast, female share only (identity: baby, centre corner) *)
  let female_share =
    match List.assoc_opt "female" gender with
    | Some w -> w
    | None -> 0.
  in
  let rows =
    List.map
      (fun (labels, w) -> (labels, w *. female_share))
      (corners [ age; muscle; weight; cupsize; firmness ])
  in
  emit "genderagemuscleweightcupsizefirmness" rows (fun labels ->
      match labels with
      | [ "baby"; _; _; _; _ ]
      | [ _; _; _; "averagecup"; "averagefirmness" ] -> None
      | _ -> Some ("targets/breast/female-" ^ join labels ^ ".target.gz"));
  (* Male share is identity for the breast family (accounted). *)
  identity :=
    List.map
      (fun (family, mass) ->
         if family = "genderagemuscleweightcupsizefirmness" then
           (family, mass +. (1. -. female_share))
         else (family, mass))
      !identity;
  { targets = List.rev !targets; identity_mass = List.rev !identity }

(* ---------- CC0 data loading ---------- *)

let data_dir () =
  match Sys.getenv_opt "MPFB_DATA" with
  | Some dir when dir <> "" -> dir
  | _ ->
      (match Sys.getenv_opt "HOME" with
       | Some home -> home ^ "/workspace/refs/mpfb2/src/mpfb/data"
       | None -> fail "set $MPFB_DATA to the mpfb2 CC0 data directory")

let require_file path =
  if not (Sys.file_exists path) then
    fail "CC0 data file missing: %s (set $MPFB_DATA; data is \
          read-only reference, not vendored)" path

(* Base mesh: flat vertex array (dm) + body-group quad faces. *)
let load_base dir =
  let path = dir ^ "/3dobjs/base.obj" in
  require_file path;
  let ic = open_in path in
  let verts = ref [] and faces = ref [] and group = ref "" in
  (try
     while true do
       let line = input_line ic in
       match String.split_on_char ' ' line with
       | [ "v"; x; y; z ] ->
           verts :=
             (float_of_string x, float_of_string y, float_of_string z)
             :: !verts
       | [ "g"; name ] -> group := name
       | "f" :: corners when !group = "body" ->
           let idx =
             List.map
               (fun corner ->
                  match String.split_on_char '/' corner with
                  | v :: _ -> int_of_string v - 1
                  | [] -> fail "%s: bad face corner %S" path corner)
               corners
           in
           (match idx with
            | [ a; b; c; d ] -> faces := (a, b, c, d) :: !faces
            | _ -> fail "%s: body face is not a quad: %s" path line)
       | _ -> ()
     done
   with End_of_file -> ());
  close_in ic;
  let verts = Array.of_list (List.rev !verts) in
  let faces = List.rev !faces in
  (* Topology contract mpfb-base/1 pins these counts. *)
  if Array.length verts <> 19158 then
    fail "%s: %d verts, topology mpfb-base/1 pins 19158" path
      (Array.length verts);
  if List.length faces <> 13378 then
    fail "%s: %d body faces, expected 13378" path (List.length faces);
  List.iter
    (fun (a, b, c, d) ->
       List.iter
         (fun i ->
            if i < 0 || i >= Array.length verts then
              fail "%s: face index %d out of range" path i)
         [ a; b; c; d ])
    faces;
  (verts, faces)

(* Apply one .target.gz (sparse "idx dx dy dz" lines, dm) scaled by
   [weight] onto the flat working vertex array. Decompression is
   the system gzip as a filter process; a missing/corrupt target
   fails loudly with its path. *)
let apply_target dir relpath weight (work : float array) =
  let path = dir ^ "/" ^ relpath in
  require_file path;
  let ic =
    try Unix.open_process_args_in "gzip" [| "gzip"; "-dc"; path |]
    with Unix.Unix_error (err, _, _) ->
      fail "cannot spawn gzip for %s: %s" path (Unix.error_message err)
  in
  let applied = ref 0 in
  (try
     while true do
       let line = input_line ic in
       if line <> "" then
         match
           List.filter (fun s -> s <> "") (String.split_on_char ' ' line)
         with
         | [ idx; dx; dy; dz ] ->
             let i =
               try int_of_string idx
               with _ -> fail "%s: bad target line %S" path line
             in
             if i < 0 || 3 * i + 2 >= Array.length work then
               fail "%s: target vertex %d out of range" path i;
             let d s =
               try float_of_string s
               with _ -> fail "%s: bad target line %S" path line
             in
             work.(3 * i) <- work.(3 * i) +. weight *. d dx;
             work.(3 * i + 1) <- work.(3 * i + 1) +. weight *. d dy;
             work.(3 * i + 2) <- work.(3 * i + 2) +. weight *. d dz;
             incr applied
         | _ -> fail "%s: bad target line %S" path line
     done
   with End_of_file -> ());
  (match Unix.close_process_in ic with
   | Unix.WEXITED 0 -> ()
   | Unix.WEXITED n -> fail "gzip -dc %s exited %d" path n
   | Unix.WSIGNALED s -> fail "gzip -dc %s killed by signal %d" path s
   | Unix.WSTOPPED s -> fail "gzip -dc %s stopped %d" path s);
  !applied

(* ---------- variant build ---------- *)

let build_variant dir base_verts faces label preset env offset_x out =
  let p = params_of_env label env preset in
  let solution = solve p in
  let n = Array.length base_verts in
  let work = Array.make (3 * n) 0. in
  Array.iteri
    (fun i (x, y, z) ->
       work.(3 * i) <- x;
       work.(3 * i + 1) <- y;
       work.(3 * i + 2) <- z)
    base_verts;
  let delta_lines = ref 0 in
  List.iter
    (fun (_family, relpath, w) ->
       delta_lines := !delta_lines + apply_target dir relpath w work)
    solution.targets;
  (* Compact to body-referenced vertices, remap faces. *)
  let remap = Array.make n (-1) in
  let order = ref [] and next = ref 0 in
  let intern i =
    if remap.(i) < 0 then begin
      remap.(i) <- !next;
      incr next;
      order := i :: !order
    end;
    remap.(i)
  in
  let quads =
    List.map
      (fun (a, b, c, d) -> (intern a, intern b, intern c, intern d))
      faces
  in
  let order = Array.of_list (List.rev !order) in
  let ymin =
    Array.fold_left
      (fun acc i -> min acc work.(3 * i + 1))
      infinity order
  in
  (* Scene frame: metres, Z up, front -Y, feet on z=0. *)
  let pos =
    Array.map
      (fun i ->
         (0.1 *. work.(3 * i) +. offset_x,
          -0.1 *. work.(3 * i + 2),
          0.1 *. (work.(3 * i + 1) -. ymin)))
      order
  in
  let triangles =
    List.concat_map
      (fun (a, b, c, d) -> [ (a, b, c); (a, c, d) ]) quads
  in
  (* Smooth normals: accumulate face crosses, normalise. *)
  let normals = Array.make (Array.length pos) (0., 0., 0.) in
  let sub (a, b, c) (d, e, f) = (a -. d, b -. e, c -. f) in
  let cross (a, b, c) (d, e, f) =
    (b *. f -. c *. e, c *. d -. a *. f, a *. e -. b *. d)
  in
  List.iter
    (fun (a, b, c) ->
       let cr = cross (sub pos.(b) pos.(a)) (sub pos.(c) pos.(a)) in
       List.iter
         (fun i ->
            let (x, y, z) = normals.(i) in
            let (cx, cy, cz) = cr in
            normals.(i) <- (x +. cx, y +. cy, z +. cz))
         [ a; b; c ])
    triangles;
  let degenerate = ref 0 in
  let vertices =
    Array.to_list
      (Array.mapi
         (fun i p ->
            let (x, y, z) = normals.(i) in
            let len = sqrt (x *. x +. y *. y +. z *. z) in
            let normal =
              if len < 1e-12 then begin
                incr degenerate;
                (0., -1., 0.)
              end
              else (x /. len, y /. len, z /. len)
            in
            (p, normal))
         pos)
  in
  (* Measurable stats: bbox (m) + signed volume (m^3). *)
  let bbox axis =
    Array.fold_left
      (fun (lo, hi) p ->
         let v = axis p in
         (min lo v, max hi v))
      (infinity, neg_infinity) pos
  in
  let (xlo, xhi) = bbox (fun (x, _, _) -> x) in
  let (ylo, yhi) = bbox (fun (_, y, _) -> y) in
  let (zlo, zhi) = bbox (fun (_, _, z) -> z) in
  let volume =
    List.fold_left
      (fun acc (a, b, c) ->
         let (ax, ay, az) = pos.(a) in
         let (bx, by, bz) = pos.(b) in
         let (cx, cy, cz) = pos.(c) in
         acc
         +. (ax *. (by *. cz -. bz *. cy)
             -. ay *. (bx *. cz -. bz *. cx)
             +. az *. (bx *. cy -. by *. cx))
            /. 6.)
      0. triangles
  in
  Glb.write out vertices triangles;
  Printf.printf
    "human %s: %s\n  targets=%d delta_lines=%d identity=[%s]\n  \
     verts=%d tris=%d degenerate_normals=%d\n  bbox x[%.3f,%.3f] \
     y[%.3f,%.3f] z[%.3f,%.3f] height=%.3f width=%.3f depth=%.3f \
     volume=%.4f -> %s\n%!"
    label (show_params p)
    (List.length solution.targets) !delta_lines
    (String.concat " "
       (List.map
          (fun (f, m) -> Printf.sprintf "%s=%.3f" f m)
          solution.identity_mass))
    (Array.length pos) (List.length triangles) !degenerate
    xlo xhi ylo yhi zlo zhi (zhi -. zlo) (xhi -. xlo) (yhi -. ylo)
    volume out

let () =
  let dir = data_dir () in
  let base_verts, faces = load_base dir in
  (* A: female, young, light/slim, short. B: male, young,
     heavy/muscled, tall. Same age/race/proportions so the
     gender+muscle+weight+height contrast is what shows. Height
     stays near the identity centre on purpose: the CC0 height
     corners are extremes (minheight head dy=-3.68 dm,
     maxheight +7.21 dm), so height=0.15/0.9 would build a
     1.36 m / 2.31 m pair (measured), not plausible adults. *)
  build_variant dir base_verts faces "A"
    "gender=0,age=0.5,muscle=0.15,weight=0.1,height=0.42"
    "HUMANOC_HUMAN_A" (-0.65) "human_a.glb";
  build_variant dir base_verts faces "B"
    "gender=1,age=0.5,muscle=0.9,weight=0.9,height=0.62"
    "HUMANOC_HUMAN_B" 0.65 "human_b.glb";
  Glb.write_box "ground.glb" (0., 0., -0.01) (6., 6., 0.02) 0.
