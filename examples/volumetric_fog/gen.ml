(* Bevy examples/3d/volumetric_fog.rs -> GLB parts
   (MIT/Apache-2.0 upstream bevy; attribution retained).
   Semantics copied (default settings: volumetric spot +
   point on, non-volumetric directional off): camera bevy
   (-1.7,1.5,4.5)->(-1.5,1.7,3.5), Tonemapping::
   TonyMcMapface, Bloom::default, pisa skybox brightness
   1000, VolumetricFog ambient_intensity 0,
   GlobalAmbientLight::NONE, clear colour srgb
   (0.02,0.02,0.02); red PointLight bevy (-0.4,1.9,1)
   intensity 10000 range 150 shadows on + VolumetricLight,
   moving x -1.93..-0.4; white SpotLight bevy
   (-1.8,3.9,-2.7)->origin intensity 50000 inner 0.76
   outer 0.94 rad shadows on + VolumetricLight; FogVolume
   scale 35; glTF scene VolumetricFogExample.glb (with its
   own directional light made volumetric) NOT copied --
   a dark room is rebuilt procedurally: floor, back wall
   with a bright window opening, side walls, pillars,
   crates, red lamp globe at the point-light position.
   Bevy y-up -> bob z-up: (x,y,z)->(x,-z,y): camera
   (-1.7,-4.5,1.5)->(-1.5,-3.5,1.7), red point
   (-0.4,-1,1.9), spot (-1.8,2.7,3.9)->origin.
   Default part format is GLB, not OBJ (AGENTS.md), via
   tools/glb.ml; run with cwd = this directory; generated
   .glb parts are gitignored. *)
#use "../../tools/glb.ml";;

let pi = acos (-1.)
let box name centre size = Glb.write_box name centre size 0.

let write_sphere path (cx, cy, cz) r segs rings =
  let verts = ref [] in
  for j = 0 to rings do
    let phi = pi *. float_of_int j /. float_of_int rings in
    for i = 0 to segs - 1 do
      let th = 2. *. pi *. float_of_int i /. float_of_int segs in
      let nx = sin phi *. cos th and ny = sin phi *. sin th
      and nz = cos phi in
      verts :=
        ((cx +. r *. nx, cy +. r *. ny, cz +. r *. nz), (nx, ny, nz))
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
  Glb.write path (List.rev !verts) !faces

let () =
  box "floor.glb" (0., 0., -0.05) (9., 10., 0.1);
  box "ceiling.glb" (0., 0., 4.55) (9., 10., 0.1);
  box "wall_left.glb" (-3.55, 0., 2.25) (0.1, 10., 4.5);
  box "wall_right.glb" (3.55, 0., 2.25) (0.1, 10., 4.5);
  (* Back wall (scene y=3.5) around a window opening
     x -0.2..1.8, z 1.2..3.4, bright pane behind it. *)
  box "back_left.glb" (-1.85, 3.5, 2.25) (3.3, 0.15, 4.5);
  box "back_right.glb" (2.65, 3.5, 2.25) (1.7, 0.15, 4.5);
  box "back_below.glb" (0.8, 3.5, 0.6) (2., 0.15, 1.2);
  box "back_above.glb" (0.8, 3.5, 3.95) (2., 0.15, 1.1);
  box "window_pane.glb" (0.8, 3.72, 2.3) (2., 0.08, 2.2);
  box "window_bar_v.glb" (0.8, 3.5, 2.3) (0.09, 0.18, 2.2);
  box "window_bar_h.glb" (0.8, 3.5, 2.3) (2., 0.18, 0.09);
  (* Pillars the light shafts break around + crates. *)
  box "pillar_l.glb" (-1.9, 1.2, 2.25) (0.45, 0.45, 4.5);
  box "pillar_r.glb" (2.1, 0.6, 2.25) (0.45, 0.45, 4.5);
  box "crate0.glb" (-0.9, 0.9, 0.35) (0.7, 0.7, 0.7);
  box "crate1.glb" (-0.15, 1.15, 0.28) (0.56, 0.56, 0.56);
  box "crate2.glb" (1.35, -0.7, 0.4) (0.8, 0.8, 0.8);
  (* Red lamp globe at the volumetric point light. *)
  write_sphere "red_globe.glb" (-0.4, -1., 1.9) 0.11 28 20;
  box "lamp_cord.glb" (-0.4, -1., 3.25) (0.03, 0.03, 2.5);
  print_endline "volumetric_fog: 18 glb parts written"
