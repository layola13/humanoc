(* Generator for examples/gltf_gltf_extension_blend_graph:
   Bevy examples/gltf/gltf_extension_blend_graph.rs
   (MIT/Apache-2.0 bevy) plays the Fox.glb "Run" clip via
   a GltfExtensionHandler-built BlendGraph (footstep
   particle events) over a green plane srgb(0.3,0.5,0.3)
   (500000x500000), camera (100,100,150)->(0,20,0) in
   Fox centimetre units, ambient 2000, directional
   light 10000 lux.

   2026-12-30 true-asset redo: the real Fox.glb (model
   PixelMannen CC0-1.0; rigging/animation tomkranis
   CC-BY-4.0; glTF conversion AsoboStudio and scurest
   CC-BY-4.0; credit in docs/GLTF_ASSETS.md) is fetched
   pinned+verified (tools/bevy_asset.ml), never
   committed.
   2026-12-31 detail line C run-pose bake (same method
   as animated_mesh line1): bob load() imports neither
   skin nor clip, so this generator parses the pinned
   Fox.glb, samples animation 2 "Run" (verified by
   name; LINEAR channels, quaternion slerp) at
   t = 0.30 s of the 1.158 s cycle, evaluates the node
   TRS hierarchy, skins all vertices with
   JOINTS_0/WEIGHTS_0 and inverse bind matrices, and
   writes fox_run.glb: same mesh in true run pose,
   original TEXCOORD_0, embedded texture/material/
   sampler verbatim (generated, gitignored, no proxy).
   Footstep particle events approximated as small pale
   dust puffs at ground level trailing the paws
   (dust*.glb, alpha in .humanoc); event timing itself
   has no offline surface.
   BLOCKED, not faked: continuous run cycle over the
   150-frame video (one baked representative frame),
   GltfExtensionHandler hooks, labeled BlendGraph
   asset, AnimationToPlay.
   Run: (cd examples/gltf_gltf_extension_blend_graph
   && ocaml gen.ml) *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/bevy_asset.ml";;

(* --- minimal JSON parser (Fox.glb JSON chunk) --- *)
type json =
  | JNull | JBool of bool | JNum of float | JStr of string
  | JArr of json list | JObj of (string * json) list

let parse_json s =
  let i = ref 0 in
  let n = String.length s in
  let ws () =
    while !i < n
          && (s.[!i] = ' ' || s.[!i] = '\n' || s.[!i] = '\t'
              || s.[!i] = '\r')
    do incr i done
  in
  let rec value () =
    ws ();
    match s.[!i] with
    | '{' ->
        incr i; ws ();
        if s.[!i] = '}' then (incr i; JObj [])
        else
          let rec fields acc =
            ws ();
            let k = match value () with JStr k -> k | _ -> failwith "json key" in
            ws (); if s.[!i] <> ':' then failwith "json :"; incr i;
            let v = value () in
            ws ();
            match s.[!i] with
            | ',' -> incr i; fields ((k, v) :: acc)
            | '}' -> incr i; JObj (List.rev ((k, v) :: acc))
            | _ -> failwith "json obj"
          in
          fields []
    | '[' ->
        incr i; ws ();
        if s.[!i] = ']' then (incr i; JArr [])
        else
          let rec items acc =
            let v = value () in
            ws ();
            match s.[!i] with
            | ',' -> incr i; items (v :: acc)
            | ']' -> incr i; JArr (List.rev (v :: acc))
            | _ -> failwith "json arr"
          in
          items []
    | '"' ->
        incr i;
        let b = Buffer.create 32 in
        while s.[!i] <> '"' do
          if s.[!i] = '\\' then begin
            incr i;
            Buffer.add_char b
              (match s.[!i] with 'n' -> '\n' | 't' -> '\t' | c -> c)
          end else Buffer.add_char b s.[!i];
          incr i
        done;
        incr i; JStr (Buffer.contents b)
    | 't' -> i := !i + 4; JBool true
    | 'f' -> i := !i + 5; JBool false
    | 'n' -> i := !i + 4; JNull
    | _ ->
        let start = !i in
        while !i < n
              && (let c = s.[!i] in
                  (c >= '0' && c <= '9') || c = '-' || c = '+'
                  || c = '.' || c = 'e' || c = 'E')
        do incr i done;
        JNum (float_of_string (String.sub s start (!i - start)))
  in
  value ()

let jget j k =
  match j with
  | JObj fs -> (try List.assoc k fs with Not_found -> JNull)
  | _ -> JNull
let jarr = function JArr l -> l | _ -> []
let jstr = function JStr s -> s | _ -> ""
let jnum = function JNum f -> f | _ -> 0.
let jnums j = List.map jnum (jarr j)
let jint j = int_of_float (jnum j)

(* --- 4x4 matrices, column-major like glTF --- *)
type mat = float array

let mat_ident () =
  [| 1.;0.;0.;0.; 0.;1.;0.;0.; 0.;0.;1.;0.; 0.;0.;0.;1. |]
let mat_mul a b =
  let r = Array.make 16 0. in
  for c = 0 to 3 do
    for row = 0 to 3 do
      let s = ref 0. in
      for k = 0 to 3 do
        s := !s +. (a.((k * 4) + row) *. b.((c * 4) + k))
      done;
      r.((c * 4) + row) <- !s
    done
  done;
  r
let mat_point m (x, y, z) =
  ( (m.(0) *. x) +. (m.(4) *. y) +. (m.(8) *. z) +. m.(12),
    (m.(1) *. x) +. (m.(5) *. y) +. (m.(9) *. z) +. m.(13),
    (m.(2) *. x) +. (m.(6) *. y) +. (m.(10) *. z) +. m.(14) )
let mat_trs t q s =
  let (x, y, z, w) =
    match q with [ x; y; z; w ] -> (x, y, z, w) | _ -> (0., 0., 0., 1.)
  in
  let (sx, sy, sz) =
    match s with [ a; b; c ] -> (a, b, c) | _ -> (1., 1., 1.)
  in
  let (tx, ty, tz) =
    match t with [ a; b; c ] -> (a, b, c) | _ -> (0., 0., 0.)
  in
  let r =
    [| 1. -. (2. *. ((y *. y) +. (z *. z)));
       2. *. ((x *. y) +. (z *. w));
       2. *. ((x *. z) -. (y *. w)); 0.;
       2. *. ((x *. y) -. (z *. w));
       1. -. (2. *. ((x *. x) +. (z *. z)));
       2. *. ((y *. z) +. (x *. w)); 0.;
       2. *. ((x *. z) +. (y *. w));
       2. *. ((y *. z) -. (x *. w));
       1. -. (2. *. ((x *. x) +. (y *. y))); 0.;
       0.; 0.; 0.; 1. |]
  in
  r.(0) <- r.(0) *. sx; r.(1) <- r.(1) *. sx; r.(2) <- r.(2) *. sx;
  r.(4) <- r.(4) *. sy; r.(5) <- r.(5) *. sy; r.(6) <- r.(6) *. sy;
  r.(8) <- r.(8) *. sz; r.(9) <- r.(9) *. sz; r.(10) <- r.(10) *. sz;
  r.(12) <- tx; r.(13) <- ty; r.(14) <- tz;
  r

let read_all path =
  let ic = open_in_bin path in
  let n = in_channel_length ic in
  let s = really_input_string ic n in
  close_in ic; s
let u32le s o =
  Char.code s.[o] lor (Char.code s.[o + 1] lsl 8)
  lor (Char.code s.[o + 2] lsl 16) lor (Char.code s.[o + 3] lsl 24)
let f32le s o = Int32.float_of_bits (Int32.of_int (u32le s o))

(* Representative run frame: t in seconds into the Run cycle. *)
let run_t = 0.30

let () =
  Hb_geometry.box_scene "ground.glb" (0., 0., -0.025) (400., 400., 0.05) 0.;
  (* Footstep dust puffs trailing the run pose at ground
     level (scene Z-up metres; fox scaled 0.01, head
     toward -x in frame, trail behind +x paws). *)
  Hb_geometry.sphere_scene "dust1.glb" (0.05, 0.38, 0.025) 0.03 20 14;
  Hb_geometry.sphere_scene "dust2.glb" (0.22, 0.30, 0.02) 0.04 20 14;
  Hb_geometry.sphere_scene "dust3.glb" (0.40, 0.24, 0.018) 0.05 20 14;
  Hb_geometry.sphere_scene "dust4.glb" (-0.45, -0.05, 0.02) 0.03 20 14;
  Bevy_asset.fetch "assets/models/animated"
    [ ("Fox.glb", 162852, "bb9a8a062c578f4e7531a979ab7d922d") ];
  let s = read_all "Fox.glb" in
  if String.sub s 0 4 <> "glTF" then failwith "Fox.glb: bad magic";
  let jl = u32le s 12 in
  let root = parse_json (String.sub s 20 jl) in
  let bin_off = 20 + jl + 8 in
  let bvs = Array.of_list (jarr (jget root "bufferViews")) in
  let bv_off i = jint (jget bvs.(i) "byteOffset") in
  let bv_len i = jint (jget bvs.(i) "byteLength") in
  let accs = Array.of_list (jarr (jget root "accessors")) in
  let acc_off i =
    bin_off + bv_off (jint (jget accs.(i) "bufferView"))
    + jint (jget accs.(i) "byteOffset")
  in
  let acc_count i = jint (jget accs.(i) "count") in
  let acc_floats i comp =
    let o = acc_off i in
    Array.init (acc_count i * comp) (fun k -> f32le s (o + (k * 4)))
  in
  (* Node TRS, mutable so the clip can override channels. *)
  let nodes = Array.of_list (jarr (jget root "nodes")) in
  let nn = Array.length nodes in
  let parent = Array.make nn (-1) in
  Array.iteri
    (fun i nd ->
       List.iter (fun c -> parent.(jint c) <- i) (jarr (jget nd "children")))
    nodes;
  let trans = Array.init nn (fun i -> jnums (jget nodes.(i) "translation")) in
  let rot = Array.init nn (fun i -> jnums (jget nodes.(i) "rotation")) in
  let scl = Array.init nn (fun i -> jnums (jget nodes.(i) "scale")) in
  (* Sample animation 2; fail loudly if it is not "Run". *)
  let anims = jarr (jget root "animations") in
  let anim = List.nth anims 2 in
  if jstr (jget anim "name") <> "Run" then
    failwith "Fox.glb: animation 2 is not Run";
  let samplers = Array.of_list (jarr (jget anim "samplers")) in
  let lerp a b u = a +. ((b -. a) *. u) in
  let slerp (x0, y0, z0, w0) (x1, y1, z1, w1) u =
    let d = (x0 *. x1) +. (y0 *. y1) +. (z0 *. z1) +. (w0 *. w1) in
    let (x1, y1, z1, w1, d) =
      if d < 0. then (-.x1, -.y1, -.z1, -.w1, -.d) else (x1, y1, z1, w1, d)
    in
    if d > 0.9995 then
      let q = (lerp x0 x1 u, lerp y0 y1 u, lerp z0 z1 u, lerp w0 w1 u) in
      let (a, b, c, e) = q in
      let l = sqrt ((a *. a) +. (b *. b) +. (c *. c) +. (e *. e)) in
      (a /. l, b /. l, c /. l, e /. l)
    else
      let th = acos d in
      let st = sin th in
      let a = sin ((1. -. u) *. th) /. st in
      let b = sin (u *. th) /. st in
      ( (a *. x0) +. (b *. x1), (a *. y0) +. (b *. y1),
        (a *. z0) +. (b *. z1), (a *. w0) +. (b *. w1) )
  in
  List.iter
    (fun ch ->
       let smp = samplers.(jint (jget ch "sampler")) in
       (match jget smp "interpolation" with
        | JNull -> ()
        | JStr "LINEAR" -> ()
        | _ -> failwith "Fox.glb Run: non-LINEAR interpolation");
       let times = acc_floats (jint (jget smp "input")) 1 in
       let nk = Array.length times in
       if run_t < times.(0) || run_t > times.(nk - 1) then
         failwith "run_t outside Run cycle";
       let k = ref 0 in
       while !k < nk - 2 && times.(!k + 1) < run_t do incr k done;
       let u =
         (run_t -. times.(!k)) /. (times.(!k + 1) -. times.(!k))
       in
       let node = jint (jget (jget ch "target") "node") in
       match jstr (jget (jget ch "target") "path") with
       | "translation" ->
           let v = acc_floats (jint (jget smp "output")) 3 in
           trans.(node) <-
             [ lerp v.(!k * 3) v.((!k + 1) * 3) u;
               lerp v.((!k * 3) + 1) v.(((!k + 1) * 3) + 1) u;
               lerp v.((!k * 3) + 2) v.(((!k + 1) * 3) + 2) u ]
       | "rotation" ->
           let v = acc_floats (jint (jget smp "output")) 4 in
           let q0 =
             (v.(!k * 4), v.((!k * 4) + 1), v.((!k * 4) + 2),
              v.((!k * 4) + 3))
           in
           let q1 =
             (v.((!k + 1) * 4), v.(((!k + 1) * 4) + 1),
              v.(((!k + 1) * 4) + 2), v.(((!k + 1) * 4) + 3))
           in
           let (x, y, z, w) = slerp q0 q1 u in
           rot.(node) <- [ x; y; z; w ]
       | p -> failwith ("Fox.glb Run: unsupported path " ^ p))
    (jarr (jget anim "channels"));
  (* Global node matrices under the sampled pose. *)
  let global = Array.make nn (mat_ident ()) in
  let done_ = Array.make nn false in
  let rec compute i =
    if not done_.(i) then begin
      let local = mat_trs trans.(i) rot.(i) scl.(i) in
      global.(i) <-
        if parent.(i) < 0 then local
        else (compute parent.(i); mat_mul global.(parent.(i)) local);
      done_.(i) <- true
    end
  in
  Array.iteri (fun i _ -> compute i) nodes;
  (* Skin: joints + inverse bind matrices from the asset. *)
  let mesh = List.hd (jarr (jget root "meshes")) in
  let prim = List.hd (jarr (jget mesh "primitives")) in
  let attrs = jget prim "attributes" in
  let pos_acc = jint (jget attrs "POSITION") in
  let uv_acc = jint (jget attrs "TEXCOORD_0") in
  let joint_acc = jint (jget attrs "JOINTS_0") in
  let weight_acc = jint (jget attrs "WEIGHTS_0") in
  let skin = List.hd (jarr (jget root "skins")) in
  let joints = List.map jint (jarr (jget skin "joints")) in
  let ibm_acc = jint (jget skin "inverseBindMatrices") in
  let ibm_off = acc_off ibm_acc in
  let skin_mats =
    Array.of_list
      (List.mapi
         (fun ji node ->
            let ibm =
              Array.init 16 (fun k -> f32le s (ibm_off + (ji * 64) + (k * 4)))
            in
            mat_mul global.(node) ibm)
         joints)
  in
  let nv = acc_count pos_acc in
  let pos_off = acc_off pos_acc in
  let joint_off = acc_off joint_acc in
  let weight_off = acc_off weight_acc in
  let positions = Array.make (nv * 3) 0. in
  let mins = [| infinity; infinity; infinity |] in
  let maxs = [| neg_infinity; neg_infinity; neg_infinity |] in
  for i = 0 to nv - 1 do
    let p =
      (f32le s (pos_off + (i * 12)), f32le s (pos_off + (i * 12) + 4),
       f32le s (pos_off + (i * 12) + 8))
    in
    let acc_v = ref (0., 0., 0.) in
    let wsum = ref 0. in
    for k = 0 to 3 do
      let j =
        Char.code s.[joint_off + (i * 8) + (k * 2)]
        lor (Char.code s.[joint_off + (i * 8) + (k * 2) + 1] lsl 8)
      in
      let w = f32le s (weight_off + (i * 16) + (k * 4)) in
      if w > 0. then begin
        if j >= Array.length skin_mats then failwith "joint index range";
        wsum := !wsum +. w;
        let (x, y, z) = mat_point skin_mats.(j) p in
        let (ax, ay, az) = !acc_v in
        acc_v := (ax +. (w *. x), ay +. (w *. y), az +. (w *. z))
      end
    done;
    if abs_float (!wsum -. 1.) > 0.01 then
      failwith "skin weights do not sum to 1";
    let (x, y, z) = !acc_v in
    positions.(i * 3) <- x;
    positions.((i * 3) + 1) <- y;
    positions.((i * 3) + 2) <- z;
    List.iteri
      (fun a v ->
         if v < mins.(a) then mins.(a) <- v;
         if v > maxs.(a) then maxs.(a) <- v)
      [ x; y; z ]
  done;
  (* Write fox_run.glb: skinned positions + original UV bytes +
     original embedded texture/material/sampler. *)
  let uv_bytes =
    String.sub s (acc_off uv_acc) (nv * 8)
  in
  let img = List.hd (jarr (jget root "images")) in
  let img_bv = jint (jget img "bufferView") in
  let img_bytes = String.sub s (bin_off + bv_off img_bv) (bv_len img_bv) in
  let bin = Buffer.create 65536 in
  let add_f32 v =
    let bits = Int32.bits_of_float v in
    for i = 0 to 3 do
      Buffer.add_char bin
        (Char.chr
           (Int32.to_int
              (Int32.logand (Int32.shift_right_logical bits (8 * i)) 0xffl)))
    done
  in
  Array.iter add_f32 positions;
  let pos_len = Buffer.length bin in
  Buffer.add_string bin uv_bytes;
  let uv_len = Buffer.length bin - pos_len in
  Buffer.add_string bin img_bytes;
  let img_len = Buffer.length bin - pos_len - uv_len in
  while Buffer.length bin mod 4 <> 0 do Buffer.add_char bin '\000' done;
  let bin_len = Buffer.length bin in
  let copyright = jstr (jget (jget root "asset") "copyright") in
  let json =
    Printf.sprintf
      "{\"asset\":{\"copyright\":%S,\"version\":\"2.0\",\
       \"generator\":\"humanoc gltf_gltf_extension_blend_graph gen.ml Run bake\"},\
       \"scene\":0,\"scenes\":[{\"nodes\":[0]}],\
       \"nodes\":[{\"name\":\"fox\",\"mesh\":0}],\
       \"meshes\":[{\"name\":\"fox1\",\"primitives\":[{\"attributes\":\
       {\"POSITION\":0,\"TEXCOORD_0\":1},\"material\":0}]}],\
       \"materials\":[{\"name\":\"fox_material\",\
       \"pbrMetallicRoughness\":{\"baseColorTexture\":{\"index\":0},\
       \"metallicFactor\":0,\"roughnessFactor\":0.58}}],\
       \"textures\":[{\"sampler\":0,\"source\":0}],\
       \"samplers\":[{\"magFilter\":9729,\"minFilter\":9987}],\
       \"images\":[{\"mimeType\":\"image/png\",\"bufferView\":2}],\
       \"accessors\":[\
       {\"bufferView\":0,\"componentType\":5126,\"count\":%d,\
       \"type\":\"VEC3\",\"min\":[%.9g,%.9g,%.9g],\
       \"max\":[%.9g,%.9g,%.9g]},\
       {\"bufferView\":1,\"componentType\":5126,\"count\":%d,\
       \"type\":\"VEC2\"}],\
       \"bufferViews\":[\
       {\"buffer\":0,\"byteOffset\":0,\"byteLength\":%d,\"target\":34962},\
       {\"buffer\":0,\"byteOffset\":%d,\"byteLength\":%d,\"target\":34962},\
       {\"buffer\":0,\"byteOffset\":%d,\"byteLength\":%d}],\
       \"buffers\":[{\"byteLength\":%d}]}"
      copyright nv mins.(0) mins.(1) mins.(2) maxs.(0) maxs.(1) maxs.(2)
      nv pos_len pos_len uv_len (pos_len + uv_len) img_len bin_len
  in
  let json_buf = Buffer.create (String.length json + 4) in
  Buffer.add_string json_buf json;
  while Buffer.length json_buf mod 4 <> 0 do
    Buffer.add_char json_buf ' '
  done;
  let total = 12 + 8 + Buffer.length json_buf + 8 + bin_len in
  let out = Buffer.create total in
  let add_u32 v =
    for i = 0 to 3 do
      Buffer.add_char out (Char.chr ((v lsr (8 * i)) land 0xff))
    done
  in
  Buffer.add_string out "glTF";
  add_u32 2;
  add_u32 total;
  add_u32 (Buffer.length json_buf);
  Buffer.add_string out "JSON";
  Buffer.add_buffer out json_buf;
  add_u32 bin_len;
  Buffer.add_string out "BIN\000";
  Buffer.add_buffer out bin;
  let oc = open_out_bin "fox_run.glb" in
  output_string oc (Buffer.contents out);
  close_out oc;
  Printf.printf
    "gltf_gltf_extension_blend_graph: ground.glb + Fox.glb ready, fox_run.glb baked \
     Run t=%.2fs verts=%d bbox x[%.1f,%.1f] y[%.1f,%.1f] z[%.1f,%.1f]\n"
    run_t nv mins.(0) maxs.(0) mins.(1) maxs.(1) mins.(2) maxs.(2)
