(* Bevy examples/3d/wireframe.rs -> GLB parts (hb_geometry) (MIT/Apache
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
   Run: ocaml examples/wireframe/gen.ml (GLBs beside itself, gitignored) *)
#use "../../tools/hb_geometry.ml";;

(* Bevy-frame cuboid presets for hb_geometry: fills and
   edge/diagonal bars are thin cuboids, diagonals oriented
   by --basis. *)
let s2 = sqrt 2. /. 2. (* 1/sqrt2, diagonal direction component *)

let box name cx cy cz sx sy sz =
  Hb_geometry.box_bevy name (cx, cy, cz) (sx, sy, sz) (0., 0., 0.)

(* 12 edge bars + optional 5 face diagonals for the cube centred
   at (cx,0.5,cz); names wf_<tag>_e<n> / wf_<tag>_d<n> *)
let wireframe_cube tag cx cz t diagonals =
  let n = ref 0 in
  let bar cx cy cz sx sy sz =
    box (Printf.sprintf "wf_%s_e%d.glb" tag !n) cx cy cz sx sy sz;
    incr n
  in
  (* 4 vertical edges *)
  List.iter (fun (dx, dz) ->
    bar (cx +. dx) 0.5 (cz +. dz) t (1. +. t) t)
    [ (-0.5, -0.5); (0.5, -0.5); (0.5, 0.5); (-0.5, 0.5) ];
  (* 4 edges along x (y = 0 / 1, z = cz +- 0.5) *)
  List.iter (fun (y, dz) ->
    bar cx y (cz +. dz) (1. +. t) t t)
    [ (0., -0.5); (0., 0.5); (1., -0.5); (1., 0.5) ];
  (* 4 edges along z (y = 0 / 1, x = cx +- 0.5) *)
  List.iter (fun (y, dx) ->
    bar (cx +. dx) y cz t t (1. +. t))
    [ (0., -0.5); (0., 0.5); (1., -0.5); (1., 0.5) ];
  if diagonals then begin
    let d = ref 0 in
    let diag centre basis half =
      Hb_geometry.obox_bevy
        (Printf.sprintf "wf_%s_d%d.glb" tag !d) centre basis half;
      incr d
    in
    let h = t /. 2. in
    (* +z / -z faces: diagonal in xy plane *)
    diag (cx, 0.5, cz +. 0.5) ((s2, s2, 0.), (-.s2, s2, 0.), (0., 0., 1.))
      (s2, h, h);
    diag (cx, 0.5, cz -. 0.5) ((s2, s2, 0.), (-.s2, s2, 0.), (0., 0., 1.))
      (s2, h, h);
    (* +x / -x faces: diagonal in zy plane *)
    diag (cx +. 0.5, 0.5, cz) ((0., s2, s2), (0., -.s2, s2), (1., 0., 0.))
      (s2, h, h);
    diag (cx -. 0.5, 0.5, cz) ((0., s2, s2), (0., -.s2, s2), (1., 0., 0.))
      (s2, h, h);
    (* top face: diagonal in xz plane (bottom occluded, omitted) *)
    diag (cx, 1., cz) ((s2, 0., s2), (s2, 0., -.s2), (0., 1., 0.))
      (s2, h, h)
  end

let () =
  box "plane.glb" 0. (-0.01) 0. 5. 0.02 5.;
  (* plane global wireframe, BLACK override: border + diagonal *)
  box "wf_plane_e0.glb" 0. 0.01 (-2.5) 5. 0.02 0.04;
  box "wf_plane_e1.glb" 0. 0.01 2.5 5. 0.02 0.04;
  box "wf_plane_e2.glb" (-2.5) 0.01 0. 0.04 0.02 5.;
  box "wf_plane_e3.glb" 2.5 0.01 0. 0.04 0.02 5.;
  Hb_geometry.obox_bevy "wf_plane_d0.glb" (0., 0.01, 0.)
    ((s2, 0., s2), (s2, 0., -.s2), (0., 1., 0.))
    (2.5 *. sqrt 2., 0.02, 0.01);
  (* fills (aqua cube has none upstream) *)
  box "cube_red.glb" (-2.) 0.5 (-2.) 1. 1. 1.;
  box "cube_orange.glb" (-1.) 0.5 (-1.) 1. 1. 1.;
  box "cube_lime.glb" 0. 0.5 0. 1. 1. 1.;
  box "cube_purple.glb" 1. 0.5 1. 1. 1. 1.;
  (* wireframe bars: orange=white global, lime, purple=yellow
     thick Quads (no diagonals), aqua cage with no fill *)
  wireframe_cube "orange" (-1.) (-1.) 0.035 true;
  wireframe_cube "lime" 0. 0. 0.035 true;
  wireframe_cube "purple" 1. 1. 0.07 false;
  wireframe_cube "aqua" 2. 2. 0.035 true;
  print_endline "wireframe: 73 glb parts written"
