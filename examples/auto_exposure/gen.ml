(* Generator for examples/auto_exposure: Bevy
   examples/3d/auto_exposure.rs semantic copy (MIT/Apache-2.0
   bevy). Original: a dim box around the camera with a slot to a
   bright skybox, so rotating the camera swings the metered
   luminance and AutoExposure (compute-shader histogram metering,
   not on WebGL) adapts brightness like a human eye. Camera bevy
   (1,0,0) looking at origin + AutoExposure (metering mask
   textures/basic_metering_mask.png) + Skybox pisa ktx2 at
   brightness lux::DIRECT_SUNLIGHT; compensation curve
   LinearSpline [(9,-2),(13,0),(15,0),(17,2)] EV100->stops;
   walls: Plane3d normal -Z half_size (2,0.5) at levels -1..=1,
   sides +-X/+-Z, centre side*2 + Y*level, skipping level 0 +Z
   (the slot), colour srgb(0.5+side.x*0.5, 0.75-level*0.25,
   0.5+side.z*0.5); GlobalAmbientLight brightness 0; PointLight
   intensity 2000 at origin; Left/Right rotate camera about Y,
   C toggles compensation curve, M metering mask, V visualises
   mask, UI text shows toggle state.
   Bevy Y-up (x,y,z) -> humanoc Z-up (x,-z,y): camera (1,0,0),
   levels become z=-1/0/1, bevy +-X walls stay x=+-2 (width along
   humanoc Y), bevy +-Z walls become y=-+2 (width along X), the
   skipped level-0 +Z wall is the y=-2 slot. Wall planes become
   thin closed boxes (GLB parts must be watertight solids).
   Auto exposure metering/adaptation itself is BLOCKED: bob
   render is one static exposure and there is no histogram
   metering loop, so nothing adapts as the view swings. What is
   wired is the real exposure= project key (pipe_writer emits
   bob exposure=), pinned to one frozen adapted state calibrated
   to this example: the static t=0 camera faces the dim -X walls
   with the bright slot out of frame, i.e. the dim end of the
   compensation curve, EV100 9 -> -2 stops, so exposure=-2.
   Probe (320x180 still, mean luma YAVG): no key (bob auto)
   125.4, exposure=-2 85.7, exposure=+2 186.6; -2 restores the
   dim-box / bright-slot contrast the example is about. The
   scene geometry/colours/light are copied exactly and the
   bright skybox is approximated by a neon panel + area light
   outside the slot (labelled in auto_exposure.humanoc).
   Parts are GLB via tools/hb_geometry.ml (hb_geometry cuboid); run with cwd = this directory:
     (cd examples/auto_exposure && ocaml gen.ml) *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/bevy_asset.ml";;
#use "../../tools/png_palette.ml";;

let dir = Filename.dirname Sys.argv.(0)

(* (name, centre, size, colour) for the 11 walls, computed with
   the original loop: level -1..1, sides +-X/+-Z in bevy space,
   skip level 0 side +Z. *)
let walls =
  let acc = ref [] in
  for level = -1 to 1 do
    List.iter
      (fun (sx, sz, tag) ->
        if not (level = 0 && sz = 1.) then begin
          let colour =
            (0.5 +. (sx *. 0.5), 0.75 -. (float_of_int level *. 0.25),
             0.5 +. (sz *. 0.5))
          in
          (* bevy centre (2*sx, level, 2*sz) -> humanoc
             (2*sx, -2*sz, level); plane 4 wide x 1 high *)
          let centre =
            (2. *. sx, -2. *. sz, float_of_int level)
          in
          let size =
            if sx <> 0. then (0.06, 4., 1.) else (4., 0.06, 1.)
          in
          let lname =
            if level < 0 then "lm1" else if level = 0 then "l0" else "lp1"
          in
          acc := (Printf.sprintf "wall_%s_%s" tag lname, centre, size,
                  colour) :: !acc
        end)
      [ (-1., 0., "nx"); (1., 0., "px"); (0., -1., "nz"); (0., 1., "pz") ]
  done;
  List.rev !acc

(* --- KTX2 RGB9E5 cubemap face decode (pisa, ssr copy) --- *)
let read_all path =
  let ic = open_in_bin path in
  let n = in_channel_length ic in
  let s = really_input_string ic n in
  close_in ic; s

let u32le s o =
  Char.code s.[o] lor (Char.code s.[o + 1] lsl 8)
  lor (Char.code s.[o + 2] lsl 16) lor (Char.code s.[o + 3] lsl 24)

let decode_pisa_face ~face ~exposure dst =
  Bevy_asset.fetch "assets/environment_maps"
    [ ("pisa_specular_rgb9e5_zstd.ktx2", 6792052,
       "8cc9eaee2fb6b8a2b82dd34a30277957") ];
  let s = read_all "pisa_specular_rgb9e5_zstd.ktx2" in
  if String.sub s 1 3 <> "KTX" then failwith "pisa: not KTX2";
  let vk = u32le s 12 and w = u32le s 20 and h = u32le s 24 in
  let faces = u32le s 36 and scheme = u32le s 44 in
  if vk <> 123 || w <> 512 || h <> 512 || faces <> 6 || scheme <> 2
  then failwith "pisa: want 512x512x6 RGB9E5 zstd KTX2";
  let off = u32le s 80 and len = u32le s 88 in
  let oc = open_out_bin "pisa_l0.zst" in
  output_string oc (String.sub s off len); close_out oc;
  let code =
    Sys.command "zstd -d -f -q pisa_l0.zst -o pisa_l0.raw"
  in
  if code <> 0 then
    failwith "pisa: zstd CLI required to decode ktx2 (fail-loud)";
  let raw = read_all "pisa_l0.raw" in
  if String.length raw <> 512 * 512 * 4 * 6 then
    failwith "pisa: level0 size mismatch";
  let out = Bytes.make (512 * 512 * 3) '\000' in
  for y = 0 to 511 do
    for x = 0 to 511 do
      let i = (face * 512 * 512) + (y * 512) + x in
      let v = u32le raw (i * 4) in
      let e = (v lsr 27) land 31 in
      let scale = Float.ldexp 1.0 (e - 24) in
      let ch shift =
        let lin = float_of_int ((v lsr shift) land 511) *. scale in
        let t = lin *. exposure in
        let y' =
          t *. (2.51 *. t +. 0.03)
          /. (t *. (2.43 *. t +. 0.59) +. 0.14)
        in
        int_of_float
          (255. *. (max 0. (min 1. y')) ** (1. /. 2.2))
      in
      (* rows unflipped here: the sky plate's inverted v
         compensates bob uv=true bottom-up sampling *)
      let o = (y * 512 + x) * 3 in
      Bytes.set out o (Char.chr (ch 0));
      Bytes.set out (o + 1) (Char.chr (ch 9));
      Bytes.set out (o + 2) (Char.chr (ch 18))
    done
  done;
  Png_palette.write_png_rgb8 dst 512 512 (Bytes.to_string out);
  (try Sys.remove "pisa_l0.zst" with _ -> ());
  (try Sys.remove "pisa_l0.raw" with _ -> ())
(* Closed UV plate GLB (detail line A 2026-12-31, lighting
   copy): a bare single quad is not watertight and fails
   hb_cli verify, a textured cuboid shows its back face.
   Closed prism: front face carries the picture UVs, back
   and side faces have UVs collapsed to the corner pixel.
   Scene Z-up -> glTF Y-up (x,z,-y). UV v is inverted
   (bottom verts v=1) because bob uv=true samples the
   picture bottom-up. *)
let write_plate path (cx, cy, cz) (ux, uy, uz) (vx, vy, vz) hu hv thick =
  let n =
    (uy *. vz -. uz *. vy, uz *. vx -. ux *. vz, ux *. vy -. uy *. vx)
  in
  let (nx, ny, nz) = n in
  let corner su sv sn =
    (cx +. (su *. hu *. ux) +. (sv *. hv *. vx)
     +. (sn *. thick /. 2. *. nx),
     cy +. (su *. hu *. uy) +. (sv *. hv *. vy)
     +. (sn *. thick /. 2. *. ny),
     cz +. (su *. hu *. uz) +. (sv *. hv *. vz)
     +. (sn *. thick /. 2. *. nz))
  in
  (* front 0..3 (logo UV), back 4..7 (collapsed UV) *)
  let verts =
    [ (corner (-1.) (-1.) 1., (0., 1.));
      (corner 1. (-1.) 1., (1., 1.));
      (corner 1. 1. 1., (1., 0.));
      (corner (-1.) 1. 1., (0., 0.));
      (corner (-1.) (-1.) (-1.), (0., 0.));
      (corner 1. (-1.) (-1.), (0., 0.));
      (corner 1. 1. (-1.), (0., 0.));
      (corner (-1.) 1. (-1.), (0., 0.)) ]
  in
  let tris =
    [ 0; 1; 2; 0; 2; 3; (* front *)
      5; 4; 7; 5; 7; 6; (* back *)
      4; 5; 1; 4; 1; 0; (* bottom *)
      3; 2; 6; 3; 6; 7; (* top *)
      4; 0; 3; 4; 3; 7; (* left *)
      1; 5; 6; 1; 6; 2 (* right *) ]
  in
  let bin = Buffer.create 512 in
  let f32 v =
    let bits = Int32.bits_of_float v in
    for i = 0 to 3 do
      Buffer.add_char bin
        (Char.chr
           (Int32.to_int
              (Int32.logand
                 (Int32.shift_right_logical bits (8 * i)) 0xffl)))
    done
  in
  let u32 buf v =
    for i = 0 to 3 do
      Buffer.add_char buf (Char.chr ((v lsr (8 * i)) land 0xff))
    done
  in
  List.iter (fun ((x, y, z), _) -> f32 x; f32 z; f32 (-.y)) verts;
  List.iter
    (fun _ -> f32 nx; f32 nz; f32 (-.ny))
    verts;
  List.iter (fun (_, (u, v)) -> f32 u; f32 v) verts;
  List.iter (u32 bin) tris;
  let bin_s = Buffer.contents bin in
  let name = Filename.chop_suffix path ".glb" in
  let json =
    Printf.sprintf
      "{\"asset\":{\"version\":\"2.0\"},\"scene\":0,\
       \"scenes\":[{\"nodes\":[0]}],\
       \"nodes\":[{\"name\":\"%s\",\"mesh\":0}],\
       \"meshes\":[{\"name\":\"%s\",\"primitives\":[{\"attributes\":\
       {\"POSITION\":0,\"NORMAL\":1,\"TEXCOORD_0\":2},\"indices\":3,\
       \"material\":0}]}],\
       \"materials\":[{\"pbrMetallicRoughness\":\
       {\"baseColorFactor\":[1,1,1,1],\"metallicFactor\":0,\
       \"roughnessFactor\":1},\"doubleSided\":true}],\
       \"accessors\":[\
       {\"bufferView\":0,\"componentType\":5126,\"count\":8,\"type\":\"VEC3\",\
       \"min\":[-4,-1,-2],\"max\":[4,1,2]},\
       {\"bufferView\":1,\"componentType\":5126,\"count\":8,\"type\":\"VEC3\"},\
       {\"bufferView\":2,\"componentType\":5126,\"count\":8,\"type\":\"VEC2\"},\
       {\"bufferView\":3,\"componentType\":5125,\"count\":36,\"type\":\"SCALAR\"}],\
       \"bufferViews\":[\
       {\"buffer\":0,\"byteOffset\":0,\"byteLength\":96,\"target\":34962},\
       {\"buffer\":0,\"byteOffset\":96,\"byteLength\":96,\"target\":34962},\
       {\"buffer\":0,\"byteOffset\":192,\"byteLength\":64,\"target\":34962},\
       {\"buffer\":0,\"byteOffset\":256,\"byteLength\":144,\"target\":34963}],\
       \"buffers\":[{\"byteLength\":400}]}"
      name name
  in
  let pad s c =
    let r = String.length s mod 4 in
    if r = 0 then s else s ^ String.make (4 - r) c
  in
  let json = pad json ' ' in
  let oc = open_out_bin path in
  let hdr = Buffer.create 64 in
  let hu32 v =
    for i = 0 to 3 do
      Buffer.add_char hdr (Char.chr ((v lsr (8 * i)) land 0xff))
    done
  in
  Buffer.add_string hdr "glTF"; hu32 2;
  hu32 (12 + 8 + String.length json + 8 + String.length bin_s);
  hu32 (String.length json); Buffer.add_string hdr "JSON";
  output_string oc (Buffer.contents hdr);
  output_string oc json;
  let hdr2 = Buffer.create 8 in
  let hu32' v =
    for i = 0 to 3 do
      Buffer.add_char hdr2 (Char.chr ((v lsr (8 * i)) land 0xff))
    done
  in
  hu32' (String.length bin_s); Buffer.add_string hdr2 "BIN\000";
  output_string oc (Buffer.contents hdr2);
  output_string oc bin_s;
  close_out oc

(* Scene composition (camera/lights/exposure/parts) lives in
   main.rt (Rattle ECS); this script only generates wall/panel
   GLBs. Wall colours in main.rt are the srgb formula values
   converted to linear (0.75->0.522, 0.5->0.214). *)
let () =
  List.iter
    (fun (name, centre, size, _) ->
      Hb_geometry.box_scene (dir ^ "/" ^ name ^ ".glb") centre size 0.)
    walls;
  (* True pisa skybox face outside the y=-2 slot (detail line
     A 2026-12-31): upstream Skybox is the pisa ktx2 at
     DIRECT_SUNLIGHT; decode the +Z face (face 4, the slot
     direction) pinned+md5 as ssr does, on a closed UV plate
     facing the box interior (u=-X is screen-right looking
     -Y, normal +Y). Bright exterior vs dim box is the
     exposure contrast the example is about. *)
  decode_pisa_face ~face:4 ~exposure:0.8 "pisa_posz.png";
  write_plate (dir ^ "/sky_panel.glb") (0., -4.2, 0.)
    (-1., 0., 0.) (0., 0., 1.) 5.5 3.25 0.3;
  Printf.printf "auto_exposure: %d walls + pisa sky panel written\n"
    (List.length walls)
