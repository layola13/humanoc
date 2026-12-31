(* Bevy examples/3d/meshlet.rs -> GLB parts (MIT/Apache-2.0
   upstream bevy; attribution retained).
   Semantics copied: two rows of 5 bunnies, x=-1,-0.5,0,0.5,1
   (bevy x/2 for x=-2..2), front row bevy z=-0.3 with
   StandardMaterial colours #dc2626 #ea580c #facc15 #16a34a
   #0284c7 and perceptual_roughness 0,0.25,0.5,0.75,1 (in
   meshlet.humanoc), back row bevy z=0.3 rotated PI about Y
   with the custom MeshletDebugMaterial; white roughness-1
   plane 5x5. The bunny.meshlet_mesh asset (remote, dense
   meshlet-cluster format) is NOT copied: each bunny is
   rebuilt procedurally from ellipsoids (body/head/ears/
   tail, ~0.55 tall at the upstream 0.2 scale's visual
   size), one GLB part per piece (bob verify requires one
   piece per part). Back-row pieces get patchwork colours
   in the .humanoc as a labelled stand-in for cluster
   debug colouring -- NOT real meshlet clusters.
   Bevy y-up -> bob z-up: (x,y,z)->(x,-z,y): front row
   scene y=0.3 facing -y, back row scene y=-0.3 facing +y
   (the PI rotation). Default part format is GLB, not OBJ
   (AGENTS.md), via hb_geometry primitives via tools/hb_geometry.ml (hb_cli geometry); run with cwd = this
   directory; generated .glb parts are gitignored. *)
#use "../../tools/hb_geometry.ml";;

(* Ellipsoid bunny pieces: hb_geometry sphere-uv scaled
   (ellipsoid_scene), floor cuboid. *)
let bunny prefix x y dir =
  let p name = prefix ^ "_" ^ name ^ ".glb" in
  (* Line4 redo: horizontal body + low head + long thin ears
     (Stanford-bunny silhouette, still ellipsoid stand-in,
     real bunny.meshlet_mesh blocked) instead of upright
     snowman ellipsoids. *)
  Hb_geometry.ellipsoid_scene (p "body") (x, y -. dir *. 0.02, 0.09)
    (0.072, 0.115, 0.082) 36 24;
  Hb_geometry.ellipsoid_scene (p "head")
    (x, y +. dir *. 0.105, 0.165) (0.055, 0.058, 0.058) 36 24;
  Hb_geometry.ellipsoid_scene (p "ear_l")
    (x -. 0.026, y +. dir *. 0.075, 0.29) (0.022, 0.024, 0.085) 24 18;
  Hb_geometry.ellipsoid_scene (p "ear_r")
    (x +. 0.026, y +. dir *. 0.075, 0.29) (0.022, 0.024, 0.085) 24 18;
  Hb_geometry.ellipsoid_scene (p "tail")
    (x, y -. dir *. 0.13, 0.11) (0.03, 0.03, 0.03) 24 18

let () =
  Hb_geometry.box_scene "floor.glb" (0., 0., -0.01) (5., 5., 0.02) 0.;
  for i = 0 to 4 do
    let x = float_of_int (i - 2) /. 2. in
    bunny (Printf.sprintf "front%d" i) x 0.3 (-1.);
    bunny (Printf.sprintf "back%d" i) x (-0.3) 1.
  done;
  print_endline "meshlet: 51 glb parts written"
