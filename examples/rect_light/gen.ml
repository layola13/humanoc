(* Generator for examples/rect_light: Bevy
   examples/3d/rect_light.rs semantic copy. White reflective
   floor (metallic 1, roughness 0.6), white r=1 sphere resting
   on it, two rectangular area lights (red 2x1 above-front,
   blue 1.5x4 behind), camera bevy (-8,5,8) looking at (0,1,0).
   Bevy Y-up (x,y,z) -> humanoc Z-up (x,-z,y).
   Run from repo root: ocaml examples/rect_light/gen.ml *)

let pi = acos (-1.)

let write_sphere path cx cy cz r segs rings =
  let oc = open_out path in
  Printf.fprintf oc
    "# sphere r=%.3f centre (%.3f,%.3f,%.3f) Z-up, UV %dx%d, smooth normals\n"
    r cx cy cz segs rings;
  for j = 0 to rings do
    let phi = pi *. float_of_int j /. float_of_int rings in
    for i = 0 to segs do
      let th = 2. *. pi *. float_of_int i /. float_of_int segs in
      let nx = sin phi *. cos th and ny = sin phi *. sin th
      and nz = cos phi in
      Printf.fprintf oc "v %.6f %.6f %.6f\n" (cx +. r *. nx)
        (cy +. r *. ny) (cz +. r *. nz);
      Printf.fprintf oc "vn %.6f %.6f %.6f\n" nx ny nz
    done
  done;
  let idx i j = (j * (segs + 1)) + i + 1 in
  for j = 0 to rings - 1 do
    for i = 0 to segs - 1 do
      let a = idx i j and b = idx i (j + 1)
      and c = idx (i + 1) (j + 1) and d = idx (i + 1) j in
      Printf.fprintf oc "f %d//%d %d//%d %d//%d %d//%d\n" a a b b c c d d
    done
  done;
  close_out oc

let write_box path hx hy z0 z1 =
  let oc = open_out path in
  Printf.fprintf oc "# box x[%.3f,%.3f] y[%.3f,%.3f] z[%.3f,%.3f]\n"
    (-.hx) hx (-.hy) hy z0 z1;
  let vs =
    [ (-.hx, -.hy, z0); (hx, -.hy, z0); (hx, hy, z0); (-.hx, hy, z0);
      (-.hx, -.hy, z1); (hx, -.hy, z1); (hx, hy, z1); (-.hx, hy, z1) ]
  in
  List.iter
    (fun (x, y, z) -> Printf.fprintf oc "v %.6f %.6f %.6f\n" x y z)
    vs;
  output_string oc
    "f 1 4 3 2\nf 5 6 7 8\nf 1 2 6 5\nf 2 3 7 6\nf 3 4 8 7\nf 4 1 5 8\n";
  close_out oc

let () =
  let dir = "examples/rect_light" in
  write_box (dir ^ "/floor.obj") 10. 10. (-0.1) 0.;
  write_sphere (dir ^ "/sphere.obj") 0. 0. 1. 1. 32 22;
  let oc = open_out (dir ^ "/rect_light.humanoc") in
  output_string oc
    "# Bevy examples/3d/rect_light.rs semantic copy (MIT/Apache-2.0\n\
     # bevy): sphere on reflective floor lit by two rectangular\n\
     # area lights; floor white metallic=1 roughness=0.6, sphere\n\
     # white default material, red RectLight 2x1 at bevy (1,3,1)\n\
     # looking at (0,1,0), blue RectLight 1.5x4 at bevy (-2,1.5,-3)\n\
     # facing the sphere, camera bevy (-8,5,8) -> (0,1,0).\n\
     # Bevy Y-up mapped to humanoc Z-up: (x,y,z)->(x,-z,y); rect\n\
     # lights -> bob area lights (at/look/size w,h).\n\
     # Approximations / blocked (project form = preset+colour,\n\
     # area power in bob watts):\n\
     # - floor metallic/roughness -> brushed_steel preset, white.\n\
     # - RectLight intensity 100000 / 800000 (ratio 1:8 kept) ->\n\
     #   area power 60 / 480 W calibrated for bob exposure; range\n\
     #   20 has no area form, blocked.\n\
     # - ArrowUp/Down floor-roughness adjust, G gizmo toggle,\n\
     #   FreeCamera, UI text: interactive/UI, excluded; floor\n\
     #   roughness fixed at the initial 0.6 expression.\n\
     # Regenerate: ocaml examples/rect_light/gen.ml\n\
     # Run (480p, 5 s video):\n\
     #   ocaml tools/humanoc.ml render --project examples/rect_light/rect_light.humanoc \\\n\
     #     --out build/examples/rect_light --fast --size 854x480 \\\n\
     #     --frames 150 --fps 30 --render rect_light.gif\n\
     schema=humanoc-project/1\n\
     character_id=6\n\
     topology=bevy-rect-light/1\n\
     params_hash=rect_light\n\
     rig=none\n\
     camera=-8,-8,5:0,0,1:40\n\
     light=area:1,-1,3:0,0,1:1,0.3,0.2:60:2,1\n\
     light=area:-2,3,1.5:0,0,1:0.5,0.7,1:480:1.5,4\n\
     part=floor:floor.obj:brushed_steel:0.95,0.95,0.95\n\
     part=ball:sphere.obj:plastic:1,1,1\n";
  close_out oc;
  Printf.printf "rect_light: floor+sphere+rect_light.humanoc written\n"
