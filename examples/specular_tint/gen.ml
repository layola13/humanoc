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
   Parts are GLB (AGENTS.md default, not OBJ) via tools/hb_geometry.ml (hb_geometry);
   run with cwd = this directory:
     (cd examples/specular_tint && ocaml gen.ml)
   Generated .glb parts are gitignored, regenerated every render. *)
#use "../../tools/hb_geometry.ml";;


(* Spheres/boxes: hb_geometry sphere-uv/cuboid via Hb_geometry. *)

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
# Similarity redo (2026-12-30, docs/SIMILARITY.md):
# pisa courtyard facade stand-in panels (sky band +
# tan arcade + plaza) behind the sphere, area powers
# up, exposure 0.3, brighter red chrome.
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
light=area:-2,-5,3:0,0,0:1,0.98,0.94:500:6,4
light=area:4,-2,1:0,0,0:0.92,0.95,1:260:5,3
exposure=0.3
part=tint_sphere:tint_sphere.glb:chrome:1,0.08,0.08
mat=tint_sphere;emissive=0.6,0.03,0.03;emission=0.4
part=backdrop:backdrop.glb:neon:0.45,0.43,0.38
part=env_strip_top:env_strip_top.glb:neon:1,0.98,0.94
part=env_strip_left:env_strip_left.glb:neon:0.85,0.9,1
part=env_strip_right:env_strip_right.glb:neon:1,0.85,0.65
part=env_strip_front:env_strip_front.glb:neon:0.95,0.95,0.95
part=sky_band:sky_band.glb:neon:0.2,0.35,0.6
part=facade:facade.glb:neon:0.35,0.32,0.27
part=plaza:plaza.glb:neon:0.32,0.3,0.28
part=arch0:arch0.glb:neon:0.1,0.09,0.08
part=arch1:arch1.glb:neon:0.1,0.09,0.08
part=arch2:arch2.glb:neon:0.1,0.09,0.08
part=arch3:arch3.glb:neon:0.1,0.09,0.08
part=arch4:arch4.glb:neon:0.1,0.09,0.08
part=arch5:arch5.glb:neon:0.1,0.09,0.08
|}

let () =
  Hb_geometry.sphere_scene "tint_sphere.glb" (0., 0., 0.) 0.5 32 18;
  Hb_geometry.sphere_scene "backdrop.glb" (0., 0., 0.) 30. 24 16;
  (* Env-map bright features for the chrome to reflect; all
     outside the camera frustum centre or behind the camera. *)
  Hb_geometry.box_scene "env_strip_top.glb" (0., -0.6, 2.4) (4.5, 0.06, 0.4) 0.;
  Hb_geometry.box_scene "env_strip_left.glb" (-2.8, -0.4, 0.2) (0.06, 0.4, 3.2) 0.;
  Hb_geometry.box_scene "env_strip_right.glb" (4.5, -3.5, -0.4) (0.06, 0.4, 2.6) 0.;
  Hb_geometry.box_scene "env_strip_front.glb" (-0.4, -4.6, 1.4) (3.6, 0.06, 0.35) 0.;
  (* Pisa courtyard facade stand-in behind the sphere:
     sky band + tan arcade facade + plaza (skybox photo
     blocked, registered). *)
  let rot = -29.7 in
  Hb_geometry.box_scene "sky_band.glb" (3.97, 6.95, 3.5) (30., 0.1, 3.) rot;
  Hb_geometry.box_scene "facade.glb" (3.97, 6.95, 0.5) (30., 0.1, 3.) rot;
  Hb_geometry.box_scene "plaza.glb" (3.97, 6.95, -3.) (30., 0.1, 4.) rot;
  List.iteri
    (fun i off ->
      Hb_geometry.box_scene (Printf.sprintf "arch%d.glb" i)
        (3.97 -. (0.868 *. off) -. 0.05, 6.95 +. (0.496 *. off) -. 0.09, 0.3)
        (1.6, 0.1, 2.2) rot)
    [ -7.5; -4.5; -1.5; 1.5; 4.5; 7.5 ];
  let oc = open_out "specular_tint.humanoc" in
  output_string oc (String.sub header 1 (String.length header - 1));
  close_out oc;
  print_endline "specular_tint: 15 glb parts written"
