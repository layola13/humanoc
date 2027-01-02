(* Bevy examples/picking/mesh_picking.rs (MIT/Apache
   upstream) -> GLB parts. Upstream: MeshPickingPlugin;
   9 shapes (Cuboid, Tetrahedron, Capsule3d, Torus,
   Cylinder, Cone, ConicalFrustum, Sphere ico(5),
   Sphere uv(32,18), all default size) in a row
   x=-7..7, y=2, z=2.5, rotX(-PI/4), white material,
   PointerOver -> CYAN_300, PointerPress -> YELLOW_300,
   PointerOut/Release restore, PointerDrag rotates;
   7 extrusions (Rectangle, Capsule2d, Annulus, Circle,
   Ellipse, RegularPolygon, Triangle2d, depth 1) at
   x=-8..8, y=2, z=-2.5; Plane3d 50x50 GRAY_300
   Pickable::IGNORE; PointLight (8,16,8) intensity 1e7
   range 100 shadows; Camera3d (0,7,14) -> (0,1,0);
   all shapes rotate_y(dt/2); gizmo hit sphere r=0.05
   RED_500 + arrow normal*0.5 PINK_100 at nearest hit.
   Replay form (see .humanoc header): both rows, every
   shape on its own rotate bone, red hit dot + pink
   normal arrow sweeping the front row, hover (cyan) and
   pressed (yellow) state colours baked on two shapes.
   Bevy y-up -> bob z-up (x,y,z)->(x,-z,y): front row
   y=-2.5, back row y=2.5, shapes z=2, camera/light in
   the .humanoc. Upstream rotX(-PI/4) initial tilt is
   not baked (rotate bones start level, noted).
   Parts are GLB (AGENTS.md default, not OBJ) via
   hb_geometry primitives via tools/hb_geometry.ml (hb_cli geometry); run with cwd = this directory; generated
   .glb parts are gitignored, regenerated every render. *)
#use "../../tools/hb_geometry.ml";;

(* hb_geometry primitives in scene placement: capsule/cylinder/
   cone/frustum axes are bevy +Y = scene +Z; torus/tetrahedron
   take the frame basis so local axes land on scene axes;
   extrusions profile in bevy XY = scene XZ, depth bevy Z =
   scene -Y. *)
let geo shape out params centre extra =
  Hb_geometry.geometry shape out
    (if params = "" then None else Some params)
    (Hb_geometry.to_bevy centre) extra
let frame_basis =
  Hb_geometry.basis_arg ((1., 0., 0.), (0., 0., -1.), (0., 1., 0.))

let () =
  let fy = -2.5 and by = 2.5 and z = 2. in
  let fx i = -7. +. 14. *. float_of_int i /. 8. in
  let bx i = -8. +. 16. *. float_of_int i /. 6. in
  (* Front row: 9 shapes. *)
  Hb_geometry.box_scene "shape_cuboid.glb" (fx 0, fy, z) (1., 1., 1.) 0.;
  geo "tetrahedron" "shape_tetrahedron.glb" "" (fx 1, fy, z)
    (Hb_geometry.scale_arg (0.9814, 0.9814, 0.9814) @ frame_basis);
  geo "capsule" "shape_capsule.glb"
    "radius=0.5,half_length=0.5,longitudes=28,latitudes=12"
    (fx 2, fy, z) [];
  geo "torus" "shape_torus.glb"
    "major_radius=0.62,minor_radius=0.2,major_resolution=36,minor_resolution=16"
    (fx 3, fy, z) frame_basis;
  Hb_geometry.disc_scene "shape_cylinder.glb" (fx 4, fy, z) 0.5 1. 32;
  Hb_geometry.cone_scene "shape_cone.glb" (fx 5, fy, z -. 0.5)
    (fx 5, fy, z +. 0.5) 0.5 32;
  geo "conical-frustum" "shape_frustum.glb"
    "radius_bottom=0.5,radius_top=0.25,height=1,resolution=32"
    (fx 6, fy, z) [];
  Hb_geometry.sphere_ico_scene "shape_sphere_ico.glb" (fx 7, fy, z)
    0.5 2;
  Hb_geometry.sphere_scene "shape_sphere_uv.glb" (fx 8, fy, z)
    0.5 32 18;
  (* Back row: 7 extrusions, depth 1 along scene Y. *)
  let extr out params centre =
    geo "extrusion" out (params ^ ",half_depth=0.5") centre [] in
  extr "extr_rectangle.glb" "profile=rectangle,size=1:1" (bx 0, by, z);
  extr "extr_capsule.glb"
    "profile=ellipse,half_size=0.5:0.75,resolution=28" (bx 1, by, z);
  extr "extr_annulus.glb"
    "profile=annulus,inner_radius=0.3,outer_radius=0.5,resolution=36"
    (bx 2, by, z);
  extr "extr_circle.glb" "profile=circle,radius=0.5,resolution=36"
    (bx 3, by, z);
  extr "extr_ellipse.glb"
    "profile=ellipse,half_size=0.75:0.4,resolution=36" (bx 4, by, z);
  extr "extr_polygon.glb"
    "profile=regular-polygon,radius=0.5,sides=6" (bx 5, by, z);
  extr "extr_triangle.glb"
    "profile=regular-polygon,radius=0.58,sides=3" (bx 6, by, z);
  (* Ground plane 50x50 -> 34x20 board, Pickable::IGNORE. *)
  Hb_geometry.box_scene "ground.glb" (0., 0., -0.02) (34., 20., 0.04) 0.;
  (* Hit dot + pink normal arrow, sweeping the front row. *)
  Hb_geometry.sphere_scene "hit_dot.glb" (0., fy -. 0.72, z) 0.14 18 12;
  Hb_geometry.disc_scene "hit_arrow_shaft.glb" (0., fy -. 0.72, z +. 0.36)
    0.04 0.52 10;
  Hb_geometry.cone_scene "hit_arrow_head.glb" (0., fy -. 0.72, z +. 0.6)
    (0., fy -. 0.72, z +. 0.9) 0.13 14;
  print_endline "picking_mesh_picking: 20 glb parts written"
