(* Bevy examples/3d/blend_modes.rs -> GLB parts (MIT/Apache).
   Semantics copied: five Sphere(r=0.9) at x=-4,-2,0,2,4, y=0,
   base srgb(0.9,0.2,0.3), AlphaMode Opaque / Blend /
   Premultiplied / Add / Multiply left to right; 7x7 chessboard
   Plane3d 2x2 tiles at y=-1, x/z in -6..6 step 2. Icosphere
   ico(7) -> UV sphere approx; flat planes -> 0.02-thick boxes
   (bob verify needs closed volume).
   Bevy y-up -> bob z-up: (x,y,z)->(x,-z,y).
   Geometry via hb_geometry (tools/hb_geometry.ml glue); parts
   are GLB (was OBJ, migrated with the Rattle main.rt).
   Run: ocaml examples/blend_modes/gen.ml *)
#use "../../tools/hb_geometry.ml";;

let dir = Filename.dirname Sys.argv.(0)

let () =
  List.iter
    (fun (name, x) ->
      Hb_geometry.sphere_scene (Filename.concat dir name)
        (x, 0., 0.) 0.9 48 32)
    [ ("sphere_opaque.glb", -4.0); ("sphere_blend.glb", -2.0);
      ("sphere_premultiplied.glb", 0.0); ("sphere_add.glb", 2.0);
      ("sphere_multiply.glb", 4.0) ];
  for x = -3 to 3 do
    for z = -3 to 3 do
      (* bevy tile centre (2x,-1.01,2z) size 2x0.02x2 ->
         scene (2x,-2z,-1.01) size 2x2x0.02 *)
      Hb_geometry.box_scene
        (Filename.concat dir
           (Printf.sprintf "tile_%s%d_%s%d.glb"
              (if x < 0 then "m" else "p") (abs x)
              (if z < 0 then "m" else "p") (abs z)))
        (float x *. 2., float z *. -2., -1.01) (2., 2., 0.02) 0.
    done
  done;
  Printf.printf "blend_modes: 5 spheres + 49 tiles written\n"
