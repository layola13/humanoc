(* Generator for examples/texture: Bevy examples/3d/texture.rs
   semantic copy (MIT/Apache-2.0 bevy). Upstream loads the
   bevy logo texture (aspect 0.25) onto three 8x2 Rectangle
   quads, all unlit with AlphaMode::Blend, each rotated -PI/5
   about X: the normal material at z=1.5, a red-modulated one
   (base colour srgba(1,0,0,0.5)) at the origin and a
   blue-modulated one (srgba(0,0,1,0.5)) at z=-1.5. Camera
   (3,5,8) looking at the origin, no lights (unlit).
   Bevy Y-up (x,y,z) -> humanoc Z-up (x,-z,y): quad centres
   (0,-1.5,0) normal, (0,0,0) red, (0,1.5,0) blue; camera
   (3,-8,5). The -PI/5 X-rotation maps the quad width axis
   to (1,0,0), its height axis to (0,sin(PI/5),cos(PI/5))
   and its normal to (0,-cos(PI/5),sin(PI/5)).

   The texture surface is real now: texture= part key ->
   bob mat(texture="logo.png", tscale=4) photo map, colour
   tint from the part colour, Blend alpha 0.5 from
   mat=<part>;alpha=0.5. logo.png is generated here (checker
   ground + "bevy" pixel wordmark, 256x64 = upstream aspect
   0.25) and never committed; the driver stages it beside
   the .pipe from the build-pipe #hb-asset manifest.
   Approximations:
   - Boxed world-space mapping, not UV: our GLB parts carry
     no UVs, so bob boxes the picture on at
     tscale tile metres; the wordmark repeats/crops with the
     tile instead of fitting the quad exactly as upstream
     UV sampling does. normal_tex=/uv=true would need a UV
     part (bob fails loudly without one, probed).
   - The upstream logo artwork (bird + wordmark, transparent
     background) is not reproduced; the generated picture is
     a checker + wordmark stand-in with the same aspect.
   - unlit: approximated by matte/plastic presets under an
     even frontal area light + weak sun (upstream has no
     lights at all); shading is therefore not perfectly flat.
   Run: (cd examples/texture && ocaml gen.ml)
   Parts are GLB via hb_geometry (tools/hb_geometry.ml glue) (AGENTS.md default). *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/bevy_asset.ml";;

(* Quad geometry is hb_geometry's cuboid under --basis
   (scene axes u/v/n); the logo picture is generated here
   (PNG writer below) and staged beside the .pipe by the
   driver from the build-pipe #hb-asset manifest. Scene
   composition lives in main.rt. *)
let pi = acos (-1.)

(* Minimal PNG writer: RGB8, stored (uncompressed) deflate
   blocks. Generated texture assets never enter the repo. *)
let crc_table =
  Array.init 256 (fun n ->
    let c = ref n in
    for _ = 1 to 8 do
      c := if !c land 1 <> 0 then 0xEDB88320 lxor (!c lsr 1) else !c lsr 1
    done;
    !c)

let crc32 s =
  let c = ref 0xFFFFFFFF in
  String.iter
    (fun ch ->
      c := crc_table.((!c lxor Char.code ch) land 0xFF) lxor (!c lsr 8))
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

let be32 n = String.init 4 (fun i -> Char.chr ((n lsr (24 - 8 * i)) land 0xFF))

let png_chunk oc typ data =
  output_string oc (be32 (String.length data));
  output_string oc typ;
  output_string oc data;
  output_string oc (be32 (crc32 (typ ^ data)))

let write_png path w h pixel =
  let raw = Buffer.create (h * (1 + 3 * w)) in
  for y = 0 to h - 1 do
    Buffer.add_char raw '\000';
    for x = 0 to w - 1 do
      let r, g, b = pixel x y in
      Buffer.add_char raw (Char.chr r);
      Buffer.add_char raw (Char.chr g);
      Buffer.add_char raw (Char.chr b)
    done
  done;
  let raw = Buffer.contents raw in
  let z = Buffer.create (String.length raw + 64) in
  Buffer.add_string z "\x78\x01";
  let n = String.length raw in
  let rec blocks i =
    let len = min 65535 (n - i) in
    Buffer.add_char z (if i + len >= n then '\001' else '\000');
    Buffer.add_char z (Char.chr (len land 0xFF));
    Buffer.add_char z (Char.chr ((len lsr 8) land 0xFF));
    let nlen = len lxor 0xFFFF in
    Buffer.add_char z (Char.chr (nlen land 0xFF));
    Buffer.add_char z (Char.chr ((nlen lsr 8) land 0xFF));
    Buffer.add_substring z raw i len;
    if i + len < n then blocks (i + len)
  in
  blocks 0;
  Buffer.add_string z (be32 (adler32 raw));
  let oc = open_out_bin path in
  output_string oc "\137PNG\r\n\026\n";
  png_chunk oc "IHDR" (be32 w ^ be32 h ^ "\008\002\000\000\000");
  png_chunk oc "IDAT" (Buffer.contents z);
  png_chunk oc "IEND" "";
  close_out oc

(* 5x7 pixel font for the "bevy" wordmark. *)
let glyphs =
  [ [ "#...."; "#...."; "####."; "#...#"; "#...#"; "#...#"; "####." ];
    [ "....."; "....."; ".###."; "#...#"; "#####"; "#...."; ".###." ];
    [ "....."; "....."; "#...#"; "#...#"; "#...#"; ".#.#."; "..#.." ];
    [ "....."; "....."; "#...#"; "#...#"; ".#.#."; "..#.."; ".##.." ] ]

(* 256x64 picture: light checker ground, dark wordmark
   centred (each font pixel 4x4 picture pixels). *)
let logo_pixel x y =
  let cell = 16 in
  let ground =
    if (x / cell + y / cell) mod 2 = 0 then (238, 238, 240)
    else (196, 200, 208)
  in
  let gx = (x - 68) / 4 and gy = (y - 18) / 4 in
  if x < 68 || y < 18 || gy >= 7 then ground
  else
    let letter = gx / 7 and col = gx mod 7 in
    if letter >= 4 || col >= 5 then ground
    else if (List.nth (List.nth glyphs letter) gy).[col] = '#' then
      (32, 32, 38)
    else ground

let () =
  let u = (1., 0., 0.) in
  let v = (0., -.sin (pi /. 5.), cos (pi /. 5.)) in
  let n = (0., -.cos (pi /. 5.), -.sin (pi /. 5.)) in
  let quads =
    [ ("quad_normal.glb", (0., 1.5, 0.));
      ("quad_red.glb", (0., 0., 0.));
      ("quad_blue.glb", (0., -1.5, 0.)) ]
  in
  List.iter
    (fun (name, centre) ->
      Hb_geometry.obox_scene name centre (u, v, n) (4., 1., 0.03))
    quads;
  (* Real upstream logo (redo 2026-12-30 line3): pinned
     branding/bevy_logo_dark.png, size+md5 verified, never
     committed; sampled by quad UV (texture uv=true). The
     checker wordmark generator above is retired. *)
  Bevy_asset.fetch "assets/branding"
    [ ("bevy_logo_dark.png", 15161,
       "349e63bd89af69ef8301f7a4f167a699") ];
  print_endline "texture: 3 quads + bevy_logo_dark.png ready"
