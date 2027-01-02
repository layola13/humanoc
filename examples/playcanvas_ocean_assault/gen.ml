(* Generator for examples/playcanvas_ocean_assault.
   PlayCanvas demos/ocean-assault semantic copy (engine
   MIT; sprite sheet from the upstream example assets).
   True asset, pinned fetch size+md5, never committed,
   no procedural proxy: ocean-assault.png atlas
   (512x304) + ocean-assault.json frame map + sounds
   mp3/json registered in main.rt (audio not rendered).
   Upstream is a 192x256 orthographic sprite shooter
   (Camera/Sprite/Sound systems, clear #2659a8, sea
   tile 64 tiled, Z layers sea0/island1/boat2/shadow3/
   enemy5/player7/shot8/orb11, shadow offset (+6,-8)
   colour (0.03,0.07,0.2) opacity 0.38). Humanoc: the
   thumbnail-frame composition as textured quads in a
   3D plane (bob z-up, x right, z up, camera at -y),
   192 wide x 108 visible (landscape crop registered),
   boss airship + boat + 4 raiders + player + orbs +
   island edge at thumbnail positions (calibration
   registered, gameplay/animation blocked). Sprites
   ride emissiveTexture+baseColorTexture atlas material
   alphaMode MASK (unlit upstream sprite look).
   Run: (cd examples/playcanvas_ocean_assault
         && ocaml gen.ml) *)
#load "unix.cma";;

let fail fmt =
  Printf.ksprintf
    (fun msg ->
       prerr_endline ("playcanvas_ocean_assault gen: " ^ msg); exit 1)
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
    Printf.printf "playcanvas_ocean_assault: %s cached (size+md5 ok)\n%!" name
  else begin
    Printf.printf "playcanvas_ocean_assault: fetching %s\n%!" url;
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
       \"humanoc playcanvas_ocean_assault gen\"},\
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
  Printf.printf "playcanvas_ocean_assault: %s written\n%!" name


(* ---- sprite quads from the true atlas ---- *)
(* frame rects verbatim from ocean-assault.json
   (x, y, w, h in the 512x304 atlas) *)
let frames = [
  ("sea-0", (167, 1, 64, 64));
  ("island-1", (62, 1, 104, 76));
  ("boss-0", (1, 159, 132, 58));
  ("boat-0", (265, 218, 16, 32));
  ("dart-0", (126, 251, 16, 16));
  ("player-level-0", (464, 218, 24, 24));
  ("orb-0", (13, 293, 8, 8));
  ("shot-0", (8, 293, 4, 10));
  ("needle-0", (8, 293, 4, 10));
]

let quad pos nor uv idx (cx, cz, depth) (w, h) frame =
  let (fx, fy, fw, fh) = List.assoc frame frames in
  let u0 = float_of_int fx /. 512.
  and u1 = float_of_int (fx + fw) /. 512.
  and v0 = float_of_int fy /. 304.
  and v1 = float_of_int (fy + fh) /. 304. in
  let x0 = cx -. w /. 2. and x1 = cx +. w /. 2.
  and z0 = cz -. h /. 2. and z1 = cz +. h /. 2. in
  let base = List.length !pos in
  (* glTF Y-up: (x, up, -depth) -> bob (x, depth, up) *)
  pos := (x1, z1, -.depth) :: (x0, z1, -.depth)
         :: (x1, z0, -.depth) :: (x0, z0, -.depth) :: !pos;
  for _ = 1 to 4 do nor := (0., 0., 1.) :: !nor done;
  uv := (u1, v0) :: (u0, v0) :: (u1, v1) :: (u0, v1) :: !uv;
  idx := (base + 2) :: (base + 1) :: base
         :: (base + 3) :: (base + 1) :: (base + 2) :: !idx

let mesh_of name material quads =
  let pos = ref [] and nor = ref [] and uv = ref []
  and idx = ref [] in
  List.iter (fun (c, s, f) -> quad pos nor uv idx c s f) quads;
  { mname = name; pos = List.rev !pos; nor = List.rev !nor;
    uv = List.rev !uv; idx = List.rev !idx; material }

let sprite_mat name alpha_mode cutoff (r, g, b, a) emissive =
  Printf.sprintf
    "{\"name\":\"%s\",\"doubleSided\":true,\
     \"alphaMode\":\"%s\",\"alphaCutoff\":%g,\
     \"emissiveFactor\":[%g,%g,%g],\
     \"emissiveTexture\":{\"index\":0},\
     \"pbrMetallicRoughness\":{\
     \"baseColorTexture\":{\"index\":0},\
     \"baseColorFactor\":[%g,%g,%g,%g],\
     \"metallicFactor\":0,\"roughnessFactor\":1}}"
    name alpha_mode cutoff
    (if emissive then 0.8 else 0.)
    (if emissive then 0.8 else 0.)
    (if emissive then 0.8 else 0.) r g b a

let () =
  let base =
    "https://raw.githubusercontent.com/playcanvas/engine/main/examples/assets/" in
  fetch (base ^ "sprites/ocean-assault.png")
    "ocean-assault.png" 11843
    "5c443db3fea935f2b1003399cdf37a9f";
  fetch (base ^ "sprites/ocean-assault.json")
    "ocean-assault.json" 10786
    "b5e3c7d75dd5c96b7e9aab311ec98634";
  fetch (base ^ "sounds/ocean-assault.mp3")
    "ocean-assault.mp3" 87791
    "832864eb305ac58fb2d8ce3c7ddfff0b";
  fetch (base ^ "sounds/ocean-assault.json")
    "ocean-assault-sounds.json" 634
    "bb77cc14441f95d5a0d694ddace07a1d";
  let atlas = read_bin "ocean-assault.png" in
  let sea_quads =
    List.concat_map (fun ix ->
      List.map (fun iz ->
        ((32. +. 64. *. float_of_int ix,
          20. +. 64. *. float_of_int iz, 2.),
         (64., 64.), "sea-0")) [0; 1]) [0; 1; 2] in
  (* thumbnail-frame composition (192x108 visible):
     boss top-right, boat left, raiders mid, player
     bottom-centre-left, island along the bottom edge *)
  let sprites = [
    ((118., 78., -1.0), (132., 58.), "boss-0");
    ((26., 80., -0.6), (16., 32.), "boat-0");
    ((34., 50., -0.8), (16., 16.), "dart-0");
    ((72., 40., -0.8), (16., 16.), "dart-0");
    ((134., 44., -0.8), (16., 16.), "dart-0");
    ((176., 64., -0.8), (16., 16.), "dart-0");
    ((80., 16., -1.2), (24., 24.), "player-level-0");
    ((12., 100., -1.4), (8., 8.), "orb-0");
    ((14., 70., -1.4), (8., 8.), "orb-0");
    ((16., 40., -1.4), (8., 8.), "orb-0");
    ((50., 16., -1.4), (8., 8.), "orb-0");
    ((68., 56., -1.4), (8., 8.), "orb-0");
    ((140., 30., -1.4), (8., 8.), "orb-0");
    ((70., 54., -1.3), (4., 10.), "shot-0");
    ((78., 54., -1.3), (4., 10.), "shot-0");
    ((72., 28., -1.3), (4., 10.), "needle-0");
  ] in
  let shadows =
    List.map (fun ((cx, cz, _), s, f) ->
      ((cx +. 6., cz -. 8., 0.5), s, f))
      (List.filter (fun (_, _, f) ->
         f = "boss-0" || f = "dart-0" || f = "dart-0"
         || f = "player-level-0") sprites) in
  write_meshes "scene.glb"
    [ mesh_of "sea" 0 sea_quads;
      mesh_of "island" 1
        [ ((108., -16., 1.0), (104., 76.), "island-1") ];
      mesh_of "shadows" 2 shadows;
      mesh_of "sprites" 1 sprites ]
    [ sprite_mat "sea" "OPAQUE" 0.5 (1., 1., 1., 1.) true;
      sprite_mat "sprite" "MASK" 0.5 (1., 1., 1., 1.) true;
      sprite_mat "shadow" "BLEND" 0.5
        (0.03, 0.07, 0.2, 0.38) false ]
    [ ("image/png", atlas) ] [ (1, 0) ];
  Printf.printf "playcanvas_ocean_assault: scene.glb done\n%!"
