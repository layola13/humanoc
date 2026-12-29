(* Generator for examples/texture: Bevy examples/3d/texture.rs
   semantic copy (MIT/Apache-2.0 bevy). Upstream loads the
   bevy logo texture (branding/bevy_logo_dark_big.png, aspect
   0.25) onto three 8x2 Rectangle quads, all unlit with
   AlphaMode::Blend, each rotated -PI/5 about X: the normal
   material at z=1.5, a red-modulated one (base colour
   srgba(1,0,0,0.5)) at the origin and a blue-modulated one
   (srgba(0,0,1,0.5)) at z=-1.5. Camera (3,5,8) looking at
   the origin, no lights (materials are unlit).
   Bevy Y-up (x,y,z) -> humanoc Z-up (x,-z,y): quad centres
   (0,-1.5,0) normal, (0,0,0) red, (0,1.5,0) blue; camera
   (3,-8,5). The -PI/5 X-rotation maps the quad width axis
   to (1,0,0), its height axis to (0,sin(PI/5),cos(PI/5))
   and its normal to (0,-cos(PI/5),sin(PI/5)).
   Blocked / approximated (static rig=none project):
   - TEXTURE BLOCKED: bob project form is preset+colour
     only, no base_color_texture / UV / sampler surface, so
     the logo image cannot be sampled, not faked as exact.
     The wordmark is rebuilt as pixel-glyph geometry (5x7
     font, horizontal runs merged into single watertight
     boxes, one part per run for verify pieces=1); the
     transparent texture background stays genuinely empty
     between glyphs, as upstream alpha would show through.
     The bird artwork of the logo is not reproduced.
   - AlphaMode::Blend + alpha 0.5 modulation: no alpha
     surface in project form; red/blue tint is baked into
     the preset colour, brightened so the modulation reads
     against the background instead of multiplying the dark
     logo colour toward black.
   - unlit: approximated by matte/plastic presets under an
     even frontal area light + weak sun (upstream has no
     lights at all); shading is therefore not perfectly
     flat. Default clear colour -> bob background.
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
   and half sizes [hu],[hv],[hn]; same corner/winding layout
   as the axis-aligned box in the other examples. *)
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

(* 5x7 pixel font for the "bevy" wordmark; b carries the
   ascender, e/v/y sit on the x-height rows 2..6. *)
let glyphs =
  [ [ "#...."; "#...."; "####."; "#...#"; "#...#"; "#...#"; "####." ];
    [ "....."; "....."; ".###."; "#...#"; "#####"; "#...."; ".###." ];
    [ "....."; "....."; "#...#"; "#...#"; "#...#"; ".#.#."; "..#.." ];
    [ "....."; "....."; "#...#"; "#...#"; ".#.#."; "..#.."; ".##.." ] ]

(* Quad-local layout: 8x2 quad = 64x16 cells of 0.125. One
   font pixel is 2x2 cells; the four letters take
   4*10 + 3*2 = 46 cells starting at column 9, rows start
   one cell below the top edge. Returns (u, v, half_u,
   half_v) per merged horizontal run. *)
let wordmark_runs =
  let cell = 0.125 in
  let runs = ref [] in
  List.iteri
    (fun li glyph ->
      List.iteri
        (fun row line ->
          let col0 = 9 + (li * 12) in
          let v_top = 1. -. (cell *. float_of_int (1 + (2 * row))) in
          let i = ref 0 in
          while !i < 5 do
            if line.[!i] = '#' then begin
              let start = !i in
              while !i < 5 && line.[!i] = '#' do incr i done;
              let len_cells = 2 * (!i - start) in
              let u0 = -4. +. (cell *. float_of_int (col0 + (2 * start))) in
              runs :=
                ( u0 +. (cell *. float_of_int len_cells /. 2.),
                  v_top -. cell,
                  cell *. float_of_int len_cells /. 2.,
                  cell )
                :: !runs
            end else incr i
          done)
        glyph)
    glyphs;
  List.rev !runs

let () =
  let dir = Filename.dirname Sys.argv.(0) in
  (* quad axes after the -PI/5 rotation, humanoc frame *)
  let u = (1., 0., 0.) in
  let v = (0., sin (pi /. 5.), cos (pi /. 5.)) in
  let n = (0., -.cos (pi /. 5.), sin (pi /. 5.)) in
  let quads =
    [ ("normal", (0., -1.5, 0.), "matte", "0.13,0.13,0.14");
      ("red", (0., 0., 0.), "plastic", "0.62,0.06,0.06");
      ("blue", (0., 1.5, 0.), "plastic", "0.06,0.12,0.66") ]
  in
  let parts = Buffer.create 8192 in
  List.iter
    (fun (qname, centre, preset, colour) ->
      List.iteri
        (fun i (ru, rv, hu, hv) ->
          let name = Printf.sprintf "quad_%s_run_%d" qname i in
          let c = add centre (add (scale ru u) (scale rv v)) in
          let m = new_mesh () in
          add_solid m (oriented_box c u v n hu hv 0.03);
          write_mesh (dir ^ "/" ^ name ^ ".glb") m;
          Buffer.add_string parts
            (Printf.sprintf "part=%s:%s.glb:%s:%s\n" name name preset colour))
        wordmark_runs)
    quads;
  let oc = open_out (dir ^ "/texture.humanoc") in
  output_string oc
    "# Bevy examples/3d/texture.rs semantic copy (MIT/Apache-2.0\n\
     # bevy): bevy logo texture (aspect 0.25) on three 8x2 quads\n\
     # rotated -PI/5 about X, unlit AlphaMode::Blend; normal at\n\
     # bevy z=1.5, red-modulated srgba(1,0,0,0.5) at origin,\n\
     # blue-modulated srgba(0,0,1,0.5) at z=-1.5; camera\n\
     # (3,5,8)->origin, no lights. Bevy Y-up -> humanoc Z-up\n\
     # (x,-z,y): centres (0,-1.5,0)/(0,0,0)/(0,1.5,0), camera\n\
     # (3,-8,5).\n\
     # Approximations / blocked:\n\
     # - TEXTURE BLOCKED: no base_color_texture/UV/sampler\n\
     #   surface in bob project form (preset+colour only); the\n\
     #   logo image is not sampled. Wordmark rebuilt as pixel-\n\
     #   glyph geometry (merged runs, one watertight part each);\n\
     #   transparent texture background stays empty between\n\
     #   glyphs. Bird artwork not reproduced.\n\
     # - Blend alpha 0.5 modulation: no alpha surface; tint\n\
     #   baked into preset colour, brightened to read.\n\
     # - unlit -> matte/plastic under even frontal area + weak\n\
     #   sun (upstream has no lights); clear colour -> bob bg.\n\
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
     light=sun:-0.35,0.3,-0.89:1,1,1:1.2\n";
  output_string oc (Buffer.contents parts);
  close_out oc;
  Printf.printf "texture: 3 quads x %d glyph runs + texture.humanoc written\n"
    (List.length wordmark_runs)
