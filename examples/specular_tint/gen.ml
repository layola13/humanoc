(* Bevy examples/3d/specular_tint.rs -> GLB parts (MIT/Apache
   upstream). Semantics copied: Sphere::default (r=0.5)
   uv(32,18) at origin, base_color BLACK, reflectance 1.0,
   specular_tint hsva(hue=0,1,1) = pure red, metallic 0,
   perceptual_roughness 0; camera bevy (-2,0,3.5)->origin
   fov 45 (default), Hdr, pisa Skybox brightness 3000 +
   EnvironmentMapLight intensity 25000, ambient black 0.
   Bevy y-up -> bob z-up: (x,y,z)->(x,-z,y), camera scene
   (-2,-3.5,0). This script also writes specular_tint.humanoc
   (bloom_3d precedent).
   Approximations / blocked (also in the .humanoc header):
   - SPECULAR TINT ITSELF: project form is preset+colour only,
     no reflectance/specular_tint/specular_tint_texture fields
     (blocked, not faked). The sphere is bob "chrome" preset
     tinted red: bob path-traces red-tinted reflections of the
     environment geometry. Mechanism differs (metallic F0 tint
     vs upstream dielectric specular tint on black base), the
     read is the same: a black sphere showing only red-tinted
     reflected light.
   - pisa skybox/env-map ktx2 textures blocked: pale backdrop
     sphere + neon env strips (bright features for the chrome
     to reflect) + area panels stand in for the env map.
   - SOLID/MAP radio UI + AlphaNoise specular map mode:
     excluded/blocked; static SOLID hue=0 snapshot (upstream
     hue only shifts on toggle; camera rotation 0.005 rad/
     frame is a static project, snapshot at start).
   Parts are GLB (AGENTS.md default, not OBJ) via tools/glb.ml;
   run with cwd = this directory:
     (cd examples/specular_tint && ocaml gen.ml)
   Generated .glb parts are gitignored, regenerated every render. *)
#use "../../tools/glb.ml";;

let pi = acos (-1.)

(* UV sphere, scene z-up centre + radius, smooth outward
   normals (pbr precedent); segs/rings copy upstream uv(32,18). *)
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

let header = {|
# Bevy examples/3d/specular_tint.rs semantic copy (MIT/Apache
# bevy): r=0.5 uv(32,18) sphere, base BLACK, reflectance 1,
# specular_tint hsva(0,1,1)=red, metallic 0, roughness 0;
# camera bevy (-2,0,3.5)->origin fov 45, Hdr, pisa skybox
# 3000 + EnvironmentMapLight 25000, ambient black.
# Bevy Y-up -> bob Z-up: (x,y,z)->(x,-z,y), camera (-2,-3.5,0).
# Approximations / blocked (preset+colour project form):
# - specular_tint/reflectance fields: BLOCKED, no such
#   surface. Sphere is red-tinted bob chrome: real red-tinted
#   reflections, metallic-F0 mechanism instead of dielectric
#   specular tint on black. Same read, not the same BRDF.
# - pisa ktx2 skybox/env map: blocked; pale backdrop sphere,
#   neon env strips and area panels are the reflected
#   environment (intensity 25000 calibrated to panel powers).
# - SOLID/MAP radio UI + AlphaNoise tint-map mode: UI
#   excluded, map blocked; SOLID hue=0 snapshot. Camera
#   rotation 0.005 rad/frame: static project.
# Regenerate: (cd examples/specular_tint && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/specular_tint/specular_tint.humanoc \
#     --out build/examples/specular_tint --fast --size 854x480 \
#     --frames 150 --fps 30 --render specular_tint.gif
schema=humanoc-project/1
character_id=17
topology=bevy-specular-tint/1
params_hash=specular_tint
rig=none
camera=-2,-3.5,0:0,0,0:45
light=area:-2,-5,3:0,0,0:1,0.98,0.94:350:6,4
light=area:4,-2,1:0,0,0:0.92,0.95,1:180:5,3
part=tint_sphere:tint_sphere.glb:chrome:0.92,0.04,0.04
part=backdrop:backdrop.glb:neon:0.5,0.58,0.7
part=env_strip_top:env_strip_top.glb:neon:1,0.98,0.94
part=env_strip_left:env_strip_left.glb:neon:0.85,0.9,1
part=env_strip_right:env_strip_right.glb:neon:1,0.85,0.65
part=env_strip_front:env_strip_front.glb:neon:0.95,0.95,0.95
|}

let () =
  write_sphere "tint_sphere.glb" (0., 0., 0.) 0.5 32 18;
  write_sphere "backdrop.glb" (0., 0., 0.) 12. 24 16;
  (* Env-map bright features for the chrome to reflect; all
     outside the camera frustum centre or behind the camera. *)
  Glb.write_box "env_strip_top.glb" (0., -0.6, 2.4) (4.5, 0.06, 0.4) 0.;
  Glb.write_box "env_strip_left.glb" (-2.8, -0.4, 0.2) (0.06, 0.4, 3.2) 0.;
  Glb.write_box "env_strip_right.glb" (4.5, -3.5, -0.4) (0.06, 0.4, 2.6) 0.;
  Glb.write_box "env_strip_front.glb" (-0.4, -4.6, 1.4) (3.6, 0.06, 0.35) 0.;
  let oc = open_out "specular_tint.humanoc" in
  output_string oc (String.sub header 1 (String.length header - 1));
  close_out oc;
  print_endline "specular_tint: 6 glb parts written"
