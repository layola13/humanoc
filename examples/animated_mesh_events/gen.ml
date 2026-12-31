(* Generator for examples/animated_mesh_events:
   Bevy examples/animation/animated_mesh_events.rs
   (MIT/Apache bevy): Fox.glb run clip (animation 2)
   with Step events on each foot target (0/0.125/0.5/
   0.625 s) spawning 14 white particles per step; green
   plane, camera (100,100,150)->(0,20,0) cm, ambient
   2000, directional 10000 lux.
   2026-12-30 true-asset re-audit: the real Fox.glb (Fox model PixelMannen CC0-1.0; rigging/animation tomkranis
   CC-BY-4.0; glTF conversion AsoboStudio and scurest
   CC-BY-4.0; credit in docs/GLTF_ASSETS.md)
   is fetched pinned+verified (tools/bevy_asset.ml, same
   pin as gltf_gltf_extension_blend_graph), never
   committed; main.rt spawns node "fox" via preset=gltf.
   The former procedural ellipsoid proxy fox and its
   authored clip are removed, not kept as a stand-in.
   Ground is a generated GLB (hb_geometry).
   BLOCKED: bob load() imports no skin/clip (bind pose
   stands; upstream clips blocked, never claimed
   imported).
   Run: (cd examples/animated_mesh_events && ocaml gen.ml) *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/bevy_asset.ml";;

(* Detail-pool batch A (2026-12-31): upstream Step event spawns
   14 white particles (Sphere r=10cm x size 0.2..1.0, WHITE) at
   the foot. Frozen representative burst at the front paws in
   scene units (fox scaled 0.01): deterministic cluster. *)
let puffs =
  [ (-0.30, -0.10, 0.05, 0.045); (-0.22, 0.08, 0.09, 0.03);
    (-0.36, 0.05, 0.03, 0.045); (-0.18, -0.16, 0.04, 0.035);
    (-0.26, -0.02, 0.13, 0.025); (-0.40, -0.14, 0.08, 0.03);
    (-0.14, 0.02, 0.06, 0.04); (-0.33, 0.16, 0.05, 0.028);
    (0.28, -0.12, 0.04, 0.04); (0.36, 0.04, 0.08, 0.03);
    (0.22, 0.10, 0.03, 0.042); (0.32, -0.04, 0.12, 0.025);
    (0.18, -0.18, 0.06, 0.032); (0.42, -0.16, 0.05, 0.045) ]

let () =
  Hb_geometry.box_scene "ground.glb" (0., 0., -0.025) (400., 400., 0.05) 0.;
  List.iteri
    (fun i (x, y, z, r) ->
      Hb_geometry.sphere_scene
        (Printf.sprintf "puff_%d.glb" (i + 1)) (x, y, z) r 18 12)
    puffs;
  Bevy_asset.fetch "assets/models/animated"
    [ ("Fox.glb", 162852, "bb9a8a062c578f4e7531a979ab7d922d") ];
  print_endline "animated_mesh_events: ground.glb + Fox.glb ready"
