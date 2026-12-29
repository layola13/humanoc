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
     no UVs (tools/glb.ml), so bob boxes the picture on at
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
   Parts are GLB via tools/glb.ml (AGENTS.md default). *)
#use "../../tools/glb.ml";;

let pi = acos (-1.)
type vec = float * float * float
let add (a, b, c) (d, e, f) : vec = (a +. d, b +. e, c +. f)
let scale s (a, b, c) : vec = (s *. a, s *. b, s *. c)
let sub (a, b, c) (d, e, f) : vec = (a -. d, b -. e, c -. f)
let cross (a, b, c) (d, e, f) : vec =
  ((b *. f) -. (c *. e), (c *. d) -. (a *. f), (a *. e) -. (b *. d))

type mesh = { mutable verts : vec list; mutable faces : (int * int * int) list }
let new_mesh () = { verts = []; faces = [] }
let add_solid m (verts, faces) =
  let base = List.length m.verts in
  m.verts <- m.verts @ verts;
  m.faces <-
    m.faces @ List.map (fun (a, b, c) -> (a + base, b + base, c + base)) faces

(* Box centred at [centre] with right-handed axes [u],[v],[n]
   and half sizes [hu],[hv],[hn]. *)
let oriented_box centre u v n hu hv hn =
  let corner su sv sn =
    add centre
      (add (scale (su *. hu) u) (add (scale (sv *. hv) v) (scale (sn *. hn) n)))
  in
  ( [ corner (-1.) (-1.) (-1.); corner 1. (-1.) (-1.);
      corner 1. 1. (-1.); corner (-1.) 1. (-1.);
      corner (-1.) (-1.) 1.; corner 1. (-1.) 1.;
      corner 1. 1. 1.; corner (-1.) 1. 1. ],
    [ (0, 2, 1); (0, 3, 2); (4, 5, 6); (4, 6, 7); (0, 1, 5); (0, 5, 4);
      (2, 3, 7); (2, 7, 6); (0, 4, 7); (0, 7, 3); (1, 2, 6); (1, 6, 5) ] )

let write_mesh path m =
  let verts = Array.of_list m.verts in
  let nv = Array.length verts in
  let normals = Array.make nv (0., 0., 0.) in
  List.iter
    (fun (a, b, c) ->
      let n = cross (sub verts.(b) verts.(a)) (sub verts.(c) verts.(a)) in
      List.iter
        (fun i ->
          let x, y, z = normals.(i) in
          let nx, ny, nz = n in
          normals.(i) <- (x +. nx, y +. ny, z +. nz))
        [ a; b; c ])
    m.faces;
  let vertices =
    Array.to_list
      (Array.mapi
         (fun i p ->
           let x, y, z = normals.(i) in
           let l = sqrt ((x *. x) +. (y *. y) +. (z *. z)) in
           let l = if l < 1e-12 then 1. else l in
           (p, (x /. l, y /. l, z /. l)))
         verts)
  in
  Glb.write path vertices m.faces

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
  let dir = Filename.dirname Sys.argv.(0) in
  let u = (1., 0., 0.) in
  let v = (0., sin (pi /. 5.), cos (pi /. 5.)) in
  let n = (0., -.cos (pi /. 5.), sin (pi /. 5.)) in
  let quads =
    [ ("quad_normal", (0., -1.5, 0.));
      ("quad_red", (0., 0., 0.));
      ("quad_blue", (0., 1.5, 0.)) ]
  in
  List.iter
    (fun (name, centre) ->
      let m = new_mesh () in
      add_solid m (oriented_box centre u v n 4. 1. 0.03);
      write_mesh (dir ^ "/" ^ name ^ ".glb") m)
    quads;
  write_png (dir ^ "/logo.png") 256 64 logo_pixel;
  let oc = open_out (dir ^ "/texture.humanoc") in
  output_string oc
    "# Bevy examples/3d/texture.rs semantic copy (MIT/Apache-2.0\n\
     # bevy): logo texture (aspect 0.25) on three 8x2 quads\n\
     # rotated -PI/5 about X, unlit AlphaMode::Blend; normal\n\
     # at bevy z=1.5, red-modulated srgba(1,0,0,0.5) at\n\
     # origin, blue-modulated srgba(0,0,1,0.5) at z=-1.5;\n\
     # camera (3,5,8)->origin, no lights. Bevy Y-up ->\n\
     # humanoc Z-up (x,-z,y): centres (0,-1.5,0)/(0,0,0)/\n\
     # (0,1.5,0), camera (3,-8,5).\n\
     # Real texture surface: texture= -> bob mat(texture=,\n\
     # tscale=) boxed photo map (our GLB has no UVs, so the\n\
     # picture tiles at 4 m instead of fitting the quad by\n\
     # UV as upstream), tint = part colour, Blend alpha 0.5\n\
     # = mat=<part>;alpha=0.5. logo.png is generated by\n\
     # gen.ml (checker + wordmark stand-in, upstream bird\n\
     # artwork not reproduced), never committed; staged via\n\
     # the build-pipe #hb-asset manifest. unlit -> matte/\n\
     # plastic under even frontal area + weak sun.\n\
     # Regenerate: (cd examples/texture && ocaml gen.ml)\n\
     # Run (480p, 5 s video):\n\
     #   ocaml tools/humanoc.ml render --project examples/texture/texture.humanoc \\\n\
     #     --out build/examples/texture --fast --size 854x480 \\\n\
     #     --frames 150 --fps 30 --render texture.gif\n\
     schema=humanoc-project/1\n\
     character_id=14\n\
     topology=bevy-texture/1\n\
     params_hash=texture\n\
     rig=none\n\
     camera=3,-8,5:0,0,0:45\n\
     light=area:0,-9,6:0,0,0:1,1,1:500:14,7\n\
     light=sun:-0.35,0.3,-0.89:1,1,1:1.2\n\
     part=quad_normal:quad_normal.glb:matte:1,1,1\n\
     part=quad_red:quad_red.glb:plastic:1,0.3,0.3\n\
     part=quad_blue:quad_blue.glb:plastic:0.3,0.45,1\n\
     texture=quad_normal;file=logo.png;tscale=4\n\
     texture=quad_red;file=logo.png;tscale=4\n\
     texture=quad_blue;file=logo.png;tscale=4\n\
     mat=quad_red;alpha=0.5\n\
     mat=quad_blue;alpha=0.5\n";
  close_out oc;
  Printf.printf "texture: 3 quads + logo.png + texture.humanoc written\n"
