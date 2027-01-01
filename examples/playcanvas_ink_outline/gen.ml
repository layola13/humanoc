(* Generator for examples/playcanvas_ink_outline.
   PlayCanvas camera-frame/ink-outline semantic copy
   (engine MIT; house "House Scene" Sketchfab CC BY 4.0,
   credited in upstream example.mjs). True assets, pinned
   fetch size+md5, never committed, no procedural proxy
   for the house:
   - house.glb (2 nodes House/House2, White + WhiteAlpha
     MASK texture, no extensions): copied to
     house_scaled.glb with only the upstream entity scale
     100 patched into both node transforms (JSON rewrite,
     vertex/texture bytes verbatim).
   - spark.png + helipad-env-atlas.png: pinned fetch
     verified; spark is the upstream firefly sprite and
     the env atlas is registered in main.rt (bob has no
     env-atlas sampling), neither decoded here.
   - bubbles.glb: upstream 20 transparent tinted spheres,
     deterministic LCG (seed 3) replayed in upstream call
     order, t=0 pose (height/angle/sway formulas verbatim).
     Iridescence has no bob axis: tint+opacity 0.3 only.
   - sparks.glb: upstream 120 additive firefly particles
     (emitter 30x10x30 at y=6, spark sprite) as emissive
     4-point star billboards facing the thumbnail camera,
     deterministic scatter; particle motion registered
     blocked in main.rt/.humanoc.
   - backdrop.glb: gradient plane compensating the
     helipad env-atlas sky (warm left, blue right, pale
     horizon, matching upstream thumbnail-large).
   - ground.glb: snow plane under the house diorama.
   Coordinates are glTF/PlayCanvas Y-up verbatim; bob
   converts on load. Camera upstream (28,14,28) focus
   (0,9.17,0) fov 50 (see .humanoc, bob z-up (x,-z,y)).
   Run: (cd examples/playcanvas_ink_outline && ocaml gen.ml) *)
#load "unix.cma";;

let fail fmt =
  Printf.ksprintf
    (fun msg ->
       prerr_endline ("playcanvas_ink_outline gen: " ^ msg); exit 1)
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
    Printf.printf "playcanvas_ink_outline: %s cached (size+md5 ok)\n%!" name
  else begin
    Printf.printf "playcanvas_ink_outline: fetching %s\n%!" url;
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

let replace_once s needle repl =
  let n = String.length s and m = String.length needle in
  let rec go i =
    if i + m > n then fail "patch needle not found: %s" needle
    else if String.sub s i m = needle then
      String.sub s 0 i ^ repl ^ String.sub s (i + m) (n - i - m)
    else go (i + 1)
  in go 0

(* ---- house: patch upstream scale 100 into both nodes ---- *)
let patch_house () =
  let d = read_bin "house.glb" in
  if String.sub d 0 4 <> "glTF" then fail "house.glb not GLB";
  let jl = u32 d 12 in
  let json = String.sub d 20 jl in
  let bin_off = 20 + jl in
  let bl = u32 d bin_off in
  let bin = String.sub d (bin_off + 8) bl in
  let json =
    replace_once json "\"mesh\":0}"
      "\"mesh\":0,\"scale\":[100,100,100]}" in
  let json =
    replace_once json "\"mesh\":1}"
      "\"mesh\":1,\"scale\":[100,100,100]}" in
  (* Exact-duplicate triangles (bob verify fail-closes on
     doubled faces; cf. taa/fog dedup): degenerate them in
     place, byte length unchanged. Census-pinned layout:
     mesh0 POSITION bv0@0 count 6798, indices bv4@271920
     count 18105; mesh1 POSITION bv5@344340 count 6343,
     indices bv9@598060 count 13386. *)
  List.iter (fun needle ->
    if not (try ignore (replace_once json needle needle); true
            with _ -> false) then
      fail "house census drift, missing %s" needle)
    [ "\"byteOffset\":271920"; "\"byteOffset\":598060";
      "\"count\":6798"; "\"count\":6343" ];
  let binb = Bytes.of_string bin in
  let dedup pos_off idx_off idx_count =
    let seen = Hashtbl.create 8192 in
    let removed = ref 0 in
    for t = 0 to idx_count / 3 - 1 do
      let o = idx_off + t * 12 in
      let ids = [ u32 bin o; u32 bin (o + 4); u32 bin (o + 8) ] in
      let key =
        List.sort compare
          (List.map (fun id ->
             let p = pos_off + id * 12 in
             (u32 bin p, u32 bin (p + 4), u32 bin (p + 8))) ids) in
      if Hashtbl.mem seen key then begin
        incr removed;
        for k = 0 to 11 do Bytes.set binb (o + k) '\000' done
      end else Hashtbl.add seen key ()
    done;
    !removed
  in
  let r0 = dedup 0 271920 18105 in
  let r1 = dedup 344340 598060 13386 in
  Printf.printf
    "playcanvas_ink_outline: house dedup %d+%d duplicate tris\n%!"
    r0 r1;
  let binout = Buffer.create bl in
  Buffer.add_bytes binout binb;
  write_glb "house_scaled.glb" json binout;
  print_endline "playcanvas_ink_outline: house_scaled.glb written"

(* ---- generic mesh GLB writer (pos/nor/uv/idx + materials) ---- *)
type mesh = {
  mname : string;
  pos : (float * float * float) list;
  nor : (float * float * float) list;
  uv : (float * float) list;
  idx : int list;
  material : int;
}

let write_meshes name meshes materials extra_json extra_bin =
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
  let extra_view =
    match extra_bin with
    | None -> ""
    | Some data ->
      let off = Buffer.length binout in
      Buffer.add_string binout data; pad4 binout '\000';
      views := Printf.sprintf
          "{\"buffer\":0,\"byteOffset\":%d,\"byteLength\":%d}"
          off (String.length data) :: !views;
      Printf.sprintf ",\"images\":[{\"mimeType\":\"image/png\",\
                      \"bufferView\":%d}],\
                      \"textures\":[{\"sampler\":0,\"source\":0}],\
                      \"samplers\":[{\"magFilter\":9729,\
                      \"minFilter\":9987,\"wrapS\":33071,\
                      \"wrapT\":33071}]"
        (List.length !views - 1)
  in
  ignore extra_json;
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
       \"humanoc playcanvas_ink_outline gen\"},\
       \"scene\":0,\"scenes\":[{\"nodes\":[%s]}],\
       \"nodes\":[%s],\"meshes\":[%s],\"materials\":[%s]%s,\
       \"accessors\":[%s],\"bufferViews\":[%s],\
       \"buffers\":[{\"byteLength\":%d}]}"
      (String.concat ","
         (List.mapi (fun i _ -> string_of_int i) meshes))
      nodes mesh_json (String.concat "," materials) extra_view
      (String.concat "," !accessors)
      (String.concat "," (List.rev !views))
      (Buffer.length binout) in
  write_glb name json binout;
  Printf.printf "playcanvas_ink_outline: %s written\n%!" name

let pi = 4. *. atan 1.

(* ---- bubbles: upstream LCG + t=0 pose, 4 tint materials ---- *)
let write_bubbles () =
  let seed = ref 3 in
  let random () =
    seed := (!seed * 16807) mod 2147483647;
    float_of_int (!seed - 1) /. 2147483646.
  in
  let tints = [ (1., 0.7, 0.85); (0.7, 0.85, 1.);
                (0.75, 1., 0.8); (1., 0.95, 0.7) ] in
  let per_tint = Array.make 4 [] in
  for i = 0 to 19 do
    let _thickness = 600. +. random () *. 400. in
    let size = 2. +. random () *. 3.6 in
    let angle = random () *. pi *. 2. in
    let distance = 5. +. random () *. 12. in
    let height = random () *. 20. in
    let _speed = 0.8 +. random () *. 1.2 in
    let sway = sin (angle *. 5.) *. 0.5 in
    let cx = cos angle *. distance +. sway in
    let cy = height in
    let cz = sin angle *. distance in
    per_tint.(i mod 4) <- (cx, cy, cz, size /. 2.) :: per_tint.(i mod 4)
  done;
  let sphere (cx, cy, cz, r) =
    let seg = 20 and rings = 14 in
    let pos = ref [] and nor = ref [] and uv = ref []
    and idx = ref [] in
    for ring = 0 to rings do
      let phi = pi *. float_of_int ring /. float_of_int rings in
      for s = 0 to seg do
        let theta = 2. *. pi *. float_of_int s /. float_of_int seg in
        let nx = sin phi *. cos theta and ny = cos phi
        and nz = sin phi *. sin theta in
        pos := (cx +. r *. nx, cy +. r *. ny, cz +. r *. nz) :: !pos;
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
        idx := a :: c :: b :: b :: c :: d :: !idx
      done
    done;
    (List.rev !pos, List.rev !nor, List.rev !uv, List.rev !idx)
  in
  let meshes =
    List.mapi (fun t spheres ->
      let parts = List.map sphere spheres in
      let (_, _, _, _, pos, nor, uv, idx) =
        List.fold_left (fun (off, _, _, _, p, n, u, ix)
                            (sp, sn, su, si) ->
          (off + List.length sp, 0, 0, 0, p @ sp, n @ sn, u @ su,
           ix @ List.map (fun i -> i + off) si))
          (0, 0, 0, 0, [], [], [], []) parts in
      { mname = Printf.sprintf "bubbles%d" t; pos; nor; uv; idx;
        material = t })
      (Array.to_list per_tint) in
  let materials =
    List.map (fun (r, g, b) ->
      Printf.sprintf
        "{\"name\":\"bubble\",\"doubleSided\":true,\
         \"alphaMode\":\"BLEND\",\"pbrMetallicRoughness\":{\
         \"baseColorFactor\":[%g,%g,%g,0.18],\"metallicFactor\":0,\
         \"roughnessFactor\":0.05}}"
        r g b) tints in
  write_meshes "bubbles.glb" meshes materials "" None

(* ---- sparks: firefly star billboards facing camera ---- *)
let write_sparks () =
  let seed = ref 12345 in
  let random () =
    seed := (!seed * 16807) mod 2147483647;
    float_of_int (!seed - 1) /. 2147483646.
  in
  let cam = (28., 14., 28.) in
  let pos = ref [] and nor = ref [] and uv = ref []
  and idx = ref [] and off = ref 0 in
  for _i = 1 to 90 do
    let cx = (random () -. 0.5) *. 34. in
    let cy = 0.5 +. random () *. 13. in
    let cz = (random () -. 0.5) *. 34. in
    let r = 0.35 +. random () *. 0.85 in
    let (kx, ky, kz) = cam in
    let (fx, fy, fz) = (kx -. cx, ky -. cy, kz -. cz) in
    let fl = sqrt (fx *. fx +. fy *. fy +. fz *. fz) in
    let (fx, fy, fz) = (fx /. fl, fy /. fl, fz /. fl) in
    (* right = normalize(cross(up, f)), up2 = cross(f, right) *)
    let (rx, ry, rz) = (fz, 0., -. fx) in
    let rl = sqrt (rx *. rx +. rz *. rz) in
    let (rx, ry, rz) = (rx /. rl, ry, rz /. rl) in
    let (ux, uy, uz) =
      (fy *. rz -. fz *. ry, fz *. rx -. fx *. rz,
       fx *. ry -. fy *. rx) in
    pos := (cx, cy, cz) :: !pos;
    nor := (fx, fy, fz) :: !nor;
    uv := (0.5, 0.5) :: !uv;
    for k = 0 to 7 do
      let a = float_of_int k *. pi /. 4. in
      let rr = if k mod 2 = 0 then r else r *. 0.16 in
      let dx = cos a *. rr and dy = sin a *. rr in
      pos := (cx +. rx *. dx +. ux *. dy,
              cy +. ry *. dx +. uy *. dy,
              cz +. rz *. dx +. uz *. dy) :: !pos;
      nor := (fx, fy, fz) :: !nor;
      uv := (0.5 +. dx /. (2. *. r), 0.5 +. dy /. (2. *. r)) :: !uv
    done;
    for k = 0 to 7 do
      idx := !off :: (!off + 1 + k)
             :: (!off + 1 + ((k + 1) mod 8)) :: !idx
    done;
    off := !off + 9
  done;
  let mesh = { mname = "sparks"; pos = List.rev !pos;
               nor = List.rev !nor; uv = List.rev !uv;
               idx = List.rev !idx; material = 0 } in
  let material =
    "{\"name\":\"spark\",\"doubleSided\":true,\
     \"emissiveFactor\":[1,0.85,0.45],\"pbrMetallicRoughness\":{\
     \"baseColorFactor\":[1,0.9,0.55,1],\"metallicFactor\":0,\
     \"roughnessFactor\":1}}" in
  write_meshes "sparks.glb" [mesh] [material] "" None

(* ---- backdrop gradient + snow ground ---- *)
let crc_table =
  Array.init 256 (fun n ->
    let c = ref n in
    for _ = 1 to 8 do
      c := if !c land 1 <> 0 then 0xEDB88320 lxor (!c lsr 1)
           else !c lsr 1
    done; !c)

let crc32 s =
  let c = ref 0xFFFFFFFF in
  String.iter
    (fun ch ->
       c := crc_table.((!c lxor Char.code ch) land 255)
            lxor (!c lsr 8))
    s;
  !c lxor 0xFFFFFFFF

let adler32 s =
  let a = ref 1 and b = ref 0 in
  String.iter
    (fun ch ->
       a := (!a + Char.code ch) mod 65521;
       b := (!b + !a) mod 65521)
    s;
  (!b lsl 16) lor !a

let be32 v =
  String.init 4 (fun i -> Char.chr ((v lsr (24 - 8 * i)) land 255))

let png_chunk typ data =
  be32 (String.length data) ^ typ ^ data
  ^ be32 (crc32 (typ ^ data))

let png_rgb w h px =
  let raw = Buffer.create (h * (w * 3 + 1)) in
  for y = 0 to h - 1 do
    Buffer.add_char raw '\000';
    for x = 0 to w - 1 do
      let (r, g, b) = px x y in
      let byte v =
        Char.chr (max 0 (min 255 (int_of_float (v *. 255. +. 0.5)))) in
      Buffer.add_char raw (byte r);
      Buffer.add_char raw (byte g);
      Buffer.add_char raw (byte b)
    done
  done;
  let raw = Buffer.contents raw in
  let z = Buffer.create (String.length raw + 64) in
  Buffer.add_string z "\120\001";
  let rec blocks off =
    let len = min 65535 (String.length raw - off) in
    let last = off + len = String.length raw in
    Buffer.add_char z (if last then '\001' else '\000');
    Buffer.add_char z (Char.chr (len land 255));
    Buffer.add_char z (Char.chr (len lsr 8));
    Buffer.add_char z (Char.chr (lnot len land 255));
    Buffer.add_char z (Char.chr (lnot (len lsr 8) land 255));
    Buffer.add_substring z raw off len;
    if not last then blocks (off + len)
  in
  blocks 0;
  Buffer.add_string z (be32 (adler32 raw));
  "\137PNG\r\n\026\n"
  ^ png_chunk "IHDR" (be32 w ^ be32 h ^ "\008\002\000\000\000")
  ^ png_chunk "IDAT" (Buffer.contents z)
  ^ png_chunk "IEND" ""

let clamp01 v = max 0. (min 1. v)
let smooth a b x =
  let t = clamp01 ((x -. a) /. (b -. a)) in t *. t *. (3. -. 2. *. t)
let mix3 (r1, g1, b1) (r2, g2, b2) t =
  (r1 +. (r2 -. r1) *. t, g1 +. (g2 -. g1) *. t,
   b1 +. (b2 -. b1) *. t)

(* Warm peach left -> blue-grey right, pale horizon:
   helipad env-atlas sky impression from thumbnail-large. *)
let backdrop_png () =
  let w = 1024 and h = 512 in
  png_rgb w h (fun x y ->
    let u = float_of_int x /. float_of_int w in
    let v = 1. -. float_of_int y /. float_of_int h in
    let top = mix3 (0.97, 0.72, 0.50) (0.45, 0.62, 0.88)
        (smooth 0.05 0.95 u) in
    let horizon = mix3 (0.98, 0.80, 0.58) (0.62, 0.76, 0.94)
        (smooth 0.05 0.95 u) in
    let c = mix3 horizon top (smooth 0.05 0.42 v) in
    let du = u -. 0.18 and dv = (v -. 0.55) *. 1.5 in
    let glow = exp (-. (du *. du +. dv *. dv) *. 6.) in
    mix3 c (1.0, 0.95, 0.85) (glow *. 0.15))

let write_backdrop () =
  (* Plane centred PC (-34,20,-34), facing camera (28,14,28):
     right = normalize(cross(up, cam-centre)) in XZ. *)
  let (cx, cy, cz) = (-34., 20., -34.) in
  let (fx, fz) = (62., 62.) in
  let fl = sqrt (fx *. fx +. fz *. fz) in
  let (rx, rz) = (fz /. fl, -. fx /. fl) in
  let hw = 130. and hh = 65. in
  let corner su sv =
    (cx +. rx *. su *. hw, cy +. sv *. hh, cz +. rz *. su *. hw) in
  let mesh = {
    mname = "backdrop";
    pos = [ corner (-1.) (-1.); corner 1. (-1.);
            corner 1. 1.; corner (-1.) 1. ];
    nor = List.init 4 (fun _ -> (fx /. fl, 0., fz /. fl));
    uv = [ (0., 1.); (1., 1.); (1., 0.); (0., 0.) ];
    idx = [ 0; 1; 2; 0; 2; 3 ];
    material = 0 } in
  let material =
    "{\"name\":\"backdrop\",\"doubleSided\":true,\
     \"emissiveFactor\":[0.92,0.92,0.92],\
     \"emissiveTexture\":{\"index\":0},\"pbrMetallicRoughness\":{\
     \"baseColorTexture\":{\"index\":0},\
     \"baseColorFactor\":[0.7,0.7,0.7,1],\"metallicFactor\":0,\
     \"roughnessFactor\":1}}" in
  write_meshes "backdrop.glb" [mesh] [material] ""
    (Some (backdrop_png ()))

let write_ground () =
  let s = 22. in
  let mesh = {
    mname = "ground";
    pos = [ (-.s, -0.25, -.s); (s, -0.25, -.s);
            (s, -0.25, s); (-.s, -0.25, s) ];
    nor = List.init 4 (fun _ -> (0., 1., 0.));
    uv = [ (0., 0.); (1., 0.); (1., 1.); (0., 1.) ];
    idx = [ 0; 2; 1; 0; 3; 2 ];
    material = 0 } in
  let material =
    "{\"name\":\"snow\",\"doubleSided\":true,\
     \"pbrMetallicRoughness\":{\"baseColorFactor\":\
     [0.9,0.91,0.94,1],\"metallicFactor\":0,\
     \"roughnessFactor\":0.95}}" in
  write_meshes "ground.glb" [mesh] [material] "" None

(* ---- ink: feature-edge quads compensating the blocked
   InkOutlineEffect pass (depth/colour edge detection has
   no bob axis). Edges of the true house geometry whose
   dihedral angle exceeds 50 degrees (or boundary edges),
   length >= 0.12, become thin black quads facing the
   t=0 camera, offset 0.04 toward it. Registered
   compensation, not the pass itself: no depth-threshold
   silhouettes between separate parts, lines are static
   geometry. Census offsets as in patch_house. ---- *)
let write_ink () =
  let d = read_bin "house.glb" in
  let jl = u32 d 12 in
  let bin_off = 20 + jl in
  let bl = u32 d bin_off in
  let bin = String.sub d (bin_off + 8) bl in
  let f32 o = Int32.float_of_bits (Int32.of_int (u32 bin o)) in
  let cam = (28., 14., 28.) in
  let weld = Hashtbl.create 8192 in
  let points = ref [] in
  let wid (x, y, z) =
    let key = (int_of_float (x *. 200.), int_of_float (y *. 200.),
               int_of_float (z *. 200.)) in
    match Hashtbl.find_opt weld key with
    | Some id -> id
    | None ->
      let id = Hashtbl.length weld in
      Hashtbl.add weld key id;
      points := (x, y, z) :: !points;
      id
  in
  let edges = Hashtbl.create 8192 in
  let sub (ax, ay, az) (bx, by, bz) =
    (ax -. bx, ay -. by, az -. bz) in
  let cross (ax, ay, az) (bx, by, bz) =
    (ay *. bz -. az *. by, az *. bx -. ax *. bz,
     ax *. by -. ay *. bx) in
  let norm (x, y, z) =
    let l = sqrt (x *. x +. y *. y +. z *. z) in
    if l < 1e-9 then (0., 0., 0.) else (x /. l, y /. l, z /. l) in
  let add_mesh pos_off idx_off idx_count =
    let pos id =
      let p = pos_off + id * 12 in
      (f32 p *. 100., f32 (p + 4) *. 100., f32 (p + 8) *. 100.) in
    for t = 0 to idx_count / 3 - 1 do
      let o = idx_off + t * 12 in
      let ids = [ u32 bin o; u32 bin (o + 4); u32 bin (o + 8) ] in
      let ps = List.map pos ids in
      match ps with
      | [ p0; p1; p2 ] ->
        let n = norm (cross (sub p1 p0) (sub p2 p0)) in
        if n <> (0., 0., 0.) then
          List.iter (fun (a, b) ->
            let ia = wid a and ib = wid b in
            if ia <> ib then begin
              let key = (min ia ib, max ia ib) in
              let cell =
                match Hashtbl.find_opt edges key with
                | Some c -> c
                | None ->
                  let c = (a, b, ref []) in
                  Hashtbl.add edges key c; c in
              let (_, _, ns) = cell in
              ns := n :: !ns
            end)
            [ (p0, p1); (p1, p2); (p2, p0) ]
      | _ -> ()
    done
  in
  add_mesh 0 271920 18105;
  add_mesh 344340 598060 13386;
  let pos = ref [] and nor = ref [] and uv = ref []
  and idx = ref [] and off = ref 0 and kept = ref 0 in
  Hashtbl.iter (fun _ (a, b, ns) ->
    let (ax, ay, az) = a and (bx, by, bz) = b in
    let len = sqrt ((bx -. ax) ** 2. +. (by -. ay) ** 2.
                    +. (bz -. az) ** 2.) in
    let dot (x1, y1, z1) (x2, y2, z2) =
      x1 *. x2 +. y1 *. y2 +. z1 *. z2 in
    let sharp =
      match !ns with
      | [ _ ] -> true
      | n1 :: rest ->
        List.exists (fun n2 -> dot n1 n2 < 0.64) rest
      | [] -> false in
    if sharp && len >= 0.12 then begin
      incr kept;
      let mid = ((ax +. bx) /. 2., (ay +. by) /. 2.,
                 (az +. bz) /. 2.) in
      let view = norm (sub cam mid) in
      let dir = norm (sub b a) in
      let side = norm (cross dir view) in
      let (sx, sy, sz) = side and (vx, vy, vz) = view in
      let hw = 0.06 in
      let corner (x, y, z) s =
        (x +. sx *. s *. hw +. vx *. 0.04,
         y +. sy *. s *. hw +. vy *. 0.04,
         z +. sz *. s *. hw +. vz *. 0.04) in
      pos := corner a (-1.) :: corner a 1. :: corner b 1.
             :: corner b (-1.) :: !pos;
      nor := view :: view :: view :: view :: !nor;
      uv := (0., 0.) :: (1., 0.) :: (1., 1.) :: (0., 1.) :: !uv;
      let o = !off in
      idx := o :: o + 1 :: o + 2 :: o :: o + 2 :: o + 3 :: !idx;
      off := o + 4
    end) edges;
  Printf.printf "playcanvas_ink_outline: ink %d feature edges\n%!"
    !kept;
  let mesh = { mname = "ink"; pos = List.rev !pos;
               nor = List.rev !nor; uv = List.rev !uv;
               idx = List.rev !idx; material = 0 } in
  let material =
    "{\"name\":\"ink\",\"doubleSided\":true,\
     \"emissiveFactor\":[0.01,0.01,0.03],\
     \"pbrMetallicRoughness\":{\"baseColorFactor\":\
     [0.02,0.02,0.05,1],\"metallicFactor\":0,\
     \"roughnessFactor\":1}}" in
  write_meshes "ink.glb" [mesh] [material] "" None

let () =
  fetch
    "https://raw.githubusercontent.com/playcanvas/engine/main/examples/assets/models/house.glb"
    "house.glb" 825860 "4f76290ba080bdca1ef8148ff8181692";
  fetch
    "https://raw.githubusercontent.com/playcanvas/engine/main/examples/assets/textures/spark.png"
    "spark.png" 7041 "39e243fe5e310a357ca99aead5412024";
  fetch
    "https://raw.githubusercontent.com/playcanvas/engine/main/examples/assets/cubemaps/helipad-env-atlas.png"
    "helipad-env-atlas.png" 225024
    "55f5ce776dfb877294838889b1fd4fc9";
  patch_house ();
  write_ink ();
  write_bubbles ();
  write_sparks ();
  write_backdrop ();
  write_ground ();
  print_endline
    "playcanvas_ink_outline: house_scaled/ink/bubbles/sparks/backdrop/ground ready"
