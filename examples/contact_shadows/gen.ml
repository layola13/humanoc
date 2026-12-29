(* Generator for examples/contact_shadows: Bevy examples/3d/
   contact_shadows.rs semantic copy (MIT/Apache-2.0 bevy).
   Upstream: FlightHelmet glTF on a dark ground circle
   (srgb 0.06), camera (-0.8,0.6,-0.8) -> (0,0.35,0) with
   ContactShadows + TAA + SSAO + Bloom + Hdr + pisa skybox/env
   map + AcesFitted + MotionBlur; three lights (directional /
   point / spot, all shadow_maps + contact_shadows enabled) in a
   container at (-0.8,1.5,1.2) rotating around origin, point
   visible by default (VERY_LARGE_CINEMA_LIGHT * 0.4); feathers
   radio UI toggles contact shadows / shadow maps / rotation /
   light type / ground NotShadowReceiver; drag spins the model.
   Bevy Y-up (x,y,z) -> humanoc Z-up (x,-z,y). The helmet is
   rebuilt procedurally (shell, gold visor, ear cups, oxygen
   mask + hose, neck ring) facing the camera (+y), point-light
   default state frozen at t=0. bob path tracing casts real
   contact shadows of its own; the screen-space pass itself is
   blocked, registered in contact_shadows.humanoc.
   Run: (cd examples/contact_shadows && ocaml gen.ml)
   Parts are GLB (AGENTS.md default) via tools/glb.ml; each part
   is a single connected component (verify rejects multi). *)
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

(* Grid surface: rows of rings, each ring [segs] points from
   [point j i]; wraps in i. Winding chosen for outward normals
   when rows run bottom->top / pole->pole as used below. *)
let grid rows segs point flip =
  let verts = ref [] in
  for j = 0 to rows - 1 do
    for i = 0 to segs - 1 do
      verts := point j i :: !verts
    done
  done;
  let verts = Array.of_list (List.rev !verts) in
  let idx i j = (j * segs) + (i mod segs) in
  let faces = ref [] in
  for j = 0 to rows - 2 do
    for i = 0 to segs - 1 do
      let a = idx i j and b = idx i (j + 1) in
      let c = idx (i + 1) (j + 1) and d = idx (i + 1) j in
      if flip then faces := (a, c, b) :: (a, d, c) :: !faces
      else faces := (a, b, c) :: (a, c, d) :: !faces
    done
  done;
  (verts, List.rev !faces)

(* Ellipsoid centred (cx,cy,cz) with radii (rx,ry,rz); optional
   phi range [phi0,phi1] from +z pole (visor patch) and theta
   range [th0,th1] around z (theta measured from +y toward +x
   when [front] patches are wanted; full turn by default).
   Partial patches are open shells, still one component. *)
let ellipsoid cx cy cz rx ry rz segs rings phi0 phi1 th0 th1 =
  grid (rings + 1) segs
    (fun j i ->
      let phi = phi0 +. ((phi1 -. phi0) *. float_of_int j /. float_of_int rings) in
      let th = th0 +. ((th1 -. th0) *. float_of_int i /. float_of_int (segs - 1)) in
      ( cx +. (rx *. sin phi *. sin th),
        cy +. (ry *. sin phi *. cos th),
        cz +. (rz *. cos phi) ))
    true

let sphere cx cy cz r segs rings =
  ellipsoid cx cy cz r r r segs rings 0. pi 0. (2. *. pi)

(* Lathe (radius,z) profile around Z at (cx,cy), bottom->top. *)
let lathe cx cy profile segs =
  let prof = Array.of_list profile in
  grid (Array.length prof) segs
    (fun j i ->
      let r, z = prof.(j) in
      let th = 2. *. pi *. float_of_int i /. float_of_int segs in
      (cx +. (r *. cos th), cy +. (r *. sin th), z))
    true

(* Cylinder along X between x0..x1 at (cy,cz), capped by
   shrinking rings at both ends. *)
let cylinder_x x0 x1 cy cz r segs =
  let prof = [ (x0, 0.); (x0, r); (x1, r); (x1, 0.) ] in
  let prof = Array.of_list prof in
  grid (Array.length prof) segs
    (fun j i ->
      let x, rr = prof.(j) in
      let th = 2. *. pi *. float_of_int i /. float_of_int segs in
      (x, cy +. (rr *. cos th), cz +. (rr *. sin th)))
    (x1 > x0)

(* Torus arc in the YZ plane (hose dropping from the mask):
   centre (cx,cy,cz), ring radius [big], tube [small], arc
   angles a0..a1 from +y toward +z. *)
let torus_yz cx cy cz big small segs rings a0 a1 =
  grid (rings + 1) segs
    (fun j i ->
      let a = a0 +. ((a1 -. a0) *. float_of_int j /. float_of_int rings) in
      let th = 2. *. pi *. float_of_int i /. float_of_int segs in
      let taper = sin (pi *. float_of_int j /. float_of_int rings) in
      let small = small *. min 1. (taper *. 6.) in
      let ring_y = cy +. (big *. cos a) and ring_z = cz +. (big *. sin a) in
      ( cx +. (small *. cos th),
        ring_y +. (small *. sin th *. cos a),
        ring_z +. (small *. sin th *. sin a) ))
    true

let () =
  let dir = Filename.dirname Sys.argv.(0) in
  let write name (verts, faces) = write_mesh (dir ^ "/" ^ name) verts faces in
  (* dark ground circle (upstream Circle, srgb 0.06) *)
  write "ground.glb"
    (lathe 0. 0. [ (0.0, -0.012); (0.62, -0.012); (0.62, 0.0); (0.0, 0.0) ] 72);
  (* helmet shell: lathe dome with a flared neck skirt *)
  write "shell.glb"
    (lathe 0. 0.
       [ (0.0, 0.02); (0.20, 0.02); (0.235, 0.06); (0.24, 0.14);
         (0.235, 0.24); (0.225, 0.34); (0.20, 0.44); (0.155, 0.52);
         (0.09, 0.575); (0.0, 0.60) ]
       72);
  (* gold visor patch on the camera side (+y), slightly proud
     of the shell ellipsoid it approximates *)
  write "visor.glb"
    (ellipsoid 0. 0.10 0.30 0.19 0.145 0.135 56 36 0. pi 0. (2. *. pi));
  (* ear cups / comms housings *)
  write "cup_l.glb" (cylinder_x (-0.285) (-0.205) 0. 0.30 0.085 40);
  write "cup_r.glb" (cylinder_x 0.205 0.285 0. 0.30 0.085 40);
  (* oxygen mask below the visor + regulator block *)
  write "mask.glb"
    (ellipsoid 0. 0.155 0.155 0.105 0.085 0.095 40 28 0. pi 0. (2. *. pi));
  Glb.write_box (dir ^ "/regulator.glb") (0., 0.225, 0.13) (0.09, 0.05, 0.09) 0.;
  (* corrugated hose arcing down from the mask to the ground *)
  write "hose.glb" (torus_yz 0.10 0.02 0.30 0.24 0.028 20 40 (-1.15) 0.55);
  (* neck ring the shell sits in *)
  write "neck_ring.glb"
    (lathe 0. 0.
       [ (0.16, 0.0); (0.25, 0.0); (0.255, 0.045); (0.22, 0.075);
         (0.17, 0.06); (0.16, 0.02); (0.16, 0.0) ]
       64);
  (* top lamp / camera block + side knobs for contact detail *)
  Glb.write_box (dir ^ "/top_block.glb") (0., 0.02, 0.605) (0.11, 0.09, 0.045) 0.;
  write "knob_l.glb" (sphere (-0.29) 0. 0.30 0.032 24 16);
  write "knob_r.glb" (sphere 0.29 0. 0.30 0.032 24 16);
  (* dark backdrop sphere (pisa skybox approximation, bloom_3d
     shape): encloses the scene so bob's light world does not
     wash out the contact shadows *)
  write "backdrop.glb" (sphere 0. 0. 0.3 14. 48 32);
  let oc = open_out (dir ^ "/contact_shadows.humanoc") in
  output_string oc
    "# Bevy examples/3d/contact_shadows.rs semantic copy\n\
     # (MIT/Apache-2.0 bevy): FlightHelmet glTF on a dark ground\n\
     # circle (srgb 0.06,0.06,0.06), camera bevy (-0.8,0.6,-0.8)\n\
     # -> (0,0.35,0), ContactShadows::default + TAA + SSAO +\n\
     # Bloom + Hdr + pisa skybox/env-map (1000) + AcesFitted +\n\
     # MotionBlur shutter 2.0, GlobalAmbientLight::NONE. Lights:\n\
     # directional/point/spot (shadow_maps + contact_shadows on)\n\
     # in a container at bevy (-0.8,1.5,1.2) rotating 0.002 rad/\n\
     # frame; point visible by default at VERY_LARGE_CINEMA_\n\
     # LIGHT*0.4. Bevy Y-up -> humanoc Z-up (x,-z,y): camera\n\
     # (-0.8,0.8,0.6)->(0,0,0.35), point light (-0.8,-1.2,1.5)\n\
     # frozen at t=0, helmet rebuilt procedurally facing +y\n\
     # (shell, gold visor, ear cups, mask, hose, neck ring).\n\
     # Approximations / blocked (project form = preset+colour,\n\
     # camera at/look/fov, sun/point/area lights, bloom= only):\n\
     # - ContactShadows screen-space pass itself: no project\n\
     #   surface; bob path tracing casts real contact shadows\n\
     #   under the helmet/visor/cups, which is the visible\n\
     #   effect, but Bevy's depth-buffer ray march, its on/off\n\
     #   toggle and per-light contact_shadows_enabled are\n\
     #   blocked, not faked. Shadow maps likewise: bob shadows\n\
     #   are geometric, no shadow-map toggle / NotShadowReceiver\n\
     #   ground switch.\n\
     # - TAA, SSAO, MotionBlur, Hdr, AcesFitted tonemapping:\n\
     #   post-process, blocked; Bloom::default approximated by\n\
     #   bloom=0.15 (bob render(bloom=), own blur/threshold).\n\
     # - pisa skybox + EnvironmentMapLight ktx2: texture/env\n\
     #   blocked; dark backdrop sphere + faint area fill stand\n\
     #   in, ambient=NONE not project-controllable.\n\
     # - FlightHelmet.gltf + its textures: glTF/texture blocked,\n\
     #   geometry/materials approximated (white shell, gold\n\
     #   visor, rubber mask/hose).\n\
     # - feathers radio UI (5 toggles), drag-to-spin picking,\n\
     #   light rotation animation, directional/spot alternate\n\
     #   states: interactive/UI/animation, blocked/excluded;\n\
     #   default point-light state shown. Point power is bob\n\
     #   watts tuned for this scale.\n\
     # Regenerate: (cd examples/contact_shadows && ocaml gen.ml)\n\
     # Run (480p, 5 s video):\n\
     #   ocaml tools/humanoc.ml render --project examples/contact_shadows/contact_shadows.humanoc \\\n\
     #     --out build/examples/contact_shadows --fast --size 854x480 \\\n\
     #     --frames 150 --fps 30 --render contact_shadows.gif\n\
     schema=humanoc-project/1\n\
     character_id=11\n\
     topology=bevy-contact-shadows/1\n\
     params_hash=contact_shadows\n\
     rig=none\n\
     camera=-0.8,0.8,0.6:0,0,0.35:45\n\
     light=point:-0.8,-1.2,1.5:1,0.97,0.92:55:0.03\n\
     light=area:0.9,1.6,1.4:0,0,0.3:0.85,0.9,1:38:1.6,1.0\n\
     bloom=0.15\n\
     part=backdrop:backdrop.glb:matte:0.05,0.055,0.07\n\
     part=ground:ground.glb:matte:0.06,0.06,0.06\n\
     part=shell:shell.glb:ceramic:0.92,0.92,0.90\n\
     part=visor:visor.glb:ceramic:0.88,0.52,0.14\n\
     part=cup_l:cup_l.glb:plastic:0.25,0.26,0.28\n\
     part=cup_r:cup_r.glb:plastic:0.25,0.26,0.28\n\
     part=mask:mask.glb:rubber:0.16,0.17,0.18\n\
     part=regulator:regulator.glb:aluminum:0.55,0.57,0.60\n\
     part=hose:hose.glb:rubber:0.20,0.21,0.22\n\
     part=neck_ring:neck_ring.glb:aluminum:0.45,0.47,0.50\n\
     part=top_block:top_block.glb:plastic:0.30,0.31,0.33\n\
     part=knob_l:knob_l.glb:brass:0.72,0.55,0.28\n\
     part=knob_r:knob_r.glb:brass:0.72,0.55,0.28\n";
  close_out oc;
  Printf.printf "contact_shadows: helmet + contact_shadows.humanoc written\n"
