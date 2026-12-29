(* Bevy examples/3d/wireframe.rs -> OBJ parts (MIT/Apache
   upstream). Semantics copied: WireframeConfig global=true,
   default_color WHITE, xray_mode=false; five Cuboid::default()
   (1x1x1) on the diagonal, Plane3d 5x5 BLUE with BLACK
   WireframeColor override; PointLight default at (2,4,2) and
   Camera3d (-3,3.5,7) looking at origin live in
   wireframe.humanoc.
     (-2,0.5,-2) RED    NoWireframe        -> fill, no bars
     (-1,0.5,-1) ORANGE global             -> fill + white bars
     ( 0,0.5, 0) LIME   Wireframe LIME     -> fill + lime bars
     ( 1,0.5, 1) PURPLE Wireframe YELLOW, WireframeLineWidth 3,
                 WireframeTopology::Quads  -> fill + thick
                 yellow edge bars, NO face diagonals
     ( 2,0.5, 2) (none) Wireframe AQUA     -> no fill, aqua cage
   BLOCKED / approximation: bob and the .humanoc project form
   have no polygon-mode-line / wireframe surface (upstream needs
   WgpuFeatures::POLYGON_MODE_LINE + WireframePlugin), so each
   wireframe edge is a thin neon bar (0.035 thick, purple 0.07
   for line width 3; px width has no world-unit equivalent)
   centred on the cube edge, half proud of the fill. Default
   WireframeTopology::Triangles also draws each face's triangle
   diagonal, so orange/lime/aqua and the plane get diagonal
   bars (bottom face omitted: occluded by plane/fill); purple's
   explicit Quads topology gets none, preserving the contrast
   the example demonstrates. Diagonal direction per face is the
   mesh triangulation's, approximated uniformly here. Keyboard
   toggles (Z/X/C/V/B/N/M/K), xray/cull modes and the UI text
   overlay are interaction/UI surface: not copied, not faked.
   Bevy y-up -> bob z-up: (x,y,z) -> (x,-z,y). Plane gets 0.02
   thickness so bob sees a closed solid, top at y=0.
   Run: ocaml examples/wireframe/gen.ml (OBJs beside itself) *)

let dir = Filename.dirname Sys.argv.(0)

type mesh = { mutable verts : (float * float * float) list;
              mutable faces : int list list }

let new_mesh () = { verts = []; faces = [] }

(* add a Bevy-space vertex, stored mapped to bob space; 1-based idx *)
let v m (x, y, z) =
  m.verts <- (x, -.z, y) :: m.verts;
  List.length m.verts

let face m idxs = m.faces <- idxs :: m.faces
let quad m a b c d = face m [ a; b; c ]; face m [ a; c; d ]

(* closed solids must wind outward (bob verify: volume > 0);
   flip all faces if the signed volume says otherwise *)
let orient m =
  let vs = Array.of_list (List.rev m.verts) in
  let vol = List.fold_left (fun acc f ->
    match f with
    | [ a; b; c ] ->
        let (ax, ay, az) = vs.(a - 1) and (bx, by, bz) = vs.(b - 1)
        and (cx, cy, cz) = vs.(c - 1) in
        acc +. (ax *. (by *. cz -. bz *. cy)
                -. ay *. (bx *. cz -. bz *. cx)
                +. az *. (bx *. cy -. by *. cx)) /. 6.
    | _ -> acc) 0. m.faces in
  if vol < 0. then m.faces <- List.map List.rev m.faces

let write_obj name m =
  orient m;
  let oc = open_out (Filename.concat dir name) in
  List.iter (fun (x, y, z) -> Printf.fprintf oc "v %.6f %.6f %.6f\n" x y z)
    (List.rev m.verts);
  List.iter
    (fun f ->
      output_string oc "f";
      List.iter (Printf.fprintf oc " %d") f;
      output_char oc '\n')
    (List.rev m.faces);
  close_out oc;
  Printf.printf "%s: %d verts %d faces\n" name
    (List.length m.verts) (List.length m.faces)

(* oriented box: centre + three axes with half-extents, Bevy coords *)
let obox (cx, cy, cz) (ux, uy, uz) hu (vx, vy, vz) hv (wx, wy, wz) hw =
  let m = new_mesh () in
  let corner su sv sw =
    v m (cx +. su *. hu *. ux +. sv *. hv *. vx +. sw *. hw *. wx,
         cy +. su *. hu *. uy +. sv *. hv *. vy +. sw *. hw *. wy,
         cz +. su *. hu *. uz +. sv *. hv *. vz +. sw *. hw *. wz)
  in
  let a = corner (-1.) (-1.) (-1.) and b = corner 1. (-1.) (-1.) in
  let c = corner 1. (-1.) 1. and d = corner (-1.) (-1.) 1. in
  let e = corner (-1.) 1. (-1.) and f = corner 1. 1. (-1.) in
  let g = corner 1. 1. 1. and h = corner (-1.) 1. 1. in
  quad m e f g h; quad m b a d c; quad m a b f e;
  quad m c d h g; quad m b c g f; quad m d a e h;
  m

(* axis-aligned box, centre + full size, Bevy coords *)
let box cx cy cz sx sy sz =
  obox (cx, cy, cz) (1., 0., 0.) (sx /. 2.)
    (0., 1., 0.) (sy /. 2.) (0., 0., 1.) (sz /. 2.)

let s2 = sqrt 2. /. 2. (* 1/sqrt2, diagonal direction component *)

(* 12 edge bars + optional 5 face diagonals for the cube centred
   at (cx,0.5,cz); names wf_<tag>_e<n> / wf_<tag>_d<n> *)
let wireframe_cube tag cx cz t diagonals =
  let n = ref 0 in
  let bar m =
    write_obj (Printf.sprintf "wf_%s_e%d.obj" tag !n) m; incr n
  in
  (* 4 vertical edges *)
  List.iter (fun (dx, dz) ->
    bar (box (cx +. dx) 0.5 (cz +. dz) t (1. +. t) t))
    [ (-0.5, -0.5); (0.5, -0.5); (0.5, 0.5); (-0.5, 0.5) ];
  (* 4 edges along x (y = 0 / 1, z = cz +- 0.5) *)
  List.iter (fun (y, dz) ->
    bar (box cx y (cz +. dz) (1. +. t) t t))
    [ (0., -0.5); (0., 0.5); (1., -0.5); (1., 0.5) ];
  (* 4 edges along z (y = 0 / 1, x = cx +- 0.5) *)
  List.iter (fun (y, dx) ->
    bar (box (cx +. dx) y cz t t (1. +. t)))
    [ (0., -0.5); (0., 0.5); (1., -0.5); (1., 0.5) ];
  if diagonals then begin
    let d = ref 0 in
    let diag m =
      write_obj (Printf.sprintf "wf_%s_d%d.obj" tag !d) m; incr d
    in
    let h = t /. 2. in
    (* +z / -z faces: diagonal in xy plane *)
    diag (obox (cx, 0.5, cz +. 0.5) (s2, s2, 0.) s2
            (-.s2, s2, 0.) h (0., 0., 1.) h);
    diag (obox (cx, 0.5, cz -. 0.5) (s2, s2, 0.) s2
            (-.s2, s2, 0.) h (0., 0., 1.) h);
    (* +x / -x faces: diagonal in zy plane *)
    diag (obox (cx +. 0.5, 0.5, cz) (0., s2, s2) s2
            (0., -.s2, s2) h (1., 0., 0.) h);
    diag (obox (cx -. 0.5, 0.5, cz) (0., s2, s2) s2
            (0., -.s2, s2) h (1., 0., 0.) h);
    (* top face: diagonal in xz plane (bottom occluded, omitted) *)
    diag (obox (cx, 1., cz) (s2, 0., s2) s2
            (-.s2, 0., s2) h (0., 1., 0.) h)
  end

let () =
  write_obj "plane.obj" (box 0. (-0.01) 0. 5. 0.02 5.);
  (* plane global wireframe, BLACK override: border + diagonal *)
  write_obj "wf_plane_e0.obj" (box 0. 0.01 (-2.5) 5. 0.02 0.04);
  write_obj "wf_plane_e1.obj" (box 0. 0.01 2.5 5. 0.02 0.04);
  write_obj "wf_plane_e2.obj" (box (-2.5) 0.01 0. 0.04 0.02 5.);
  write_obj "wf_plane_e3.obj" (box 2.5 0.01 0. 0.04 0.02 5.);
  write_obj "wf_plane_d0.obj"
    (obox (0., 0.01, 0.) (s2, 0., s2) (2.5 *. sqrt 2.)
       (-.s2, 0., s2) 0.02 (0., 1., 0.) 0.01);
  (* fills (aqua cube has none upstream) *)
  write_obj "cube_red.obj" (box (-2.) 0.5 (-2.) 1. 1. 1.);
  write_obj "cube_orange.obj" (box (-1.) 0.5 (-1.) 1. 1. 1.);
  write_obj "cube_lime.obj" (box 0. 0.5 0. 1. 1. 1.);
  write_obj "cube_purple.obj" (box 1. 0.5 1. 1. 1. 1.);
  (* wireframe bars: orange=white global, lime, purple=yellow
     thick Quads (no diagonals), aqua cage with no fill *)
  wireframe_cube "orange" (-1.) (-1.) 0.035 true;
  wireframe_cube "lime" 0. 0. 0.035 true;
  wireframe_cube "purple" 1. 1. 0.07 false;
  wireframe_cube "aqua" 2. 2. 0.035 true
