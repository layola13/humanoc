(* Shared GLB part writer for example gen.ml scripts (OCaml glue).
   Default part format is GLB, not OBJ (AGENTS.md): gen.ml writes
   <part>.glb beside the .humanoc, the project names it in part=,
   pipe_writer emits load("<part>.glb") and bob loads it.

   Usage from examples/<name>/gen.ml (cwd = project dir, which is
   how tools/humanoc.ml runs gen.ml):
     #use "../../tools/glb.ml";;
     let () = Glb.write_box "floor.glb" (0.,0.,-0.01) (1.,1.,0.02) 0.

   Coordinates: callers use the scene frame (Z up, as in .humanoc
   camera/light and the old OBJ parts). glTF is Y up, so positions
   and normals are stored as (x, z, -y); bob load() maps them back
   to the scene frame (verified: cornell part bboxes/volumes match
   the OBJ baseline exactly). Winding is CCW seen from outside;
   the frame change is a proper rotation, so it stays CCW.

   Output is deterministic: fixed JSON layout, float32 positions /
   normals, uint32 indices, one mesh, one default material (the
   pipe mat() chain overrides it). Bad input fails loudly. *)

module Glb = struct
  type vec3 = float * float * float

  let fail fmt =
    Printf.ksprintf (fun msg -> failwith ("glb: " ^ msg)) fmt

  let check_name name =
    let ok c =
      (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
      || (c >= '0' && c <= '9') || c = '-' || c = '_'
    in
    if name = "" || not (String.for_all ok name) then
      fail "bad part name for GLB node/mesh: %S" name

  let check_finite what (x, y, z) =
    let bad v = classify_float v = FP_nan || classify_float v = FP_infinite in
    if bad x || bad y || bad z then fail "non-finite %s" what

  (* Scene Z-up -> glTF Y-up. *)
  let to_gltf (x, y, z) : vec3 = (x, z, -.y)

  let add_f32 buf v =
    let bits = Int32.bits_of_float v in
    for i = 0 to 3 do
      Buffer.add_char buf
        (Char.chr
           (Int32.to_int
              (Int32.logand (Int32.shift_right_logical bits (8 * i)) 0xffl)))
    done

  let add_u32 buf v =
    for i = 0 to 3 do
      Buffer.add_char buf (Char.chr ((v lsr (8 * i)) land 0xff))
    done

  let pad4 buf byte =
    while Buffer.length buf mod 4 <> 0 do Buffer.add_char buf byte done

  (* [vertices] = (position, normal) in scene frame; [triangles] =
     0-based index triples, CCW from outside. [path] must end .glb;
     the node/mesh name is its basename without the suffix. *)
  let write path vertices triangles =
    if not (Filename.check_suffix path ".glb") then
      fail "part path must end .glb (default format, not OBJ): %s" path;
    let name =
      Filename.chop_suffix (Filename.basename path) ".glb"
    in
    check_name name;
    let nv = List.length vertices in
    if nv = 0 then fail "%s: no vertices" path;
    if triangles = [] then fail "%s: no triangles" path;
    List.iter
      (fun (p, n) -> check_finite "position" p; check_finite "normal" n)
      vertices;
    List.iter
      (fun (a, b, c) ->
         List.iter
           (fun i ->
              if i < 0 || i >= nv then
                fail "%s: index %d out of range 0..%d" path i (nv - 1))
           [ a; b; c ])
      triangles;
    let positions = List.map (fun (p, _) -> to_gltf p) vertices in
    let normals = List.map (fun (_, n) -> to_gltf n) vertices in
    let mins =
      List.fold_left
        (fun (ax, ay, az) (x, y, z) -> (min ax x, min ay y, min az z))
        (List.hd positions) positions
    in
    let maxs =
      List.fold_left
        (fun (ax, ay, az) (x, y, z) -> (max ax x, max ay y, max az z))
        (List.hd positions) positions
    in
    let bin = Buffer.create 1024 in
    List.iter (fun (x, y, z) -> add_f32 bin x; add_f32 bin y; add_f32 bin z)
      positions;
    let pos_len = Buffer.length bin in
    List.iter (fun (x, y, z) -> add_f32 bin x; add_f32 bin y; add_f32 bin z)
      normals;
    let norm_len = Buffer.length bin - pos_len in
    List.iter
      (fun (a, b, c) -> add_u32 bin a; add_u32 bin b; add_u32 bin c)
      triangles;
    let idx_len = Buffer.length bin - pos_len - norm_len in
    pad4 bin '\000';
    let bin_len = Buffer.length bin in
    let (mnx, mny, mnz) = mins and (mxx, mxy, mxz) = maxs in
    let json =
      Printf.sprintf
        "{\"asset\":{\"version\":\"2.0\",\"generator\":\"humanoc tools/glb.ml\"},\
         \"scene\":0,\"scenes\":[{\"nodes\":[0]}],\
         \"nodes\":[{\"name\":\"%s\",\"mesh\":0}],\
         \"meshes\":[{\"name\":\"%s\",\"primitives\":[{\"attributes\":\
         {\"POSITION\":0,\"NORMAL\":1},\"indices\":2,\"material\":0}]}],\
         \"materials\":[{\"name\":\"default\",\"pbrMetallicRoughness\":\
         {\"baseColorFactor\":[0.8,0.8,0.8,1],\"metallicFactor\":0,\
         \"roughnessFactor\":0.5}}],\
         \"accessors\":[\
         {\"bufferView\":0,\"componentType\":5126,\"count\":%d,\"type\":\"VEC3\",\
         \"min\":[%.9g,%.9g,%.9g],\"max\":[%.9g,%.9g,%.9g]},\
         {\"bufferView\":1,\"componentType\":5126,\"count\":%d,\"type\":\"VEC3\"},\
         {\"bufferView\":2,\"componentType\":5125,\"count\":%d,\"type\":\"SCALAR\"}],\
         \"bufferViews\":[\
         {\"buffer\":0,\"byteOffset\":0,\"byteLength\":%d,\"target\":34962},\
         {\"buffer\":0,\"byteOffset\":%d,\"byteLength\":%d,\"target\":34962},\
         {\"buffer\":0,\"byteOffset\":%d,\"byteLength\":%d,\"target\":34963}],\
         \"buffers\":[{\"byteLength\":%d}]}"
        name name nv mnx mny mnz mxx mxy mxz nv
        (3 * List.length triangles)
        pos_len pos_len norm_len (pos_len + norm_len) idx_len bin_len
    in
    let json_buf = Buffer.create (String.length json + 4) in
    Buffer.add_string json_buf json;
    pad4 json_buf ' ';
    let total = 12 + 8 + Buffer.length json_buf + 8 + bin_len in
    let oc = open_out_bin path in
    let out = Buffer.create total in
    Buffer.add_string out "glTF";
    add_u32 out 2;
    add_u32 out total;
    add_u32 out (Buffer.length json_buf);
    Buffer.add_string out "JSON";
    Buffer.add_buffer out json_buf;
    add_u32 out bin_len;
    Buffer.add_string out "BIN\000";
    Buffer.add_buffer out bin;
    output_string oc (Buffer.contents out);
    close_out oc

  (* Axis box centred at [centre] with full [size], rotated about
     scene Z by [rot_deg] (cornell tall/short). 24 vertices, flat
     outward normals, same corners/winding as the old OBJ gen. *)
  let write_box path (cx, cy, cz) (sx, sy, sz) rot_deg =
    if sx <= 0. || sy <= 0. || sz <= 0. then
      fail "%s: box size must be positive" path;
    let pi = 4.0 *. atan 1.0 in
    let th = rot_deg *. pi /. 180.0 in
    let c = cos th and s = sin th in
    let rot (x, y, z) : vec3 = (x *. c -. y *. s, x *. s +. y *. c, z) in
    let corner (x, y, z) : vec3 =
      let (rx, ry, rz) = rot (x *. sx, y *. sy, z *. sz) in
      (cx +. rx, cy +. ry, cz +. rz)
    in
    let hx = 0.5 and hy = 0.5 and hz = 0.5 in
    (* (outward normal, quad corners CCW from outside) *)
    let faces =
      [ ((0., 0., -1.),
         [ (-.hx, -.hy, -.hz); (-.hx, hy, -.hz); (hx, hy, -.hz);
           (hx, -.hy, -.hz) ]);
        ((0., 0., 1.),
         [ (-.hx, -.hy, hz); (hx, -.hy, hz); (hx, hy, hz);
           (-.hx, hy, hz) ]);
        ((0., -1., 0.),
         [ (-.hx, -.hy, -.hz); (hx, -.hy, -.hz); (hx, -.hy, hz);
           (-.hx, -.hy, hz) ]);
        ((0., 1., 0.),
         [ (-.hx, hy, -.hz); (-.hx, hy, hz); (hx, hy, hz);
           (hx, hy, -.hz) ]);
        ((-1., 0., 0.),
         [ (-.hx, -.hy, -.hz); (-.hx, -.hy, hz); (-.hx, hy, hz);
           (-.hx, hy, -.hz) ]);
        ((1., 0., 0.),
         [ (hx, -.hy, -.hz); (hx, hy, -.hz); (hx, hy, hz);
           (hx, -.hy, hz) ]) ]
    in
    let vertices =
      List.concat_map
        (fun (n, quad) -> List.map (fun p -> (corner p, rot n)) quad)
        faces
    in
    let triangles =
      List.concat_map
        (fun f ->
           let b = 4 * f in
           [ (b, b + 1, b + 2); (b, b + 2, b + 3) ])
        [ 0; 1; 2; 3; 4; 5 ]
    in
    write path vertices triangles
end
