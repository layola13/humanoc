(* Generator for examples/playcanvas_dynamic_sky.
   PlayCanvas camera-frame/dynamic-sky semantic copy
   (engine MIT; tropical island by Elin CC BY 4.0,
   caustics Davis3D CC0, credited upstream). Line4
   example #17 from docs/PC_EXAMPLES.md unbuilt rows
   (14/15 built by parallel lines, 16 ocean-assault
   this line, splash-one/villa-sales claimed line5).
   True assets pinned fetch size+md5, never committed:
   tropical-island.glb is Draco-required
   (KHR_draco_mesh_compression, accessors carry no
   bufferView) and bob refuses it, so the island is
   loud-blocked and NOT proxied by procedural geometry
   (registered residual; scene is water + sky only).
   normal-map.png + caustics.jpg are true textures on
   the upstream water disc (CircleGeometry radius
   1200, y=-0.62, shallow (0.6,0.9,0.85) deep
   (0.03,0.16,0.24)); sky backdrop gradient bands +
   sun glow + cloud ellipsoids compensate the
   DynamicSkyEffect analytic atmosphere at the
   thumbnail sunset hour (registered compensation).
   Camera upstream (-24.51,4.59,0.98) focus
   (4.6,2.11,-5.85) fov 60 far 3000.
   Run: (cd examples/playcanvas_dynamic_sky
         && ocaml gen.ml) *)
#load "unix.cma";;

let fail fmt =
  Printf.ksprintf
    (fun msg ->
       prerr_endline ("playcanvas_dynamic_sky gen: " ^ msg); exit 1)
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
    Printf.printf "playcanvas_dynamic_sky: %s cached (size+md5 ok)\n%!" name
  else begin
    Printf.printf "playcanvas_dynamic_sky: fetching %s\n%!" url;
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

(* ---- generic mesh GLB writer (pos/nor/uv/idx + materials
   + embedded images; textures are (sampler, image) pairs,
   sampler 0 = repeat, 1 = clamp) ---- *)
type mesh = {
  mname : string;
  pos : (float * float * float) list;
  nor : (float * float * float) list;
  uv : (float * float) list;
  idx : int list;
  material : int;
}

let write_meshes name meshes materials images textures =
  let binout = Buffer.create 65536 in
  let views = ref [] and accessors = ref [] and prims = ref [] in
  let view data =
    let off = Buffer.length binout in
    Buffer.add_buffer binout data; pad4 binout '\000';
    views := Printf.sprintf
        "{\"buffer\":0,\"byteOffset\":%d,\"byteLength\":%d}"
        off (Buffer.length data) :: !views;
    List.length !views - 1
  in
  List.iter (fun m ->
    let pb = Buffer.create 1024 and nb = Buffer.create 1024
    and ub = Buffer.create 512 and ib = Buffer.create 512 in
    List.iter (fun (x, y, z) ->
      add_f32 pb x; add_f32 pb y; add_f32 pb z) m.pos;
    List.iter (fun (x, y, z) ->
      add_f32 nb x; add_f32 nb y; add_f32 nb z) m.nor;
    List.iter (fun (u, v) -> add_f32 ub u; add_f32 ub v) m.uv;
    List.iter (add_u32 ib) m.idx;
    let (minx, miny, minz, maxx, maxy, maxz) =
      List.fold_left (fun (a, b, c, d, e, f) (x, y, z) ->
        (min a x, min b y, min c z, max d x, max e y, max f z))
        (1e9, 1e9, 1e9, -1e9, -1e9, -1e9) m.pos in
    let pv = view pb and nv = view nb and uvv = view ub
    and iv = view ib in
    let base = List.length !accessors in
    accessors := !accessors @ [
      Printf.sprintf
        "{\"bufferView\":%d,\"componentType\":5126,\"count\":%d,\
         \"type\":\"VEC3\",\"min\":[%g,%g,%g],\"max\":[%g,%g,%g]}"
        pv (List.length m.pos) minx miny minz maxx maxy maxz;
      Printf.sprintf
        "{\"bufferView\":%d,\"componentType\":5126,\"count\":%d,\
         \"type\":\"VEC3\"}" nv (List.length m.nor);
      Printf.sprintf
        "{\"bufferView\":%d,\"componentType\":5126,\"count\":%d,\
         \"type\":\"VEC2\"}" uvv (List.length m.uv);
      Printf.sprintf
        "{\"bufferView\":%d,\"componentType\":5125,\"count\":%d,\
         \"type\":\"SCALAR\"}" iv (List.length m.idx) ];
    prims := Printf.sprintf
        "{\"attributes\":{\"POSITION\":%d,\"NORMAL\":%d,\
         \"TEXCOORD_0\":%d},\"indices\":%d,\"material\":%d}"
        base (base + 1) (base + 2) (base + 3) m.material :: !prims)
    meshes;
  let prims = List.rev !prims in
  let image_views =
    List.map (fun (_mime, data) ->
      let off = Buffer.length binout in
      Buffer.add_string binout data; pad4 binout '\000';
      views := Printf.sprintf
          "{\"buffer\":0,\"byteOffset\":%d,\"byteLength\":%d}"
          off (String.length data) :: !views;
      List.length !views - 1) images in
  let images_json =
    if images = [] then "" else
      Printf.sprintf
        ",\"images\":[%s],\"textures\":[%s],\"samplers\":[\
         {\"magFilter\":9729,\"minFilter\":9987,\"wrapS\":10497,\
          \"wrapT\":10497},\
         {\"magFilter\":9729,\"minFilter\":9987,\"wrapS\":33071,\
          \"wrapT\":33071}]"
        (String.concat ","
           (List.map2 (fun (mime, _) v ->
              Printf.sprintf "{\"mimeType\":\"%s\",\"bufferView\":%d}"
                mime v) images image_views))
        (String.concat ","
           (List.map (fun (s, i) ->
              Printf.sprintf "{\"sampler\":%d,\"source\":%d}" s i)
              textures))
  in
  let nodes =
    String.concat ","
      (List.mapi (fun i m ->
         Printf.sprintf "{\"name\":\"%s\",\"mesh\":%d}" m.mname i)
         meshes) in
  let mesh_json =
    String.concat ","
      (List.map2 (fun m p ->
         Printf.sprintf "{\"name\":\"%s\",\"primitives\":[%s]}"
           m.mname p) meshes prims) in
  let json = Printf.sprintf
      "{\"asset\":{\"version\":\"2.0\",\"generator\":\
       \"humanoc playcanvas_dynamic_sky gen\"},\
       \"scene\":0,\"scenes\":[{\"nodes\":[%s]}],\
       \"nodes\":[%s],\"meshes\":[%s],\"materials\":[%s]%s,\
       \"accessors\":[%s],\"bufferViews\":[%s],\
       \"buffers\":[{\"byteLength\":%d}]}"
      (String.concat ","
         (List.mapi (fun i _ -> string_of_int i) meshes))
      nodes mesh_json (String.concat "," materials) images_json
      (String.concat "," !accessors)
      (String.concat "," (List.rev !views))
      (Buffer.length binout) in
  write_glb name json binout;
  Printf.printf "playcanvas_dynamic_sky: %s written\n%!" name


(* ---- geometry in glTF Y-up coords (bob: x,-z,y) ---- *)
let pi = 4. *. atan 1.

let disc name (cx, cy, cz) radius rings sectors tile material =
  let pos = ref [] and nor = ref [] and uv = ref []
  and idx = ref [] in
  for ring = 0 to rings do
    let r = radius *. float_of_int ring /. float_of_int rings in
    for s = 0 to sectors do
      let a = 2. *. pi *. float_of_int s /. float_of_int sectors in
      let x = cx +. r *. cos a and z = cz +. r *. sin a in
      pos := (x, cy, z) :: !pos;
      nor := (0., 1., 0.) :: !nor;
      uv := (x *. tile, z *. tile) :: !uv
    done
  done;
  let w = sectors + 1 in
  for ring = 0 to rings - 1 do
    for s = 0 to sectors - 1 do
      let a = ring * w + s in
      let b = a + 1 and c = a + w and d = a + w + 1 in
      idx := a :: c :: b :: b :: c :: d :: !idx
    done
  done;
  { mname = name; pos = List.rev !pos; nor = List.rev !nor;
    uv = List.rev !uv; idx = List.rev !idx; material }

(* backdrop plane facing the upstream camera: centre on
   the view ray at distance 400, basis right/up from
   the camera pose; horizontal gradient bands *)
let sky_bands name bands =
  let cam = (-24.51, 4.59, 0.98) in
  let focus = (4.6, 2.11, -5.85) in
  let sub (ax, ay, az) (bx, by, bz) = (ax -. bx, ay -. by, az -. bz) in
  let norm (x, y, z) =
    let l = sqrt (x *. x +. y *. y +. z *. z) in
    (x /. l, y /. l, z /. l) in
  let cross (ax, ay, az) (bx, by, bz) =
    (ay *. bz -. az *. by, az *. bx -. ax *. bz,
     ax *. by -. ay *. bx) in
  let fwd = norm (sub focus cam) in
  let right = norm (cross fwd (0., 1., 0.)) in
  let up = cross right fwd in
  let (cx, cy, cz) =
    let (fx, fy, fz) = fwd in
    let (ax, ay, az) = cam in
    (ax +. fx *. 400., ay +. fy *. 400. +. 240., az +. fz *. 400.) in
  let half_w = 520. and half_h = 280. in
  let meshes = ref [] in
  let n = List.length bands in
  List.iteri (fun i _ ->
    (* thin warm bands at the horizon, thick zenith *)
    let vv k =
      -1. +. 2. *. ((float_of_int k /. float_of_int n) ** 1.6) in
    let v0 = vv i in
    let v1 = vv (i + 1) in
    let corner u v =
      let (rx, ry, rz) = right and (ux, uy, uz) = up in
      (cx +. rx *. u *. half_w +. ux *. v *. half_h,
       cy +. ry *. u *. half_w +. uy *. v *. half_h,
       cz +. rz *. u *. half_w +. uz *. v *. half_h) in
    let (fx, fy, fz) = fwd in
    let nor = (-.fx, -.fy, -.fz) in
    meshes :=
      { mname = Printf.sprintf "%s_%d" name i;
        pos = [corner (-1.) v0; corner 1. v0;
               corner (-1.) v1; corner 1. v1];
        nor = [nor; nor; nor; nor];
        uv = [(0., 1.); (1., 1.); (0., 0.); (1., 0.)];
        idx = [0; 1; 2; 1; 3; 2]; material = i } :: !meshes)
    bands;
  List.rev !meshes

let ellipsoid name (cx, cy, cz) (rx, ry, rz) material =
  let seg = 20 and rings = 12 in
  let pos = ref [] and nor = ref [] and uv = ref []
  and idx = ref [] in
  for ring = 0 to rings do
    let phi = pi *. float_of_int ring /. float_of_int rings in
    for s = 0 to seg do
      let theta = 2. *. pi *. float_of_int s /. float_of_int seg in
      let nx = sin phi *. cos theta and ny = cos phi
      and nz = sin phi *. sin theta in
      pos := (cx +. rx *. nx, cy +. ry *. ny,
              cz +. rz *. nz) :: !pos;
      nor := (nx, ny, nz) :: !nor;
      uv := (float_of_int s /. float_of_int seg,
             float_of_int ring /. float_of_int rings) :: !uv
    done
  done;
  let w = seg + 1 in
  for ring = 0 to rings - 1 do
    for s = 0 to seg - 1 do
      let a = ring * w + s in
      let b = a + 1 and c = a + w and d = a + w + 1 in
      idx := a :: b :: c :: b :: d :: c :: !idx
    done
  done;
  { mname = name; pos = List.rev !pos; nor = List.rev !nor;
    uv = List.rev !uv; idx = List.rev !idx; material }

let emissive_mat name (r, g, b) k =
  Printf.sprintf
    "{\"name\":\"%s\",\"doubleSided\":true,\
     \"emissiveFactor\":[%g,%g,%g],\
     \"pbrMetallicRoughness\":{\
     \"baseColorFactor\":[%g,%g,%g,1],\
     \"metallicFactor\":0,\"roughnessFactor\":1}}"
    name (r *. k) (g *. k) (b *. k) r g b

let () =
  let base =
    "https://raw.githubusercontent.com/playcanvas/engine/main/examples/assets/" in
  fetch (base ^ "models/tropical-island.glb")
    "tropical-island.glb" 6202860
    "2f3d0f9479ea000c8c9b218a2ab61eb1";
  fetch (base ^ "textures/normal-map.png")
    "normal-map.png" 610215
    "297ead010b706bbfbfc15253f7c3b3f8";
  fetch (base ^ "textures/caustics.jpg")
    "caustics.jpg" 77554
    "42afd4150e95826d42114c82ef9f40b9";
  (* Draco census: loud-blocked, never proxied *)
  let island = read_bin "tropical-island.glb" in
  let has_draco =
    let needle = "KHR_draco_mesh_compression" in
    let n = String.length island and m = String.length needle in
    let rec go i =
      i + m <= n
      && (String.sub island i m = needle || go (i + 1)) in
    go 0 in
  if not has_draco then
    fail "tropical-island.glb no longer Draco; revisit";
  Printf.printf
    "playcanvas_dynamic_sky: tropical-island.glb \
     Draco-required, bob-blocked, island not proxied\n%!";
  let caustics = read_bin "caustics.jpg" in
  let normal = read_bin "normal-map.png" in
  (* sunset gradient, horizon warm to zenith blue *)
  let bands = [
    (* bob view flips the plane: zenith first *)
    (0.32, 0.55, 0.88); (0.45, 0.65, 0.92);
    (0.62, 0.76, 0.94); (0.80, 0.85, 0.92);
    (0.95, 0.85, 0.75); (0.99, 0.80, 0.60);
    (1.0, 0.68, 0.45); (1.0, 0.55, 0.35);
  ] in
  let sky = sky_bands "sky" bands in
  (* each band its own GLB: host matte part + mat
     emission override (bob glTF bare emissive dead) *)
  List.iteri (fun i m ->
    write_meshes (Printf.sprintf "sky_%d.glb" i)
      [ { m with material = 0 } ]
      [ emissive_mat (Printf.sprintf "sky_%d" i)
          (List.nth bands i) 1.0 ] [] []) sky;
  write_meshes "water.glb"
    [ disc "water" (0., -0.62, 0.) 1200. 24 72 0.02 0 ]
    [ Printf.sprintf
        "{\"name\":\"water\",\"doubleSided\":true,\
         \"normalTexture\":{\"index\":0,\"scale\":0.35},\
         \"emissiveFactor\":[0.02,0.10,0.16],\
         \"emissiveTexture\":{\"index\":1},\
         \"pbrMetallicRoughness\":{\
         \"baseColorFactor\":[0.06,0.28,0.44,1],\
         \"metallicFactor\":0,\"roughnessFactor\":0.08}}" ]
    [ ("image/png", normal); ("image/jpeg", caustics) ]
    [ (0, 0); (0, 1) ];
  write_meshes "sunglow.glb"
    [ ellipsoid "sunglow" (30., 14., -260.) (42., 18., 8.) 0 ]
    [ emissive_mat "sunglow" (1.0, 0.78, 0.55) 1.0 ]
    [] [];
  Printf.printf "playcanvas_dynamic_sky: scene done\n%!"
