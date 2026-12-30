(* Generator for examples/anisotropy: Bevy examples/3d/
   anisotropy.rs semantic copy (MIT/Apache-2.0 bevy). Upstream
   shows the glTF AnisotropyBarnLamp (KHR_materials_anisotropy,
   anisotropy texture) under a rotating directional light
   (illuminance 3000), with Space cycling directional/point/env-
   map lighting, Enter toggling anisotropy on/off, and Q swapping
   to a hidden r=0.1 sphere (GRAY_300, anisotropy_strength 1,
   anisotropy_rotation 0.5). Camera bevy (-0.4,0,0) -> origin,
   ScreenSpaceTransmission. Bevy Y-up (x,y,z) -> humanoc Z-up
   (x,-z,y); the lamp is rebuilt procedurally at ~10x scale
   (brushed-metal barn shade, glass bulb, glowing filament, stem
   and base) and the Q-alternate sphere is shown beside it, since
   a static rig=none project has no keyboard toggles.
   Run: (cd examples/anisotropy && ocaml gen.ml)
   Project form carries only material preset+colour, so
   anisotropy is expressed by the brushed_steel preset (bob's
   brushed-metal/aniso look); numeric anisotropy_strength /
   rotation / texture, the glTF asset, env-map/skybox ktx2 and
   UI text are blocked / excluded, registered in
   anisotropy.humanoc. Parts are GLB (AGENTS.md default), written
   via tools/glb.ml; run with cwd = this directory. *)
#use "../../tools/glb.ml";;

let pi = acos (-1.)

type vec = float * float * float

let sub (a, b, c) (d, e, f) : vec = (a -. d, b -. e, c -. f)

let cross (a, b, c) (d, e, f) : vec =
  ((b *. f) -. (c *. e), (c *. d) -. (a *. f), (a *. e) -. (b *. d))

let write_mesh path verts faces =
  let nv = Array.length verts in
  let normals = Array.make nv (0., 0., 0.) in
  List.iter
    (fun (a, b, c) ->
      let n = cross (sub verts.(b) verts.(a)) (sub verts.(c) verts.(a)) in
      List.iter
        (fun i ->
          let x, y, z = normals.(i) in
          let nx, ny, nz = n in
          normals.(i) <- (x +. nx, y +. ny, z +. nz))
        [ a; b; c ])
    faces;
  let vertices =
    Array.to_list
      (Array.mapi
         (fun i p ->
           let x, y, z = normals.(i) in
           let l = sqrt ((x *. x) +. (y *. y) +. (z *. z)) in
           let l = if l < 1e-12 then 1. else l in
           (p, (x /. l, y /. l, z /. l)))
         verts)
  in
  Glb.write path vertices faces

(* Lathe a profile of (radius, z) points around the Z axis at
   (cx, cy). Profile order bottom->top gives outward normals;
   repeat the profile back down the inside for a shade shell. *)
let lathe cx cy profile segs =
  let prof = Array.of_list profile in
  let np = Array.length prof in
  let verts = ref [] in
  for j = 0 to np - 1 do
    let r, z = prof.(j) in
    for i = 0 to segs - 1 do
      let th = 2. *. pi *. float_of_int i /. float_of_int segs in
      verts := (cx +. (r *. cos th), cy +. (r *. sin th), z) :: !verts
    done
  done;
  let verts = Array.of_list (List.rev !verts) in
  let idx i j = (j * segs) + (i mod segs) in
  let faces = ref [] in
  for j = 0 to np - 2 do
    for i = 0 to segs - 1 do
      let a = idx i j and b = idx i (j + 1) in
      let c = idx (i + 1) (j + 1) and d = idx (i + 1) j in
      faces := (a, c, b) :: (a, d, c) :: !faces
    done
  done;
  (verts, List.rev !faces)

let sphere cx cy cz r segs rings =
  let verts = ref [] in
  for j = 0 to rings do
    let phi = pi *. float_of_int j /. float_of_int rings in
    for i = 0 to segs - 1 do
      let th = 2. *. pi *. float_of_int i /. float_of_int segs in
      let nx = sin phi *. cos th and ny = sin phi *. sin th in
      let nz = cos phi in
      verts :=
        (cx +. (r *. nx), cy +. (r *. ny), cz +. (r *. nz)) :: !verts
    done
  done;
  let verts = Array.of_list (List.rev !verts) in
  let idx i j = (j * segs) + (i mod segs) in
  let faces = ref [] in
  for j = 0 to rings - 1 do
    for i = 0 to segs - 1 do
      let a = idx i j and b = idx i (j + 1) in
      let c = idx (i + 1) (j + 1) and d = idx (i + 1) j in
      faces := (a, b, c) :: (a, c, d) :: !faces
    done
  done;
  (verts, List.rev !faces)

(* Barn shade: flared cone/dome shell, outer profile up then inner
   profile back down so the underside is visible. Lamp axis x=-0.55. *)
let shade_profile =
  [
    (0.98, 1.55);
    (0.94, 1.72);
    (0.82, 1.95);
    (0.64, 2.18);
    (0.44, 2.38);
    (0.30, 2.52);
    (0.24, 2.66);
    (0.24, 2.78);
    (0.19, 2.78);
    (0.19, 2.62);
    (0.26, 2.48);
    (0.40, 2.34);
    (0.60, 2.14);
    (0.78, 1.92);
    (0.90, 1.70);
    (0.93, 1.55);
    (0.98, 1.55);
  ]

(* Stem + weighted base as one lathe. *)
let stand_profile =
  [
    (0.0, 0.0);
    (0.62, 0.0);
    (0.62, 0.10);
    (0.40, 0.20);
    (0.14, 0.28);
    (0.09, 0.40);
    (0.09, 2.55);
    (0.22, 2.62);
    (0.22, 2.80);
    (0.0, 2.80);
  ]

(* Socket collar between stem top and shade neck. *)
let socket_profile =
  [ (0.21, 2.30); (0.21, 2.62); (0.12, 2.66); (0.12, 2.30); (0.21, 2.30) ]

let () =
  let dir = Filename.dirname Sys.argv.(0) in
  let write name (verts, faces) = write_mesh (dir ^ "/" ^ name) verts faces in
  write "lamp_shade.glb" (lathe (-0.55) 0. shade_profile 64);
  write "lamp_stand.glb" (lathe (-0.55) 0. stand_profile 48);
  write "lamp_socket.glb" (lathe (-0.55) 0. socket_profile 32);
  (* glass bulb hanging below the shade rim, filament inside *)
  write "lamp_bulb.glb" (sphere (-0.55) 0. 1.38 0.30 40 28);
  write "lamp_filament.glb" (sphere (-0.55) 0. 1.38 0.10 24 16);
  (* Q-alternate anisotropic sphere, GRAY_300, shown beside lamp *)
  write "aniso_sphere.glb" (sphere 1.15 0. 1.05 0.72 56 40);
  (* floor disc to catch the brushed highlights' context *)
  write "floor.glb"
    (lathe 0. 0. [ (0.0, -0.02); (3.2, -0.02); (3.2, 0.0); (0.0, 0.0) ] 64);
  let oc = open_out (dir ^ "/anisotropy.humanoc") in
  output_string oc
    "# Bevy examples/3d/anisotropy.rs semantic copy (MIT/Apache-2.0\n\
     # bevy): AnisotropyBarnLamp glTF (KHR_materials_anisotropy)\n\
     # under a rotating directional light (illuminance 3000), plus\n\
     # the Q-alternate r=0.1 GRAY_300 sphere (anisotropy_strength\n\
     # 1, anisotropy_rotation 0.5) shown beside the lamp because a\n\
     # static project has no toggles. Lamp rebuilt procedurally at\n\
     # ~10x scale: brushed barn shade, glass bulb, glowing\n\
     # filament, stem+base. Bevy Y-up mapped to humanoc Z-up:\n\
     # (x,y,z)->(x,-z,y); camera reframed front-on for the pair.\n\
     # Approximations / blocked (project form = preset+colour only):\n\
     # - numeric anisotropy_strength/rotation and the anisotropy\n\
     #   texture (KHR_materials_anisotropy): no project form (bob\n\
     #   mat aniso= is not reachable); brushed_steel preset is the\n\
     #   brushed-metal anisotropic look for shade and sphere.\n\
     # - AnisotropyBarnLamp.gltf asset + basecolor/normal/ORM ktx2\n\
     #   textures: glTF/texture blocked, geometry approximated.\n\
     # - Space light cycling (directional/point/pisa env-map +\n\
     #   skybox ktx2), Enter anisotropy toggle, Q scene swap, help\n\
     #   text UI: interactive/UI, blocked/excluded; directional\n\
     #   mode fixed at t=0, bevy light (3,4,0) -> sun dir\n\
     #   (-0.6,0,-0.8), illuminance 3000 calibrated to bob sun.\n\
     # - ScreenSpaceTransmission: post-process, blocked; bulb uses\n\
     #   glass preset, filament neon preset + warm point light.\n\
     # Regenerate: (cd examples/anisotropy && ocaml gen.ml)\n\
     # Run (480p, 5 s video):\n\
     #   ocaml tools/humanoc.ml render --project examples/anisotropy/anisotropy.humanoc \\\n\
     #     --out build/examples/anisotropy --fast --size 854x480 \\\n\
     #     --frames 150 --fps 30 --render anisotropy.gif\n\
     schema=humanoc-project/1\n\
     character_id=10\n\
     topology=bevy-anisotropy/1\n\
     params_hash=anisotropy\n\
     rig=none\n\
     ground=false\n\
     camera=0.1,-6.2,1.7:0.1,0,1.25:40\n\
     light=sun:-0.6,0,-0.8:1,1,1:2.2\n\
     light=area:0,-5,3.2:0,0,1.2:0.95,0.97,1:260:7,4\n\
     light=point:-0.55,0,1.38:1,0.75,0.45:6:0.05\n\
     background=0.169,0.173,0.184:2.5\n\
     exposure=0.2\n\
     part=floor:floor.glb:matte:0.32,0.33,0.36\n\
     part=lamp_shade:lamp_shade.glb:brushed_steel:0.45,0.47,0.5\n\
     part=lamp_stand:lamp_stand.glb:steel:0.3,0.31,0.34\n\
     part=lamp_socket:lamp_socket.glb:brass:0.72,0.55,0.28\n\
     part=lamp_bulb:lamp_bulb.glb:glass:1,0.92,0.78\n\
     part=lamp_filament:lamp_filament.glb:neon:1,0.72,0.35\n\
     part=aniso_sphere:aniso_sphere.glb:brushed_steel:0.82,0.84,0.86\n";
  close_out oc;
  Printf.printf "anisotropy: lamp + sphere + anisotropy.humanoc written\n"
