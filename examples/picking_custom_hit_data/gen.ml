(* Bevy examples/picking/custom_hit_data.rs (MIT/Apache
   upstream) -> GLB parts. Upstream scene: red Cuboid,
   green Sphere ico(2), blue Cylinder (all default size 1)
   at x=-1.5/0/1.5, y=0.5, Pickable; Plane3d 30x30
   DARK_GRAY Pickable::IGNORE; PointLight (0,8,4);
   Camera3d (0,2.5,6) -> (0,0.3,0). A custom picking
   backend raycasts and attaches TriangleHitInfo
   { triangle_vertices } as HitData extra; gizmos draw a
   white arrow (hit point + normal*0.5) and the hovered
   triangle outline (enlarged 1.05, offset 0.025).
   Replay form (see .humanoc header): the three shapes,
   a white hit-triangle plate + normal arrow + hit dot
   sweeping across them on one pendulum bone. Bevy y-up
   -> bob z-up (x,y,z)->(x,-z,y) baked into positions:
   shapes at z=0.5, camera/light in the .humanoc.
   Parts are GLB (AGENTS.md default, not OBJ) via
   hb_geometry primitives via tools/hb_geometry.ml (hb_cli geometry); run with cwd = this directory; generated
   .glb parts are gitignored, regenerated every render. *)
#use "../../tools/hb_geometry.ml";;

let () =
  Hb_geometry.box_scene "cuboid.glb" (-1.5, 0., 0.5) (1., 1., 1.) 0.;
  Hb_geometry.sphere_scene "green_sphere.glb" (0., 0., 0.5) 0.5 28 18;
  (* Cylinder r=0.5 h=1 standing on the plane: disc form. *)
  Hb_geometry.disc_scene "cylinder.glb" (1.5, 0., 0.5) 0.5 1. 36;
  (* Plane3d 30x30 -> 14x9 board (frame-filling, noted). *)
  Hb_geometry.box_scene "ground.glb" (0., 0., -0.02) (14., 9., 0.04) 0.;
  (* Hovered-triangle plate: hb_geometry extrusion wedge. *)
  Hb_geometry.wedge_scene "hit_triangle.glb"
    (-0.34, -0.62, 0.18) (0.34, -0.62, 0.18) (0., -0.62, 0.86) 0.03;
  (* Normal arrow: shaft disc + cone head pointing up. *)
  Hb_geometry.disc_scene "hit_arrow_shaft.glb" (0., -0.62, 1.08)
    0.035 0.44 12;
  Hb_geometry.cone_scene "hit_arrow_head.glb" (0., -0.62, 1.28)
    (0., -0.62, 1.52) 0.11 16;
  (* Hit dot at the triangle centre. *)
  Hb_geometry.sphere_scene "hit_dot.glb" (0., -0.66, 0.52) 0.07 28 18;
  print_endline "picking_custom_hit_data: 8 glb parts written"
