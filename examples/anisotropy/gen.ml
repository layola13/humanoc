(* Generator for examples/anisotropy: Bevy examples/3d/
   anisotropy.rs semantic copy (MIT/Apache-2.0 bevy). Upstream
   shows the glTF AnisotropyBarnLamp (KHR_materials_anisotropy,
   anisotropy texture) under a rotating directional light
   (illuminance 3000), with Space cycling directional/point/env-
   map lighting, Enter toggling anisotropy on/off, and Q swapping
   to a hidden r=0.1 sphere (GRAY_300, anisotropy_strength 1,
   anisotropy_rotation 0.5). Camera bevy (-0.4,0,0) -> origin,
   ScreenSpaceTransmission. Bevy Y-up (x,y,z) -> humanoc Z-up
   (x,-z,y); Asset audit B (2026-12-31): the lamp is the
   TRUE AnisotropyBarnLamp glTF (pinned fetch size+md5,
   never committed; copyright in glTF: (c) 2023 Wayfair,
   model/textures Eric Chadwick, CC BY 4.0), 3 nodes
   preset=gltf at 7x beside the Q-alternate sphere, since
   a static rig=none project has no keyboard toggles.
   Run: (cd examples/anisotropy && ocaml gen.ml)
   KHR anisotropy (strength/rotation/ktx2 texture) and
   ktx2 normal/ORM pictures are blocked in bob: derived
   glTF drops those references (see write_derived_lamp),
   geometry + basecolor jpeg stay true; sphere keeps
   brushed_steel preset. Env-map/skybox ktx2 + UI text
   blocked/excluded, registered in anisotropy.humanoc. Parts are GLB (AGENTS.md default), written
   via tools/glb.ml; run with cwd = this directory. *)
#use "../../tools/glb.ml";;
#use "../../tools/bevy_asset.ml";;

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

(* Derived glTF: upstream node names contain spaces
   ("Lamp Metal" etc.), which the project @node token
   rejects, and LampMetal references ktx2 normal/ORM/
   anisotropy pictures bob cannot read (verify fail-closed
   on left-out pictures, probed). Derived copy renames
   nodes spaceless and drops only the ktx2 texture
   references + anisotropy/clearcoat extensions; geometry,
   materials and the basecolor jpeg stay upstream-true
   (byte-identical copy named .png: build staging copies
   only .png/.hdr pictures beside the extract, bob sniffs
   the JPEG content; probed verify ok).
   KHR anisotropy itself is blocked in bob (registered). *)
let write_derived_lamp dir =
  let src = Filename.concat dir "AnisotropyBarnLamp.gltf" in
  let ic = open_in src in
  let s = really_input_string ic (in_channel_length ic) in
  close_in ic;
  let s = List.fold_left (fun s (a, b) ->
    let la = String.length a in
    let buf = Buffer.create (String.length s) in
    let rec go i =
      if i >= String.length s then ()
      else if i + la <= String.length s
              && String.sub s i la = a then
        (Buffer.add_string buf b; go (i + la))
      else (Buffer.add_char buf s.[i]; go (i + 1)) in
    go 0; Buffer.contents buf) s
    [ ("Lamp Metal", "LampMetal");
      ("Lamp Filament", "LampFilament");
      ("Lamp Glass", "LampGlass");
      ("AnisotropyBarnLamp_basecolor.jpeg",
       "AnisotropyBarnLamp_basecolor.png");
      (",\n        \"metallicRoughnessTexture\": {\n          \"index\": 1\n        }", "");
      (",\n      \"normalTexture\": {\n        \"index\": 0\n      }", "");
      (",\n      \"occlusionTexture\": {\n        \"index\": 1\n      }", "");
      ("      \"extensions\": {\n        \"KHR_materials_anisotropy\": {\n          \"anisotropyStrength\": 1,\n          \"anisotropyRotation\": 0,\n          \"anisotropyTexture\": {\n            \"index\": 3\n          }\n        },\n        \"KHR_materials_clearcoat\": {\n          \"clearcoatFactor\": 0.25,\n          \"clearcoatRoughnessFactor\": 0.15,\n          \"clearcoatNormalTexture\": {\n            \"index\": 0\n          }\n        }\n      }\n", "") ] in
  let oc = open_out
      (Filename.concat dir "AnisotropyBarnLamp_derived.gltf") in
  output_string oc s; close_out oc;
  let ic = open_in_bin
      (Filename.concat dir "AnisotropyBarnLamp_basecolor.jpeg") in
  let jpg = really_input_string ic (in_channel_length ic) in
  close_in ic;
  let oc = open_out_bin
      (Filename.concat dir "AnisotropyBarnLamp_basecolor.png") in
  output_string oc jpg; close_out oc

let () =
  let dir = Filename.dirname Sys.argv.(0) in
  let write name (verts, faces) = write_mesh (dir ^ "/" ^ name) verts faces in
  Bevy_asset.fetch "assets/models/AnisotropyBarnLamp"
    [ ("AnisotropyBarnLamp.gltf", 6813,
       "6a66dd53b4fc59d95640dd83be8fc22a");
      ("AnisotropyBarnLamp.bin", 409580,
       "ab2a0937ffebb31948f25412590e92d7");
      ("AnisotropyBarnLamp_basecolor.jpeg", 259889,
       "60813f6d9cd3ae14d9b28faa278a46c3");
      ("AnisotropyBarnLamp_normalbump.ktx2", 56297,
       "98e9a582a2d84b94326aaaeb3b84bbf2");
      ("AnisotropyBarnLamp_occlusionroughnessmetal.ktx2", 291027,
       "4effdd713df2e3b5b0a6935398c1f781");
      ("AnisotropyBarnLamp_anisotropy.ktx2", 150304,
       "9d3f6edaff6a27a7547952eb3b2c806f") ];
  write_derived_lamp dir;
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
     # static project has no toggles. Asset audit B: TRUE\n\
     # AnisotropyBarnLamp glTF 3 nodes preset=gltf at 7x\n\
     # (pinned fetch size+md5, never committed; (c) 2023\n\
     # Wayfair / Eric Chadwick CC BY 4.0 in glTF copyright).\n\
     # Derived glTF: spaceless node names, ktx2 normal/ORM/\n\
     # anisotropy references dropped (bob cannot read ktx2,\n\
     # verify fail-closed probed); geometry + basecolor jpeg\n\
     # true. KHR anisotropy blocked; sphere brushed_steel.\n\
     # - Space light cycling (directional/point/pisa env-map +\n\
     #   skybox ktx2), Enter anisotropy toggle, Q scene swap, help\n\
     #   text UI: interactive/UI, blocked/excluded; directional\n\
     #   mode fixed at t=0, bevy light (3,4,0) -> sun dir\n\
     #   (-0.6,0,-0.8), illuminance 3000 calibrated to bob sun.\n\
     # - ScreenSpaceTransmission: post-process, blocked;\n\
     #   warm point light at true filament position.\n\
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
     light=point:-0.56,-0.13,0.52:1,0.75,0.45:6:0.05\n\
     background=0.169,0.173,0.184:2.5\n\
     exposure=0.2\n\
     asset=AnisotropyBarnLamp.bin\n\
     asset=AnisotropyBarnLamp_basecolor.png\n\
     part=floor:floor.glb:matte:0.32,0.33,0.36\n\
     part=lamp_metal:AnisotropyBarnLamp_derived.gltf@LampMetal:gltf:1,1,1\n\
     transform=lamp_metal;pos=-0.49,0.79,1.54;scale=7,7,7\n\
     part=lamp_filament:AnisotropyBarnLamp_derived.gltf@LampFilament:gltf:1,1,1\n\
     transform=lamp_filament;pos=-0.49,0.79,1.54;scale=7,7,7\n\
     part=lamp_glass:AnisotropyBarnLamp_derived.gltf@LampGlass:gltf:1,1,1\n\
     transform=lamp_glass;pos=-0.49,0.79,1.54;scale=7,7,7\n\
     part=aniso_sphere:aniso_sphere.glb:brushed_steel:0.82,0.84,0.86\n";
  close_out oc;
  Printf.printf "anisotropy: true lamp + sphere + anisotropy.humanoc written\n"
