(* Bevy examples/3d/scrolling_fog.rs -> GLB parts
   (MIT/Apache upstream, attribution retained). Semantics
   copied: ground Cuboid(64,1,64) black roughness 1 at bevy
   (0,-0.5,0); pillar Cuboid(2,9,2) black at bevy
   (-10,4.5,-11) standing between camera and sun. Bevy
   y-up -> bob z-up (x,y,z)->(x,-z,y): ground box centred
   (0,0,-0.5) size (64,64,1), pillar centred (-10,11,4.5)
   size (2,2,9). Two stand-ins, registered in
   scrolling_fog.humanoc: a dark backdrop sphere r=60 (the
   upstream black-ish clear colour / sky behind the fog)
   and a warm neon sun disc r=2.2 far behind the pillar
   along the light direction, so the sun peeking past the
   pillar + Bloom glow is visible (upstream has no disc
   mesh; the directional light itself + volumetric fog
   make the glow). Line4 residual 2026-12-31: the TRUE
   FogVolume density texture volumes/fog_noise.ktx2
   (64^3 R32F, mean density 0.285, pinned fetch size+md5,
   never committed) is decoded here; three depth slices
   become alpha textures on view-facing fog planes along
   the camera ray, so density variation is the real noise
   (scrolling offset / raymarch still blocked, fog= in
   the .humanoc carries the uniform component).
   Default part format is GLB, not OBJ (AGENTS.md), via
   tools/hb_geometry.ml (hb_geometry); run with cwd = this directory
   (tools/humanoc.ml does that on every build/render);
   generated .glb parts are gitignored. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/bevy_asset.ml";;
#use "../../tools/png_palette.ml";;

(* RGBA8 PNG writer (stored deflate), alpha = density. *)
let write_png_rgba path w h raw =
  let scan = Buffer.create (h * (1 + w * 4)) in
  for y = 0 to h - 1 do
    Buffer.add_char scan '\000';
    Buffer.add_substring scan raw (y * w * 4) (w * 4)
  done;
  let scan = Buffer.contents scan in
  let z = Buffer.create (String.length scan + 64) in
  Buffer.add_string z "\120\001";
  let pos = ref 0 in
  while !pos < String.length scan do
    let len = min 65535 (String.length scan - !pos) in
    Buffer.add_char z
      (Char.chr (if !pos + len = String.length scan then 1 else 0));
    Buffer.add_char z (Char.chr (len land 0xFF));
    Buffer.add_char z (Char.chr ((len lsr 8) land 0xFF));
    let nlen = len lxor 0xFFFF in
    Buffer.add_char z (Char.chr (nlen land 0xFF));
    Buffer.add_char z (Char.chr ((nlen lsr 8) land 0xFF));
    Buffer.add_substring z scan !pos len;
    pos := !pos + len
  done;
  let a = ref 1 and bb = ref 0 in
  String.iter
    (fun ch ->
       a := (!a + Char.code ch) mod 65521;
       bb := (!bb + !a) mod 65521)
    scan;
  Buffer.add_string z
    (Png_palette.be32_bytes ((!bb lsl 16) lor !a));
  let chunk oc typ data =
    output_string oc (Png_palette.be32_bytes (String.length data));
    output_string oc typ;
    output_string oc data;
    output_string oc
      (Png_palette.be32_bytes (Png_palette.crc32 (typ ^ data)))
  in
  let oc = open_out_bin path in
  output_string oc "\137PNG\r\n\026\n";
  chunk oc "IHDR"
    (Png_palette.be32_bytes w ^ Png_palette.be32_bytes h
     ^ "\008\006\000\000\000");
  chunk oc "IDAT" (Buffer.contents z);
  chunk oc "IEND" "";
  close_out oc

(* Decode one z slice of the true 64^3 R32F density volume
   (KTX2 header 80 + level index 24, data at 200, no
   supercompression) to a 256x256 bilinear alpha PNG. *)
let fog_slice ktx zslice alpha_scale out =
  let s = Png_palette.read_file ktx in
  if String.length s <> 1048776 then
    failwith "scrolling_fog: fog_noise.ktx2 size mismatch";
  let density x y =
    let i = 200 + (((zslice * 64) + y) * 64 + x) * 4 in
    let bits =
      Int32.of_int
        (Char.code s.[i]
         lor (Char.code s.[i + 1] lsl 8)
         lor (Char.code s.[i + 2] lsl 16)
         lor (Char.code s.[i + 3] lsl 24))
    in
    Int32.float_of_bits bits
  in
  let sample u v =
    let u = max 0. (min 1. u) and v = max 0. (min 1. v) in
    let x = u *. 63. and y = v *. 63. in
    let x0 = int_of_float x and y0 = int_of_float y in
    let x1 = min 63 (x0 + 1) and y1 = min 63 (y0 + 1) in
    let fx = x -. float x0 and fy = y -. float y0 in
    (density x0 y0 *. (1. -. fx) *. (1. -. fy))
    +. (density x1 y0 *. fx *. (1. -. fy))
    +. (density x0 y1 *. (1. -. fx) *. fy)
    +. (density x1 y1 *. fx *. fy)
  in
  let raw = Bytes.create (256 * 256 * 4) in
  for py = 0 to 255 do
    for px = 0 to 255 do
      (* Line1 2026-12-31: 3x3 blur -- raw slices rendered
         speckled/mottled vs the original soft raymarched
         fog (TAA+jitter); density structure stays the true
         noise, only softened. *)
      let u = float px /. 255. and v = float py /. 255. in
      let d =
        (sample (u -. 0.02) (v -. 0.02)
         +. sample u (v -. 0.02)
         +. sample (u +. 0.02) (v -. 0.02)
         +. sample (u -. 0.02) v +. sample u v
         +. sample (u +. 0.02) v
         +. sample (u -. 0.02) (v +. 0.02)
         +. sample u (v +. 0.02)
         +. sample (u +. 0.02) (v +. 0.02))
        /. 9.
      in
      let i = ((py * 256) + px) * 4 in
      Bytes.set raw i (Char.chr 132);
      Bytes.set raw (i + 1) (Char.chr 146);
      Bytes.set raw (i + 2) (Char.chr 164);
      Bytes.set raw (i + 3)
        (Char.chr
           (int_of_float
              (255. *. min 1. (d *. alpha_scale))))
    done
  done;
  write_png_rgba out 256 256 (Bytes.to_string raw)

let () =
  Hb_geometry.box_scene "ground.glb" (0., 0., -0.5) (64., 64., 1.) 0.;
  Hb_geometry.box_scene "pillar.glb" (-10., 11., 4.5) (2., 2., 9.) 0.;
  Hb_geometry.sphere_scene "backdrop.glb" (0., 0., 0.) 60. 48 32;
  (* Sun disc: pillar centre + 26 * (direction to the sun).
     Sun at bevy (-5,5,-7) shining at origin, so toward-sun
     bevy (-0.495,0.495,-0.693) -> scene (-0.495,0.693,0.495);
     disc centre (-10,11,4.5) + 26*that, offset +x a touch
     so it peeks past the pillar edge as upstream. *)
  Hb_geometry.sphere_scene "sun_disc.glb" (-20.9, 29., 17.4) 2.0 32 24;
  (* True density slices on view-facing planes along the
     upstream camera ray (0,0,2)->(-5,6,3.5); plane yaw
     39.8deg makes the box face perpendicular to the ray. *)
  Bevy_asset.fetch "assets/volumes"
    [ ("fog_noise.ktx2", 1048776,
       "90f4cc47c6f3f9e70a0b1e5d1737e32c") ];
  fog_slice "fog_noise.ktx2" 10 0.06 "fog_slice0.png";
  fog_slice "fog_noise.ktx2" 26 0.08 "fog_slice1.png";
  fog_slice "fog_noise.ktx2" 42 0.10 "fog_slice2.png";
  fog_slice "fog_noise.ktx2" 58 0.12 "fog_slice3.png";
  fog_slice "fog_noise.ktx2" 18 0.07 "fog_slice_ground.png";
  Hb_geometry.box_scene "fog0.glb" (-3.5, 4.2, 2.8)
    (18., 0.1, 10.) 39.8;
  Hb_geometry.box_scene "fog1.glb" (-7., 8.4, 3.6)
    (26., 0.1, 14.) 39.8;
  Hb_geometry.box_scene "fog2.glb" (-13., 15.6, 5.)
    (40., 0.1, 22.) 39.8;
  (* Detail (line1 2026-12-31): fourth far slice + a low
     ground-fog layer (density pooling over the ground plane)
     + two sun halo shells so the sun reads as fog glow, not
     a hard disc. *)
  Hb_geometry.box_scene "fog3.glb" (-19., 22.8, 6.5)
    (56., 0.1, 30.) 39.8;
  Hb_geometry.box_scene "fog_ground.glb" (-6., 7., 0.7)
    (34., 34., 0.1) 0.;
  Hb_geometry.sphere_scene "sun_halo.glb" (-20.9, 29., 17.4)
    3.8 32 24;
  Hb_geometry.sphere_scene "sun_halo2.glb" (-20.9, 29., 17.4)
    6.5 32 24;
  print_endline "scrolling_fog: 11 glb parts + 5 true density slices"
