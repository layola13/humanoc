(* Bevy examples/3d/light_textures.rs -> GLB parts (MIT/Apache
   upstream). Semantics copied, default state: silver Cuboid
   3x3x3 at origin rotated rotate_y(pi/3) (rotating 0.02 rad/
   frame upstream), inside an inverted silver Cuboid 13x13x13
   room; camera bevy (0,2.5,9) -> origin; SpotLight at bevy
   (6,1,2) -> origin, colour srgb(1,1,0.8), intensity 1e7,
   inner = outer angle 0.25 rad, shadows on, modulated by
   SpotLightTexture torch_spotlight_texture.png (the default
   selected/shown light); DirectionalLight at bevy (8,8,4) ->
   origin, illuminance CLEAR_SUNRISE = 400 lux with NO texture
   in this state (its caustic texture + AMBIENT_DAYLIGHT only
   apply when the directional light is selected/shown; the
   point light with faces cubemap texture starts hidden);
   yellow gizmo cone outlines the spotlight.
   Equivalence: bob/project form has sun/point/area lights only
   (no spot shape, no light textures -- spotlight example
   precedent). A light texture is angular modulation of the
   beam; here that modulation is done physically: a point
   light inside a square housing tube (aperture half-angle
   atan(0.3/1.2) = 0.245 rad ~ outer_angle 0.25) shining
   through a true-torch gobo plate at the aperture, so bob
   path tracing casts the patterned beam/shadow for real. The
   pattern is the TRUE torch PNG (pinned size+md5, alpha plate, traced spp2 registered);
   the housing/gobo are visible geometry at frame right where
   upstream draws only the gizmo cone (kept as yellow edge
   bars on the housing). This script also writes
   light_textures.humanoc (bloom_3d precedent).
   Bevy Y-up -> bob Z-up: (x,y,z) -> (x,-z,y); parts below are
   already in bob scene coordinates. The room's front wall is
   omitted (upstream inverted cube is backface-culled from the
   camera outside it; bob has no culling, a solid front wall
   would block the view).
   Parts are GLB (AGENTS.md default, not OBJ) via hb_geometry (tools/hb_geometry.ml -> hb_cli geometry);
   run with cwd = this directory:
     (cd examples/light_textures && ocaml gen.ml)
   Generated .glb parts are gitignored, regenerated every render. *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/bevy_asset.ml";;
#use "../../tools/png_palette.ml";;

(* Line4 residual: TRUE torch_spotlight_texture.png as a
   physical gobo -- decode the pinned PNG, write a black
   RGBA plate whose alpha = 255 - luminance, so the point
   light shining through it casts the real torch pattern. *)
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
  Buffer.add_string z (Png_palette.be32_bytes ((!bb lsl 16) lor !a));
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

let torch_gobo () =
  Bevy_asset.fetch "assets/lightmaps"
    [ ("torch_spotlight_texture.png", 94995,
       "7bd81aaa5f2e0073898b8e1f94b0af12") ];
  let s = Png_palette.read_file "torch_spotlight_texture.png" in
  let w = ref 0 and h = ref 0 in
  let idat = Buffer.create 65536 in
  let pos = ref 8 in
  while !pos + 8 <= String.length s do
    let len = Png_palette.be32 s !pos in
    let typ = String.sub s (!pos + 4) 4 in
    let data = String.sub s (!pos + 8) len in
    (match typ with
     | "IHDR" ->
         w := Png_palette.be32 data 0;
         h := Png_palette.be32 data 4;
         if Char.code data.[8] <> 8 || Char.code data.[9] <> 2
            || Char.code data.[12] <> 0 then
           failwith "light_textures: want non-interlaced RGB8 torch"
     | "IDAT" -> Buffer.add_string idat data
     | _ -> ());
    pos := !pos + 12 + len
  done;
  let raw = Png_palette.inflate_zlib (Buffer.contents idat) in
  let stride = !w * 3 in
  let out = Bytes.create (!w * !h * 4) in
  let prev = ref (Bytes.make stride '\000') in
  for y = 0 to !h - 1 do
    let filter = Char.code raw.[y * (stride + 1)] in
    let row =
      Bytes.of_string
        (String.sub raw ((y * (stride + 1)) + 1) stride)
    in
    for x = 0 to stride - 1 do
      let a =
        if x < 3 then 0 else Char.code (Bytes.get row (x - 3))
      in
      let b = Char.code (Bytes.get !prev x) in
      let c =
        if x < 3 then 0 else Char.code (Bytes.get !prev (x - 3))
      in
      let v = Char.code (Bytes.get row x) in
      let r =
        match filter with
        | 0 -> v
        | 1 -> v + a
        | 2 -> v + b
        | 3 -> v + ((a + b) / 2)
        | 4 ->
            let p = a + b - c in
            let pa = abs (p - a) and pb = abs (p - b)
            and pc = abs (p - c) in
            v + (if pa <= pb && pa <= pc then a
                 else if pb <= pc then b else c)
        | _ -> failwith "light_textures: bad PNG filter"
      in
      Bytes.set row x (Char.chr (r land 0xFF))
    done;
    prev := row;
    for x = 0 to !w - 1 do
      let lum = Char.code (Bytes.get row (x * 3)) in
      let o = ((y * !w) + x) * 4 in
      Bytes.set out o '\000';
      Bytes.set out (o + 1) '\000';
      Bytes.set out (o + 2) '\000';
      Bytes.set out (o + 3) (Char.chr (255 - lum))
    done
  done;
  write_png_rgba "torch_gobo.png" !w !h (Bytes.to_string out)


type vec = float * float * float

let add (a, b, c) (d, e, f) : vec = (a +. d, b +. e, c +. f)
let sub (a, b, c) (d, e, f) : vec = (a -. d, b -. e, c -. f)
let scale s (a, b, c) : vec = (s *. a, s *. b, s *. c)
let cross (a, b, c) (d, e, f) : vec =
  (b *. f -. c *. e, c *. d -. a *. f, a *. e -. b *. d)
let dot (a, b, c) (d, e, f) = a *. d +. b *. e +. c *. f
let norm v =
  let l = sqrt (dot v v) in
  if l < 1e-12 then failwith "light_textures: zero vector"
  else scale (1. /. l) v

(* Oriented box part via hb_geometry cuboid --basis;
   handedness swap keeps the (u,v,w) frame right-handed. *)
let obox name centre (u, hu) (v, hv) (w, hw) =
  let (v, hv), (w, hw) =
    if dot (cross u v) w < 0. then ((w, hw), (v, hv))
    else ((v, hv), (w, hw)) in
  Hb_geometry.obox_scene name centre (u, v, w) (hu, hv, hw)

let header = {|
# Bevy examples/3d/light_textures.rs semantic copy (MIT/Apache
# bevy), default state: silver 3x3x3 cube at origin rotate_y
# (pi/3) inside inverted silver 13x13x13 room; camera bevy
# (0,2.5,9)->origin fov 45; SpotLight bevy (6,1,2)->origin
# colour (1,1,0.8) intensity 1e7 inner=outer=0.25 rad with
# SpotLightTexture torch_spotlight_texture.png (default shown
# light); DirectionalLight bevy (8,8,4)->origin illuminance
# CLEAR_SUNRISE 400 lux, texture removed in this state (caustic
# texture + AMBIENT_DAYLIGHT only when selected); point light
# with faces cubemap texture starts hidden; yellow gizmo cone.
# Bevy Y-up -> bob Z-up: (x,y,z)->(x,-z,y); geometry baked into
# GLB parts by gen.ml (which also writes this file).
# Equivalence / blocked, not faked:
# - Spot shape + light texture: bob/project form has sun/
#   point/area only, no spot, no textures. Angular modulation
#   is done physically instead: point light (6,-2,1) inside a
#   square housing tube, aperture half-angle atan(0.3/1.2)=
#   0.245 rad ~ outer_angle 0.25, shining through a gobo grid
#   of blocker bars at the aperture; bob path tracing casts
#   the patterned beam for real. Pattern is a grid, not the
#   torch PNG; housing/gobo are visible geometry at frame
#   right (upstream shows only the gizmo cone, kept here as
#   yellow neon edge bars on the housing).
# - Directional fill -> bob sun along bevy (8,8,4)->origin
#   direction, power calibrated (400 lux has no bob unit).
# - Room front wall omitted: upstream inverted cube relies on
#   backface culling from outside; bob does not cull.
# - Cube rotation 0.02 rad/frame, drag-to-move/scale/roll,
#   radio UI + number inputs (feathers/UI excluded), point/
#   directional texture modes: static project, t=0 snapshot,
#   blocked. NotShadowCaster on non-cube meshes: no bob
#   equivalent, housing/gobo do cast (that is the mechanism).
# Regenerate: (cd examples/light_textures && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/light_textures/light_textures.humanoc \
#     --out build/examples/light_textures --spp 2 --size 854x480 \
#     --frames 150 --fps 30 --render light_textures.gif
schema=humanoc-project/1
character_id=20
topology=bevy-light-textures/1
params_hash=light_textures
rig=none
ground=false
camera=0,-9,2.5:0,0,0:45
light=sun:-0.816,0.408,-0.408:1,1,1:1.5
light=point:6,-2,1:1,1,0.8:10020:0.03
light=area:0,-8,3:0,0,0:0.9,0.93,1:110:6,4
background=0.169,0.173,0.184:2.5
exposure=0.25
part=cube:cube.glb:matte:0.85,0.85,0.88
part=room_floor:room_floor.glb:matte:0.8,0.8,0.83
part=room_ceiling:room_ceiling.glb:matte:0.8,0.8,0.83
part=room_back:room_back.glb:matte:0.8,0.8,0.83
part=room_left:room_left.glb:matte:0.8,0.8,0.83
part=room_right:room_right.glb:matte:0.8,0.8,0.83
part=housing_top:housing_top.glb:matte:0.25,0.25,0.27
part=housing_bottom:housing_bottom.glb:matte:0.25,0.25,0.27
part=housing_side_a:housing_side_a.glb:matte:0.25,0.25,0.27
part=housing_side_b:housing_side_b.glb:matte:0.25,0.25,0.27
part=housing_back:housing_back.glb:matte:0.25,0.25,0.27
part=gobo:gobo.glb:matte:0.05,0.05,0.05
texture=gobo;file=torch_gobo.png;tscale=1;uv=true
part=gizmo_0:gizmo_0.glb:neon:1,0.85,0.1
part=gizmo_1:gizmo_1.glb:neon:1,0.85,0.1
part=gizmo_2:gizmo_2.glb:neon:1,0.85,0.1
part=gizmo_3:gizmo_3.glb:neon:1,0.85,0.1
|}

let () =
  let oc = open_out "light_textures.humanoc" in
  output_string oc (String.sub header 1 (String.length header - 1));
  close_out oc;
  (* silver cube 3^3, bevy rotate_y(pi/3) = bob rotate_z(60) *)
  Hb_geometry.box_scene "cube.glb" (0., 0., 0.) (3., 3., 3.) 60.;
  (* inverted 13^3 room as 5 solid walls (front omitted) *)
  Hb_geometry.box_scene "room_floor.glb" (0., 0., -6.6) (13., 13., 0.2) 0.;
  Hb_geometry.box_scene "room_ceiling.glb" (0., 0., 6.6) (13., 13., 0.2) 0.;
  Hb_geometry.box_scene "room_back.glb" (0., 6.6, 0.) (13., 0.2, 13.) 0.;
  Hb_geometry.box_scene "room_left.glb" (-6.6, 0., 0.) (0.2, 13., 13.) 0.;
  Hb_geometry.box_scene "room_right.glb" (6.6, 0., 0.) (0.2, 13., 13.) 0.;
  (* spotlight housing: point light at bevy (6,1,2) -> bob
     (6,-2,1), beam axis d toward origin *)
  let s = (6., -2., 1.) in
  let d = norm (scale (-1.) s) in
  let u = norm (cross d (0., 0., 1.)) in
  let v = cross u d in
  (* tube panels: from 0.25 behind the light to the aperture
     1.2 ahead, square section half-width 0.3 *)
  let tube_centre = add s (scale 0.475 d) in
  let panel name radial tangent =
    obox name (add tube_centre (scale 0.3 radial))
      (d, 0.725) (tangent, 0.33) (radial, 0.03) in
  panel "housing_top.glb" v u;
  panel "housing_bottom.glb" (scale (-1.) v) u;
  panel "housing_side_a.glb" u v;
  panel "housing_side_b.glb" (scale (-1.) u) v;
  (* back cap behind the light *)
  obox "housing_back.glb" (add s (scale (-0.28) d))
    (u, 0.33) (v, 0.33) (d, 0.03);
  (* TRUE torch gobo plate at the aperture plane (1.2
     ahead of the light): alpha = 255 - luminance of the
     pinned torch PNG, pattern magnifies ~4x by the cube. *)
  torch_gobo ();
  let g = add s (scale 1.2 d) in
  obox "gobo.glb" g (u, 0.3) (v, 0.3) (d, 0.01);
  (* yellow gizmo cone edges along the housing corners *)
  List.iteri (fun i (su, sv) ->
    let corner = add (scale (su *. 0.33) u) (scale (sv *. 0.33) v) in
    obox (Printf.sprintf "gizmo_%d.glb" i)
      (add tube_centre corner) (d, 0.725) (u, 0.012) (v, 0.012))
    [ (1., 1.); (1., -1.); (-1., 1.); (-1., -1.) ];
  print_endline "light_textures: 16 parts + true torch gobo"
