(* Generator for examples/skybox: Bevy examples/3d/skybox.rs
   semantic copy (MIT/Apache-2.0 bevy). The upstream example has
   no scene geometry at all: a Ryfjallet cubemap (CC-BY 3.0 photo
   by Emil Persson/Humus, see bevy assets readme) is shown as the
   camera Skybox (brightness 1000), cycling every 3 s through
   PNG / ASTC4x4 / BC7 / ETC2 compressed variants the hardware
   supports, with a DirectionalLight (illuminance 32000, at
   (0,2,0), rot_x(-pi/4), rotate_y 0.5 rad/s), GlobalAmbientLight
   srgb(210,220,240) brightness 1, Msaa::Off + TAA + SSAO, and a
   FreeCamera at Bevy (0,0,8) looking at the origin.
   Bob/project form (rig=none + GLB parts) has no cubemap,
   texture, background, ambient-light, TAA or SSAO form, so the
   cubemap *content* (snowy mountain panorama under a blue sky)
   is approximated as a low-poly diorama: gradient sky bands,
   two mountain ridges with snow caps, snow field, frozen lake,
   pines and a sun disc. Bevy Y-up (x,y,z) -> bob Z-up
   (x,-z,y): camera (0,-8,0) looking at origin, fov 45 (Bevy
   default). Parts are GLB (AGENTS.md default), written via
   tools/glb.ml; run with cwd = this directory:
   (cd examples/skybox && ocaml gen.ml) *)
#use "../../tools/glb.ml";;

let pi = acos (-1.)
let dir = Filename.dirname Sys.argv.(0)

(* ---- GLB writers: one closed solid per part (verify rejects
   multi-piece parts), scene Z-up coordinates (glb.ml converts
   to glTF Y-up). Flat shading: each polygon face is fan-
   triangulated with duplicated vertices carrying the face
   normal, same verts/winding as the old OBJ parts. ---- *)

type vec = float * float * float

let sub (a, b, c) (d, e, f) : vec = (a -. d, b -. e, c -. f)

let cross (a, b, c) (d, e, f) : vec =
  ((b *. f) -. (c *. e), (c *. d) -. (a *. f), (a *. e) -. (b *. d))

let write_mesh name verts faces =
  let va = Array.of_list verts in
  let out = ref [] and tris = ref [] and next = ref 0 in
  List.iter
    (fun face ->
      match face with
      | a :: rest ->
          let rec fan = function
            | b :: c :: tl ->
                let pa = va.(a - 1) and pb = va.(b - 1) in
                let pc = va.(c - 1) in
                let nx, ny, nz = cross (sub pb pa) (sub pc pa) in
                let l = sqrt ((nx *. nx) +. (ny *. ny) +. (nz *. nz)) in
                let l = if l < 1e-12 then 1. else l in
                let n = (nx /. l, ny /. l, nz /. l) in
                List.iter (fun p -> out := (p, n) :: !out) [ pa; pb; pc ];
                tris := (!next, !next + 1, !next + 2) :: !tris;
                next := !next + 3;
                fan (c :: tl)
            | _ -> ()
          in
          fan rest
      | [] -> failwith ("skybox gen: empty face in " ^ name))
    faces;
  Glb.write (dir ^ "/" ^ name) (List.rev !out) (List.rev !tris)

let box name cx cy cz sx sy sz =
  let x0 = cx -. sx /. 2. and x1 = cx +. sx /. 2. in
  let y0 = cy -. sy /. 2. and y1 = cy +. sy /. 2. in
  let z0 = cz -. sz /. 2. and z1 = cz +. sz /. 2. in
  write_mesh name
    [ (x0, y0, z0); (x1, y0, z0); (x1, y1, z0); (x0, y1, z0);
      (x0, y0, z1); (x1, y0, z1); (x1, y1, z1); (x0, y1, z1) ]
    [ [ 5; 6; 7; 8 ]; [ 2; 1; 4; 3 ]; [ 1; 2; 6; 5 ];
      [ 3; 4; 8; 7 ]; [ 2; 3; 7; 6 ]; [ 4; 1; 5; 8 ] ]

(* triangular prism: triangle in XZ (base z0, apex (ax,az),
   base half-width hw), extruded along Y around cy, depth d *)
let prism name ax az z0 hw cy d =
  let y0 = cy -. d /. 2. and y1 = cy +. d /. 2. in
  write_mesh name
    [ (ax -. hw, y0, z0); (ax +. hw, y0, z0); (ax, y0, az);
      (ax -. hw, y1, z0); (ax +. hw, y1, z0); (ax, y1, az) ]
    [ [ 1; 2; 3 ]; [ 5; 4; 6 ]; [ 2; 1; 4; 5 ];
      [ 1; 3; 6; 4 ]; [ 3; 2; 5; 6 ] ]

(* ellipsoid (sun disc, frozen lake) with smooth normals *)
let ellipsoid name cx cy cz rx ry rz =
  let segs = 28 and rings = 18 in
  let verts = ref [] in
  for j = 0 to rings do
    let phi = pi *. float_of_int j /. float_of_int rings in
    for i = 0 to segs do
      let th = 2. *. pi *. float_of_int i /. float_of_int segs in
      let nx = sin phi *. cos th and ny = sin phi *. sin th in
      let nz = cos phi in
      verts :=
        ( (cx +. rx *. nx, cy +. ry *. ny, cz +. rz *. nz),
          (nx, ny, nz) )
        :: !verts
    done
  done;
  let idx i j = (j * (segs + 1)) + i in
  let tris = ref [] in
  for j = 0 to rings - 1 do
    for i = 0 to segs - 1 do
      let a = idx i j and b = idx i (j + 1) in
      let c = idx (i + 1) (j + 1) and d = idx (i + 1) j in
      tris := (a, c, d) :: (a, b, c) :: !tris
    done
  done;
  Glb.write (dir ^ "/" ^ name) (List.rev !verts) (List.rev !tris)

(* pine cone: apex up, base disc at z0, closed *)
let cone name cx cy z0 r h =
  let n = 14 in
  let rim =
    List.init n (fun i ->
        let a = 2. *. pi *. float_of_int i /. float_of_int n in
        (cx +. r *. cos a, cy +. r *. sin a, z0))
  in
  let verts = (cx, cy, z0 +. h) :: (cx, cy, z0) :: rim in
  let side =
    List.init n (fun i ->
        let a = i + 3 and b = (i + 1) mod n + 3 in
        [ 1; a; b ])
  in
  let base =
    List.init n (fun i ->
        let a = i + 3 and b = (i + 1) mod n + 3 in
        [ 2; b; a ])
  in
  write_mesh name verts (side @ base)

let lerp a b t = a +. ((b -. a) *. t)
let mix3 (r1, g1, b1) (r2, g2, b2) t =
  (lerp r1 r2 t, lerp g1 g2 t, lerp b1 b2 t)

let () =
  let oc = open_out (dir ^ "/skybox.humanoc") in
  output_string oc
    "# Bevy examples/3d/skybox.rs semantic copy (MIT/Apache-2.0\n\
     # bevy): upstream has NO scene geometry -- a Ryfjallet\n\
     # cubemap (CC-BY 3.0, Emil Persson/Humus) as camera Skybox\n\
     # brightness 1000, cycling PNG/ASTC4x4/BC7/ETC2 variants\n\
     # every 3 s; DirectionalLight illuminance 32000 at bevy\n\
     # (0,2,0) rot_x(-pi/4) rotate_y 0.5 rad/s;\n\
     # GlobalAmbientLight srgb(210,220,240) brightness 1;\n\
     # Msaa::Off + TAA + SSAO; FreeCamera bevy (0,0,8)->origin.\n\
     # Bevy Y-up mapped to humanoc Z-up: (x,y,z)->(x,-z,y),\n\
     # camera (0,-8,0)->origin fov 45 kept exact.\n\
     # Approximations / blocked (rig=none + GLB project form\n\
     # has no cubemap/texture/background/ambient/TAA/SSAO):\n\
     # - cubemap photo -> low-poly panorama diorama of its\n\
     #   content (gradient sky, snow-capped ridges, snow field,\n\
     #   frozen lake, pines, sun); compressed-format\n\
     #   cycling (ASTC/BC7/ETC2 + hardware feature query) and\n\
     #   stacked-2d-as-cube reinterpretation blocked.\n\
     # - Skybox brightness 1000 + ambient light -> frontal area\n\
     #   fill in the ambient colour; sun illuminance 32000 ->\n\
     #   bob sun power calibrated, fixed at initial direction\n\
     #   (animate_light_direction: static project, blocked).\n\
     # - FreeCamera / TAA / SSAO / Msaa::Off: interactive and\n\
     #   post-process, excluded/blocked.\n\
     # Regenerate: (cd examples/skybox && ocaml gen.ml)\n\
     # Run (480p, 5 s video):\n\
     #   ocaml tools/humanoc.ml render --project examples/skybox/skybox.humanoc \\\n\
     #     --out build/examples/skybox --fast --size 854x480 \\\n\
     #     --frames 150 --fps 30 --render skybox.gif\n\
     schema=humanoc-project/1\n\
     character_id=7\n\
     topology=bevy-skybox/1\n\
     params_hash=skybox\n\
     rig=none\n\
     camera=0,-8,0:0,0,0:45\n\
     light=sun:0,0.707,-0.707:1,1,1:1.2\n\
     light=area:0,-6,10:0,8,0:0.82,0.86,0.94:500:18,9\n";
  let part name file preset (r, g, b) =
    Printf.fprintf oc "part=%s:%s:%s:%.3f,%.3f,%.3f\n" name file
      preset r g b
  in
  (* sky gradient bands, horizon z=-2 up to z=12 at y=18 *)
  let horizon = (0.84, 0.89, 0.95) and zenith = (0.15, 0.32, 0.63) in
  for i = 0 to 27 do
    let t = float_of_int i /. 27. in
    let file = Printf.sprintf "sky_band_%02d.glb" i in
    box file 0. 18. (-1.75 +. (0.5 *. float_of_int i)) 50. 0.4 0.52;
    part (Printf.sprintf "sky_band_%02d" i) file "matte"
      (mix3 horizon zenith (t ** 0.75))
  done;
  (* sun disc + halo, upper right *)
  ellipsoid "sun_halo.glb" 8. 17.4 6.8 1.9 0.15 1.9;
  part "sun_halo" "sun_halo.glb" "neon" (0.85, 0.78, 0.55);
  ellipsoid "sun_disc.glb" 8. 17.1 6.8 1.05 0.15 1.05;
  part "sun_disc" "sun_disc.glb" "neon" (1.0, 0.92, 0.62);
  (* far ridge, paler (aerial perspective) *)
  let far_peaks =
    [ (-19., 2.2); (-15.5, 3.4); (-12., 2.6); (-8.5, 4.2);
      (-5., 3.0); (-1.5, 4.6); (2., 3.2); (5.5, 4.4); (9., 2.8);
      (12.5, 3.8); (16., 2.6); (19.5, 3.4) ]
  in
  List.iteri
    (fun i (ax, az) ->
      let file = Printf.sprintf "far_peak_%02d.glb" i in
      prism file ax az (-2.2) 3.4 14.5 2.0;
      part (Printf.sprintf "far_peak_%02d" i) file "matte"
        (0.47, 0.57, 0.70))
    far_peaks;
  (* near ridge, darker slate, with snow caps *)
  let near_peaks =
    [ (-17., 1.6); (-13., 3.2); (-9.5, 2.2); (-6., 4.0);
      (-2.5, 2.6); (1., 4.4); (4.5, 2.8); (8., 3.8); (11.5, 2.4);
      (15., 3.4); (18.5, 2.0) ]
  in
  List.iteri
    (fun i (ax, az) ->
      let file = Printf.sprintf "near_peak_%02d.glb" i in
      prism file ax az (-2.2) 3.0 11. 2.5;
      part (Printf.sprintf "near_peak_%02d" i) file "matte"
        (0.24, 0.33, 0.46);
      (* snow cap: top 38% of the peak, slightly in front *)
      let cap_z0 = az -. (0.38 *. (az +. 2.2)) in
      let cap_hw = 3.0 *. 0.38 in
      let cfile = Printf.sprintf "snow_cap_%02d.glb" i in
      prism cfile ax az cap_z0 cap_hw 10.85 2.7;
      part (Printf.sprintf "snow_cap_%02d" i) cfile "matte"
        (0.94, 0.96, 0.99))
    near_peaks;
  (* snow field + frozen lake *)
  box "snow_field.glb" 0. 7. (-2.6) 50. 26. 1.2;
  part "snow_field" "snow_field.glb" "matte" (0.87, 0.91, 0.96);
  ellipsoid "frozen_lake.glb" (-1.) 3.5 (-1.96) 6.5 2.6 0.09;
  part "frozen_lake" "frozen_lake.glb" "plastic" (0.62, 0.76, 0.88);
  (* pines framing the foreground *)
  let pines =
    [ (-7.8, 0.5, 2.3); (-6.7, 2.6, 1.7); (-8.9, 3.2, 1.9);
      (-5.9, 5.2, 1.3); (7.9, 0.5, 2.5); (6.8, 2.8, 1.8);
      (9.0, 3.4, 2.1); (5.9, 5.5, 1.2); (-10.5, 5.0, 2.2);
      (10.6, 5.2, 2.3) ]
  in
  List.iteri
    (fun i (cx, cy, h) ->
      let tfile = Printf.sprintf "pine_trunk_%02d.glb" i in
      box tfile cx cy (-1.85) 0.16 0.16 0.5;
      part (Printf.sprintf "pine_trunk_%02d" i) tfile "matte"
        (0.32, 0.22, 0.14);
      let file = Printf.sprintf "pine_%02d.glb" i in
      cone file cx cy (-1.7) (0.34 *. h) h;
      part (Printf.sprintf "pine_%02d" i) file "matte"
        (0.09, 0.26, 0.17))
    pines;
  close_out oc;
  Printf.printf "skybox: %d parts + skybox.humanoc written\n"
    (28 + 2 + 12 + 22 + 2 + 20)
