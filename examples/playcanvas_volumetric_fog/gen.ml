(* Generator for examples/playcanvas_volumetric_fog.
   PlayCanvas camera-frame/volumetric-fog semantic copy
   (engine MIT; terrain "Terrain Low Poly" Sketchfab
   CC BY 4.0, credited in upstream example.mjs). True
   assets, pinned fetch size+md5, never committed, no
   procedural proxy for the terrain:
   - terrain.glb (35 flat nodes, 8 materials, no textures,
     no extensions): primitives merged by material into
     terrain_mat0..7 GLBs, node translations baked, vertex
     positions/normals verbatim from the asset, scaled
     0.3 = upstream entity scale 30 x 1/100 scene scale.
     baseColorFactor alpha is 0 in the asset (Blender
     export quirk; upstream renders opaque), patched to 1.
   - clouds: upstream clones each of the 3 Icosphere cloud
     nodes 3x (12 clouds), shuffles, then per-frame sets
     local positions on a ring (radius 9+4*sin, y=4,
     centre (2,-5) in terrain space). Here the same 12
     true cloud meshes at the deterministic t=0 ring pose
     in unshuffled index order (shuffle/animation
     registered blocked in main.rt/.humanoc).
   - helipad-env-atlas.png: pinned fetch verified; the
     env-atlas skybox/IBL itself is registered in main.rt
     (bob has no env-atlas sampling), not decoded here.
   - pillar.glb: upstream orange box primitive
     (scale 10,130,10 at (180,50,110)), true procedural
     geometry via tools/glb.ml, scene Z-up (x,-z,y)/100.
   Run: (cd examples/playcanvas_volumetric_fog && ocaml gen.ml) *)
#load "unix.cma";;
#use "../../tools/glb.ml";;

let fail fmt =
  Printf.ksprintf
    (fun msg ->
       prerr_endline ("playcanvas_volumetric_fog gen: " ^ msg); exit 1)
    fmt

let md5_hex file =
  let digest = Digest.file file in
  let buf = Buffer.create 32 in
  String.iter (fun c -> Printf.bprintf buf "%02x" (Char.code c)) digest;
  Buffer.contents buf

let matches file size md5 =
  Sys.file_exists file
  && (Unix.stat file).Unix.st_size = size
  && md5_hex file = md5

let fetch url name size md5 =
  if matches name size md5 then
    Printf.printf "playcanvas_volumetric_fog: %s cached (size+md5 ok)\n%!" name
  else begin
    Printf.printf "playcanvas_volumetric_fog: fetching %s\n%!" url;
    let tmp = name ^ ".tmp" in
    let code =
      Sys.command
        (Printf.sprintf "curl -fsSL -o %s %s"
           (Filename.quote tmp) (Filename.quote url)) in
    if code <> 0 then fail "curl failed (%d) for %s" code url;
    if not (matches tmp size md5) then begin
      (try Sys.remove tmp with _ -> ());
      fail "%s size/md5 mismatch (want %d %s)" name size md5
    end;
    Sys.rename tmp name
  end

let read_bin file =
  let ic = open_in_bin file in
  let d = really_input_string ic (in_channel_length ic) in
  close_in ic; d

let write_bin file data =
  let oc = open_out_bin file in
  output_string oc data; close_out oc

let u32 s o =
  Char.code s.[o] lor (Char.code s.[o + 1] lsl 8)
  lor (Char.code s.[o + 2] lsl 16) lor (Char.code s.[o + 3] lsl 24)

let f32 s o = Int32.float_of_bits (Int32.of_int (u32 s o))

let add_u32 buf v =
  for i = 0 to 3 do
    Buffer.add_char buf (Char.chr ((v lsr (8 * i)) land 255))
  done

let add_f32 buf v =
  let b = Int32.bits_of_float v in
  for i = 0 to 3 do
    Buffer.add_char buf
      (Char.chr
         (Int32.to_int
            (Int32.logand (Int32.shift_right_logical b (8 * i)) 0xffl)))
  done

let pad4 buf c =
  while Buffer.length buf mod 4 <> 0 do Buffer.add_char buf c done

let write_glb name json binout =
  let jbuf = Buffer.create (String.length json + 4) in
  Buffer.add_string jbuf json; pad4 jbuf ' ';
  pad4 binout '\000';
  let total = 12 + 8 + Buffer.length jbuf + 8 + Buffer.length binout in
  let out = Buffer.create total in
  Buffer.add_string out "glTF"; add_u32 out 2; add_u32 out total;
  add_u32 out (Buffer.length jbuf); Buffer.add_string out "JSON";
  Buffer.add_buffer out jbuf;
  add_u32 out (Buffer.length binout); Buffer.add_string out "BIN\000";
  Buffer.add_buffer out binout;
  write_bin name (Buffer.contents out)

(* ---- minimal JSON parser (GLB JSON chunk only) ---- *)
type json = Null | Bool of bool | Num of float | Str of string
  | Arr of json list | Obj of (string * json) list

let parse_json s =
  let n = String.length s and i = ref 0 in
  let ws () =
    while !i < n
          && (s.[!i] = ' ' || s.[!i] = '\n' || s.[!i] = '\r'
              || s.[!i] = '\t')
    do incr i done in
  let rec value () =
    ws ();
    if !i >= n then fail "json: unexpected end";
    match s.[!i] with
    | '{' ->
      incr i; ws ();
      if s.[!i] = '}' then (incr i; Obj [])
      else
        let rec go acc =
          ws (); let k = string_ () in ws ();
          if s.[!i] <> ':' then fail "json: expected :";
          incr i;
          let v = value () in ws ();
          match s.[!i] with
          | ',' -> incr i; go ((k, v) :: acc)
          | '}' -> incr i; Obj (List.rev ((k, v) :: acc))
          | _ -> fail "json: expected , or }"
        in go []
    | '[' ->
      incr i; ws ();
      if s.[!i] = ']' then (incr i; Arr [])
      else
        let rec go acc =
          let v = value () in ws ();
          match s.[!i] with
          | ',' -> incr i; go (v :: acc)
          | ']' -> incr i; Arr (List.rev (v :: acc))
          | _ -> fail "json: expected , or ]"
        in go []
    | '"' -> Str (string_ ())
    | 't' -> i := !i + 4; Bool true
    | 'f' -> i := !i + 5; Bool false
    | 'n' -> i := !i + 4; Null
    | _ ->
      let j = ref !i in
      while !j < n
            && (match s.[!j] with
                | '0' .. '9' | '-' | '+' | '.' | 'e' | 'E' -> true
                | _ -> false)
      do incr j done;
      if !j = !i then fail "json: bad value at %d" !i;
      let v = float_of_string (String.sub s !i (!j - !i)) in
      i := !j; Num v
  and string_ () =
    if s.[!i] <> '"' then fail "json: expected string";
    incr i;
    let buf = Buffer.create 32 in
    while s.[!i] <> '"' do
      if s.[!i] = '\\' then begin
        incr i;
        (match s.[!i] with
         | 'n' -> Buffer.add_char buf '\n'
         | 't' -> Buffer.add_char buf '\t'
         | 'r' -> Buffer.add_char buf '\r'
         | 'u' -> i := !i + 4; Buffer.add_char buf '?'
         | c -> Buffer.add_char buf c);
        incr i
      end else begin
        Buffer.add_char buf s.[!i]; incr i
      end
    done;
    incr i; Buffer.contents buf
  in
  let v = value () in ws (); v

let jget j k =
  match j with
  | Obj l -> (try List.assoc k l with Not_found -> fail "json: no %s" k)
  | _ -> fail "json: get %s on non-object" k

let jgeto j k =
  match j with Obj l -> List.assoc_opt k l | _ -> None

let jarr = function Arr l -> l | _ -> fail "json: expected array"
let jnum = function Num v -> v | _ -> fail "json: expected number"
let jint j = int_of_float (jnum j)
let jstr = function Str s -> s | _ -> fail "json: expected string"

(* ---- terrain merge by material, translations baked ---- *)
let scale = 0.3 (* upstream entity scale 30, scene 1/100 *)

let merge_terrain () =
  let data = read_bin "terrain.glb" in
  if String.sub data 0 4 <> "glTF" then fail "terrain: not a GLB";
  let jlen = u32 data 12 in
  let root = parse_json (String.sub data 20 jlen) in
  let boff = 20 + jlen + 8 in
  let bin = String.sub data boff (String.length data - boff) in
  (match jgeto root "extensionsRequired" with
   | Some (Arr (_ :: _)) -> fail "terrain: extensionsRequired present"
   | _ -> ());
  let nodes = jarr (jget root "nodes") in
  let meshes = jarr (jget root "meshes") in
  let materials = jarr (jget root "materials") in
  if List.length nodes <> 35 || List.length materials <> 8 then
    fail "terrain census drift: nodes=%d materials=%d (want 35/8)"
      (List.length nodes) (List.length materials);
  let accessors = jarr (jget root "accessors") in
  let views = jarr (jget root "bufferViews") in
  let acc a =
    let ac = List.nth accessors a in
    let bv = List.nth views (jint (jget ac "bufferView")) in
    let vo = match jgeto bv "byteOffset" with
      | Some v -> jint v | None -> 0 in
    let ao = match jgeto ac "byteOffset" with
      | Some v -> jint v | None -> 0 in
    (vo + ao, jint (jget ac "count"), jint (jget ac "componentType")) in
  let node_name i = jstr (jget (List.nth nodes i) "name") in
  let node_trans i =
    match jgeto (List.nth nodes i) "translation" with
    | Some t ->
      (match List.map jnum (jarr t) with
       | [x; y; z] -> (x, y, z)
       | _ -> fail "node %d translation not vec3" i)
    | None -> (0., 0., 0.) in
  let cloud_src =
    List.filter
      (fun i ->
         let n = node_name i in
         String.length n >= 9 && String.sub n 0 9 = "Icosphere")
      (List.init 35 (fun i -> i)) in
  if List.length cloud_src <> 3 then
    fail "cloud source nodes %d, want 3" (List.length cloud_src);
  let cloud_instances =
    List.init 12 (fun i ->
      let src = List.nth cloud_src (i / 4) in
      let frac = float_of_int i /. 12.0 in
      let radial = frac *. (6.24 /. 0.2) in
      let radius = 9.0 +. 4.0 *. sin radial in
      let angle = frac *. 6.24 in
      (src,
       (2.0 +. radius *. sin angle, 4.0,
        -5.0 +. radius *. cos angle))) in
  let rest_instances =
    List.filter_map
      (fun i ->
         if List.mem i cloud_src then None
         else Some (i, node_trans i))
      (List.init 35 (fun i -> i)) in
  let instances = cloud_instances @ rest_instances in
  for mat = 0 to 7 do
    let pos = Buffer.create 4096 and nor = Buffer.create 4096
    and idx = Buffer.create 4096 in
    let vbase = ref 0 and prims = ref 0 and dropped = ref 0 in
    let seen = Hashtbl.create 4096 in
    let mn = ref (1e9, 1e9, 1e9) and mx = ref (-1e9, -1e9, -1e9) in
    List.iter
      (fun (node_i, (tx, ty, tz)) ->
         let mesh_i = jint (jget (List.nth nodes node_i) "mesh") in
         List.iter
           (fun p ->
              if jint (jget p "material") = mat then begin
                incr prims;
                let attrs = jget p "attributes" in
                let (po, cnt, pct) = acc (jint (jget attrs "POSITION")) in
                let (no, _, _) = acc (jint (jget attrs "NORMAL")) in
                if pct <> 5126 then
                  fail "terrain POSITION componentType %d" pct;
                let vpos =
                  Array.init cnt (fun v ->
                    ((f32 bin (po + v * 12) +. tx) *. scale,
                     (f32 bin (po + v * 12 + 4) +. ty) *. scale,
                     (f32 bin (po + v * 12 + 8) +. tz) *. scale)) in
                for v = 0 to cnt - 1 do
                  let (x, y, z) = vpos.(v) in
                  let (a, b, c) = !mn in
                  mn := (min a x, min b y, min c z);
                  let (a, b, c) = !mx in
                  mx := (max a x, max b y, max c z);
                  add_f32 pos x; add_f32 pos y; add_f32 pos z;
                  Buffer.add_substring nor bin (no + v * 12) 12
                done;
                let (io, icnt, ict) = acc (jint (jget p "indices")) in
                if icnt mod 3 <> 0 then
                  fail "terrain indices not triangles";
                let get_ix k =
                  match ict with
                  | 5125 -> u32 bin (io + k * 4)
                  | 5123 ->
                    Char.code bin.[io + k * 2]
                    lor (Char.code bin.[io + k * 2 + 1] lsl 8)
                  | 5121 -> Char.code bin.[io + k]
                  | _ -> fail "terrain index componentType %d" ict in
                (* Exact-duplicate triangles dropped: the
                   asset doubles some trunk faces, which
                   makes bob verify fail closed (same
                   discipline as playcanvas_taa house). *)
                for t = 0 to icnt / 3 - 1 do
                  let a = get_ix (t * 3) and b = get_ix (t * 3 + 1)
                  and c = get_ix (t * 3 + 2) in
                  let key =
                    String.concat ";"
                      (List.map
                         (fun (x, y, z) ->
                            Printf.sprintf "%ld,%ld,%ld"
                              (Int32.bits_of_float x)
                              (Int32.bits_of_float y)
                              (Int32.bits_of_float z))
                         (List.sort compare
                            [vpos.(a); vpos.(b); vpos.(c)])) in
                  if Hashtbl.mem seen key then incr dropped
                  else begin
                    Hashtbl.add seen key ();
                    add_u32 idx (!vbase + a);
                    add_u32 idx (!vbase + b);
                    add_u32 idx (!vbase + c)
                  end
                done;
                vbase := !vbase + cnt
              end)
           (jarr (jget (List.nth meshes mesh_i) "primitives")))
      instances;
    if !prims = 0 then fail "terrain_mat%d: no primitives" mat;
    let m = List.nth materials mat in
    let pbr = jget m "pbrMetallicRoughness" in
    let (r, g, b) =
      match List.map jnum (jarr (jget pbr "baseColorFactor")) with
      | [r; g; b; _a] -> (r, g, b)
      | _ -> fail "material %d baseColorFactor not rgba" mat in
    let rough = jnum (jget pbr "roughnessFactor") in
    let metal = jnum (jget pbr "metallicFactor") in
    let binout = Buffer.create 4096 in
    let offsets = ref [] in
    List.iter
      (fun bf ->
         offsets := Buffer.length binout :: !offsets;
         Buffer.add_buffer binout bf; pad4 binout '\000')
      [pos; nor; idx];
    let offs = List.rev !offsets in
    let lens = List.map Buffer.length [pos; nor; idx] in
    let nv = !vbase and ni = Buffer.length idx / 4 in
    let (mnx, mny, mnz) = !mn and (mxx, mxy, mxz) = !mx in
    let name = Printf.sprintf "terrain_mat%d" mat in
    let view_json =
      String.concat ","
        (List.map2
           (fun o l ->
              Printf.sprintf
                "{\"buffer\":0,\"byteOffset\":%d,\"byteLength\":%d}" o l)
           offs lens) in
    let json =
      Printf.sprintf
        "{\"asset\":{\"version\":\"2.0\",\"generator\":\
         \"humanoc playcanvas_volumetric_fog gen merge\"},\
         \"scene\":0,\"scenes\":[{\"nodes\":[0]}],\
         \"nodes\":[{\"name\":\"%s\",\"mesh\":0}],\
         \"meshes\":[{\"name\":\"%s\",\"primitives\":[{\"attributes\":\
         {\"POSITION\":0,\"NORMAL\":1},\"indices\":2,\"material\":0}]}],\
         \"materials\":[{\"name\":\"%s\",\"doubleSided\":true,%s\
         \"pbrMetallicRoughness\":{\"baseColorFactor\":[%.9g,%.9g,%.9g,1],\
         \"metallicFactor\":%.9g,\"roughnessFactor\":%.9g}}],\
         \"accessors\":[\
         {\"bufferView\":0,\"componentType\":5126,\"count\":%d,\
         \"type\":\"VEC3\",\"min\":[%.9g,%.9g,%.9g],\
         \"max\":[%.9g,%.9g,%.9g]},\
         {\"bufferView\":1,\"componentType\":5126,\"count\":%d,\
         \"type\":\"VEC3\"},\
         {\"bufferView\":2,\"componentType\":5125,\"count\":%d,\
         \"type\":\"SCALAR\"}],\
         \"bufferViews\":[%s],\"buffers\":[{\"byteLength\":%d}]}"
        name name (jstr (jget m "name"))
        (* Cloud/snow whitening: upstream fog ambient +
           env lift the 0.8-grey albedo to near-white;
           small emissiveFactor stands in (registered). *)
        (match mat with
         | 0 -> "\"emissiveFactor\":[0.315,0.308,0.2975],"
         | 7 -> "\"emissiveFactor\":[0.285,0.279,0.27],"
         | _ -> "")
        r g b metal rough
        nv mnx mny mnz mxx mxy mxz nv ni view_json
        (Buffer.length binout) in
    write_glb (name ^ ".glb") json binout;
    Printf.printf
      "playcanvas_volumetric_fog: %s.glb prims=%d verts=%d tris=%d \
       duplicate-tris-dropped=%d\n%!"
      name !prims nv (ni / 3) !dropped
  done

let () =
  fetch
    "https://raw.githubusercontent.com/playcanvas/engine/main/examples/assets/models/terrain.glb"
    "terrain.glb" 315176 "6dc8b7f41c6180e9da151e81cb11c5f9";
  fetch
    "https://raw.githubusercontent.com/playcanvas/engine/main/examples/assets/cubemaps/helipad-env-atlas.png"
    "helipad-env-atlas.png" 225024 "55f5ce776dfb877294838889b1fd4fc9";
  merge_terrain ();
  Glb.write_box "pillar.glb" (1.8, -1.1, 0.5) (0.1, 0.1, 1.3) 0.;
  Printf.printf "playcanvas_volumetric_fog: pillar.glb box\n%!"
