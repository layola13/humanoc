(* Bevy examples/3d/transmission.rs -> GLB parts (hb_geometry) (MIT/Apache).
   Semantics copied: two default-material Cuboid(0.7) at
   (0.25,0.5,-2) EulerXYZ(1.4,3.7,21.3) and (-0.75,0.7,-2)
   EulerXYZ(0.4,2.3,4.7); candle Cylinder(r=0.5,h=2) at
   (-1,0,0); flame Sphere(r=0.9) scaled (0.1,0.2,0.1) at
   (-1,1.15,0); glass Sphere(r=0.9) at (1,0,0); R/G/B spheres
   r=0.45 at (1,-0.5,2)/(0,-0.5,2)/(-1,-0.5,2); 7x7 chessboard
   Plane3d 2x2 tiles at y=-1, x/z in -6..6 step 2; paper plane
   2x2 scaled (2,1,1) rotX(pi/2) at (0,0.5,-3) = vertical
   4x2 sheet. Icosphere ico(7) -> UV sphere approx; flat planes
   -> 0.02-thick boxes (bob verify needs closed volume).
   Bevy y-up -> bob z-up: (x,y,z)->(x,-z,y).
   Run: (cd examples/transmission && ocaml gen.ml); generated .glb gitignored *)
#use "../../tools/hb_geometry.ml";;

(* Bevy-frame presets for hb_geometry: EulerXYZ cubes via
   --euler-deg (glam intrinsic R = Rx*Ry*Rz), candle cylinder,
   flame ellipsoid via sphere --scale, glass/RGB spheres,
   chessboard tiles and paper sheet as thin cuboids. *)
let pi = 4.0 *. atan 1.0
let deg rad = rad *. 180.0 /. pi

let () =
  Hb_geometry.box_bevy "cube1.glb" (0.25, 0.5, -2.0) (0.7, 0.7, 0.7)
    (deg 1.4, deg 3.7, deg 21.3);
  Hb_geometry.box_bevy "cube2.glb" (-0.75, 0.7, -2.0) (0.7, 0.7, 0.7)
    (deg 0.4, deg 2.3, deg 4.7);
  Hb_geometry.cylinder_bevy "candle.glb" (-1.0, 0.0, 0.0) 0.5 2.0 50;
  Hb_geometry.ellipsoid_bevy "flame.glb" (-1.0, 1.15, 0.0)
    (0.09, 0.18, 0.09) 32 24;
  Hb_geometry.sphere_bevy "glass_sphere.glb" (1.0, 0.0, 0.0) 0.9 48 32;
  Hb_geometry.sphere_bevy "sphere_r.glb" (1.0, -0.5, 2.0) 0.45 48 32;
  Hb_geometry.sphere_bevy "sphere_g.glb" (0.0, -0.5, 2.0) 0.45 48 32;
  Hb_geometry.sphere_bevy "sphere_b.glb" (-1.0, -0.5, 2.0) 0.45 48 32;
  for x = -3 to 3 do
    for z = -3 to 3 do
      Hb_geometry.box_bevy
        (Printf.sprintf "tile_%s%d_%s%d.glb"
           (if x < 0 then "m" else "p") (abs x)
           (if z < 0 then "m" else "p") (abs z))
        (float x *. 2., -1.01, float z *. 2.) (2., 0.02, 2.)
        (0., 0., 0.)
    done
  done;
  Hb_geometry.box_bevy "paper.glb" (0.0, 0.5, -3.0) (4.0, 2.0, 0.02)
    (0., 0., 0.);
  print_endline "transmission: 58 glb parts written"
