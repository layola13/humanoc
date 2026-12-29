(* Generator for examples/blur: Bevy examples/3d/blur.rs
   semantic copy (MIT/Apache-2.0 bevy). Upstream is a UI blur
   playground: a centred BlurRegion node (75% x 75%, radius
   36, 12px border srgba(0.85,0.92,1,0.45)) blurs the 3D
   scene behind it with a selectable algorithm -- Gaussian
   (default, circle_of_confusion 100, sigma_multiplier 0.25),
   BoxBlur (kernel 8, spacing 2), DualKawase (mips 3, offset
   1.5), Bokeh (radius 24) -- via BlurRegionCamera on an Hdr
   TonyMcMapface camera (0,5.5,14)->(0,1.5,0). Scene: 60x60
   dark ground srgb(0.08,0.09,0.11), DirectionalLight 12000,
   GlobalAmbientLight 80, 6 spinning coloured shapes
   (capsule SEA_GREEN, cube ORANGE_RED, sphere AQUAMARINE,
   torus ROYAL_BLUE, cube DEEP_PINK, sphere GOLD), 3 orbiting
   emissive point lights (ORANGE_RED r6, LIGHT_SKY_BLUE r9,
   SEA_GREEN r4 around (0,3,-2), intensity 400000) and 10
   emissive fairy-light spheres. Bevy Y-up (x,y,z) ->
   humanoc Z-up (x,-z,y); shapes/lights at t=0 (orbit phase
   kept, spin identity).
   Blocked / approximated (static rig=none project):
   - The blur itself: bob/project form has no UI layer, no
     BlurRegion/BlurRegionCamera and no Gaussian/box/Kawase/
     bokeh post pass -- all four algorithms blocked, not
     faked. The 75% region is shown as a frosted glass panel
     (bob glass preset, real refraction) with the upstream
     pale border frame, centred in front of the scene.
   - Feathers control panel (algorithm radios + parameter
     sliders), spin/orbit animation, Hdr/TonyMcMapface:
     interactive/animation/post, blocked/excluded.
   - Capsule3d default (r=0.5, length 1) and Torus(0.8,1.6)
     rebuilt procedurally; emissive x40/x60 -> neon preset
     + point lights; ambient 80 -> weak frontal area light.
   Run: (cd examples/blur && ocaml gen.ml)
   Parts are GLB via tools/glb.ml (AGENTS.md default). *)
#use "../../tools/glb.ml";;

let pi = acos (-1.)
type vec = float * float * float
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

let box (cx, cy, cz) (sx, sy, sz) =
  let x0 = cx -. sx /. 2. and x1 = cx +. sx /. 2. in
  let y0 = cy -. sy /. 2. and y1 = cy +. sy /. 2. in
  let z0 = cz -. sz /. 2. and z1 = cz +. sz /. 2. in
  ( [ (x0, y0, z0); (x1, y0, z0); (x1, y1, z0); (x0, y1, z0);
      (x0, y0, z1); (x1, y0, z1); (x1, y1, z1); (x0, y1, z1) ],
    [ (0, 2, 1); (0, 3, 2); (4, 5, 6); (4, 6, 7); (0, 1, 5); (0, 5, 4);
      (2, 3, 7); (2, 7, 6); (0, 4, 7); (0, 7, 3); (1, 2, 6); (1, 6, 5) ] )

let sphere (cx, cy, cz) r segs rings =
  let verts = ref [] in
  for j = 0 to rings do
    let phi = pi *. float_of_int j /. float_of_int rings in
    for i = 0 to segs - 1 do
      let th = 2. *. pi *. float_of_int i /. float_of_int segs in
      verts :=
        ( cx +. (r *. sin phi *. cos th),
          cy +. (r *. sin phi *. sin th),
          cz +. (r *. cos phi) )
        :: !verts
    done
  done;
  let idx i j = (j * segs) + (i mod segs) in
  let faces = ref [] in
  for j = 0 to rings - 1 do
    for i = 0 to segs - 1 do
      let a = idx i j and b = idx i (j + 1) in
      let c = idx (i + 1) (j + 1) and d = idx (i + 1) j in
      faces := (a, b, c) :: (a, c, d) :: !faces
    done
  done;
  (List.rev !verts, List.rev !faces)

(* Vertical capsule as one lathed surface (watertight single
   piece): bottom hemisphere, straight section, top hemisphere. *)
let capsule (cx, cy, cz) r half_len segs =
  let profile = ref [] in
  for j = 0 to 10 do
    let a = (-.pi /. 2.) +. (pi /. 2. *. float_of_int j /. 10.) in
    profile := (r *. cos a, cz -. half_len +. (r *. sin a)) :: !profile
  done;
  for j = 0 to 10 do
    let a = pi /. 2. *. float_of_int j /. 10. in
    profile := (r *. cos a, cz +. half_len +. (r *. sin a)) :: !profile
  done;
  let prof = Array.of_list (List.rev !profile) in
  let np = Array.length prof in
  let verts = ref [] in
  for j = 0 to np - 1 do
    let rr, z = prof.(j) in
    for i = 0 to segs - 1 do
      let th = 2. *. pi *. float_of_int i /. float_of_int segs in
      verts := (cx +. (rr *. cos th), cy +. (rr *. sin th), z) :: !verts
    done
  done;
  let idx i j = (j * segs) + (i mod segs) in
  let faces = ref [] in
  for j = 0 to np - 2 do
    for i = 0 to segs - 1 do
      let a = idx i j and b = idx i (j + 1) in
      let c = idx (i + 1) (j + 1) and d = idx (i + 1) j in
      faces := (a, c, b) :: (a, d, c) :: !faces
    done
  done;
  let m = new_mesh () in
  add_solid m (List.rev !verts, List.rev !faces);
  m

(* Torus facing camera: ring in X-Z plane, axis Y (bevy torus
   axis is Z, mapped to humanoc -Y). *)
let torus (cx, cy, cz) r_big r_small segs tubes =
  let verts = ref [] in
  for j = 0 to tubes - 1 do
    let phi = 2. *. pi *. float_of_int j /. float_of_int tubes in
    for i = 0 to segs - 1 do
      let th = 2. *. pi *. float_of_int i /. float_of_int segs in
      let ring_r = r_big +. (r_small *. cos phi) in
      verts :=
        ( cx +. (ring_r *. cos th),
          cy +. (r_small *. sin phi),
          cz +. (ring_r *. sin th) )
        :: !verts
    done
  done;
  let idx i j = ((j mod tubes) * segs) + (i mod segs) in
  let faces = ref [] in
  for j = 0 to tubes - 1 do
    for i = 0 to segs - 1 do
      let a = idx i j and b = idx i (j + 1) in
      let c = idx (i + 1) (j + 1) and d = idx (i + 1) j in
      faces := (a, b, c) :: (a, c, d) :: !faces
    done
  done;
  (List.rev !verts, List.rev !faces)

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

(* CSS palette colours used upstream, as sRGB triples. *)
let sea_green = "0.180,0.545,0.341"
let orange_red = "1,0.271,0"
let aquamarine = "0.498,1,0.831"
let royal_blue = "0.255,0.412,0.882"
let deep_pink = "1,0.078,0.576"
let gold = "1,0.843,0"
let light_sky_blue = "0.529,0.808,0.980"

let () =
  let dir = Filename.dirname Sys.argv.(0) in
  let write name m = write_mesh (dir ^ "/" ^ name) m in
  let one name solid =
    let m = new_mesh () in
    add_solid m solid;
    write name m
  in
  one "ground.glb" (box (0., 6., -0.05) (60., 60., 0.1));
  (* shapes: bevy (x,y,z) -> humanoc (x,-z,y) *)
  write "capsule.glb" (capsule (-2.2, -5.5, 1.4) 0.5 0.5 36);
  one "cube_orange.glb" (box (-4.5, 0., 1.5) (2., 2., 2.));
  one "sphere_aqua.glb" (sphere (0., 1.5, 1.8) 1.35 48 32);
  one "torus.glb" (torus (4.5, -0.75, 2.0) 1.6 0.8 56 28);
  one "cube_pink.glb" (box (-7., 9., 2.2) (3., 3., 3.));
  one "sphere_gold.glb" (sphere (7.5, 13., 2.6) 2.0 48 32);
  (* frosted BlurRegion panel + border frame, in front of scene *)
  one "blur_panel.glb" (box (0., -8.5, 3.93) (6.2, 0.06, 3.5));
  (* frame as 4 single-piece parts (verify requirement) *)
  one "blur_frame_top.glb" (box (0., -8.56, 5.75) (6.44, 0.08, 0.14));
  one "blur_frame_bottom.glb" (box (0., -8.56, 2.11) (6.44, 0.08, 0.14));
  one "blur_frame_left.glb" (box (-3.17, -8.56, 3.93) (0.14, 0.08, 3.78));
  one "blur_frame_right.glb" (box (3.17, -8.56, 3.93) (0.14, 0.08, 3.78));
  (* fairy lights: bevy positions -> humanoc, r=0.09 *)
  let fairy =
    [ ((-1., 0.4, 7.), gold); ((2.8, 0.6, 4.), deep_pink);
      ((-5.8, 0.5, 2.5), light_sky_blue); ((1.5, 0.3, 1.), gold);
      ((6.2, 0.7, -2.), aquamarine); ((-3., 0.4, -4.5), gold);
      ((0.5, 0.6, -7.), deep_pink); ((-8.5, 0.5, -11.), light_sky_blue);
      ((4., 0.8, -16.), gold); ((-2., 1.0, -20.), aquamarine) ]
  in
  let parts = Buffer.create 4096 in
  let add_part name preset colour =
    Buffer.add_string parts
      (Printf.sprintf "part=%s:%s.glb:%s:%s\n" name name preset colour)
  in
  add_part "ground" "matte" "0.08,0.09,0.11";
  add_part "capsule" "plastic" sea_green;
  add_part "cube_orange" "plastic" orange_red;
  add_part "sphere_aqua" "plastic" aquamarine;
  add_part "torus" "plastic" royal_blue;
  add_part "cube_pink" "plastic" deep_pink;
  add_part "sphere_gold" "plastic" gold;
  List.iteri
    (fun i ((x, y, z), colour) ->
      let name = Printf.sprintf "fairy_%d" i in
      one (name ^ ".glb") (sphere (x, -.z, y) 0.09 20 14);
      add_part name "neon" colour)
    fairy;
  (* orbiting point-light spheres at t=0: centre bevy (0,3,-2),
     offset (r cos phase, 0, r sin phase) *)
  let orbiters =
    [ (orange_red, 6., 0.0); (light_sky_blue, 9., 2.1); (sea_green, 4., 4.2) ]
  in
  let lights = Buffer.create 1024 in
  List.iteri
    (fun i (colour, r, phase) ->
      let bx = r *. cos phase and bz = -2. +. (r *. sin phase) in
      let name = Printf.sprintf "orbiter_%d" i in
      one (name ^ ".glb") (sphere (bx, -.bz, 3.) 0.12 20 14);
      add_part name "neon" colour;
      Buffer.add_string lights
        (Printf.sprintf "light=point:%.3f,%.3f,3:%s:900:0.12\n" bx (-.bz)
           colour))
    orbiters;
  add_part "blur_panel" "glass" "0.72,0.82,0.96";
  List.iter
    (fun n -> add_part n "matte" "0.85,0.92,1")
    [ "blur_frame_top"; "blur_frame_bottom"; "blur_frame_left";
      "blur_frame_right" ];
  let oc = open_out (dir ^ "/blur.humanoc") in
  output_string oc
    "# Bevy examples/3d/blur.rs semantic copy (MIT/Apache-2.0\n\
     # bevy): UI BlurRegion (75%x75%, radius 36, 12px border\n\
     # srgba(0.85,0.92,1,0.45)) over a 3D scene, algorithm\n\
     # selectable Gaussian (default CoC 100, sigma 0.25) /\n\
     # BoxBlur (8, 2) / DualKawase (3, 1.5) / Bokeh (24) via\n\
     # BlurRegionCamera, Hdr TonyMcMapface camera (0,5.5,14)->\n\
     # (0,1.5,0); 60x60 ground srgb(0.08,0.09,0.11), directional\n\
     # 12000, ambient 80, 6 spinning shapes (capsule/cube/\n\
     # sphere/torus/cube/sphere, CSS colours), 3 orbiting\n\
     # emissive point lights 400000, 10 fairy lights.\n\
     # Bevy Y-up (x,y,z) -> humanoc Z-up (x,-z,y), t=0 frame.\n\
     # Approximations / blocked:\n\
     # - BLUR BLOCKED: no UI layer / BlurRegionCamera / post\n\
     #   pass in bob project form; Gaussian, box, DualKawase\n\
     #   and bokeh all unimplemented, not faked. Region shown\n\
     #   as frosted glass panel (bob glass, real refraction)\n\
     #   with upstream border colour frame.\n\
     # - Feathers radios/sliders, spin/orbit animation, Hdr/\n\
     #   TonyMcMapface: interactive/animation/post blocked.\n\
     # - Emissive x40/x60 -> neon preset + point lights;\n\
     #   ambient 80 -> weak frontal area; directional 12000\n\
     #   calibrated to bob sun.\n\
     # Regenerate: (cd examples/blur && ocaml gen.ml)\n\
     # Run (480p, 5 s video):\n\
     #   ocaml tools/humanoc.ml render --project examples/blur/blur.humanoc \\\n\
     #     --out build/examples/blur --fast --size 854x480 \\\n\
     #     --frames 150 --fps 30 --render blur.gif\n\
     schema=humanoc-project/1\n\
     character_id=12\n\
     topology=bevy-blur/1\n\
     params_hash=blur\n\
     rig=none\n\
     camera=0,-14,5.5:0,0,1.5:45\n\
     light=sun:-0.45,0.35,-0.82:1,1,1:2.4\n\
     light=area:0,-11,7:0,0,1.5:1,1,1:350:16,8\n";
  output_string oc (Buffer.contents lights);
  output_string oc (Buffer.contents parts);
  close_out oc;
  Printf.printf "blur: 6 shapes + fairy/orbiters + glass panel + blur.humanoc written\n"
