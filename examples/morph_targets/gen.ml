(* Generator for examples/morph_targets:
   Bevy examples/animation/morph_targets.rs (MIT/Apache
   bevy): MorphStressTest.gltf scene 0, animation 2
   ("TheWave") repeat driving morph-target weights,
   morph names printed on mesh load (Key 1..Key 8);
   ambient 150, DirectionalLight rotated Z 90 deg,
   Camera3d (3,2.1,10.2)->origin.
   2026-12-30 true-asset re-audit: the real
   MorphStressTest.gltf (CC-BY-4.0 by Analytical
   Graphics, Inc; model and textures by Ed Mackey, via
   Khronos glTF Sample Models; credit in
   docs/GLTF_ASSETS.md) is fetched pinned+verified
   (tools/bevy_asset.ml), never committed; buffers and
   textures are embedded data URIs, no sidecars.
   main.rt spawns node "Main" via preset=gltf. Former
   procedural purple sphere proxy removed.
   BLOCKED: bob load() imports no morph targets or
   weights clip (base geometry stands; TheWave weight
   animation and runtime name printing blocked; names
   Key 1..Key 8 registered here from the pinned file).
   Run: (cd examples/morph_targets && ocaml gen.ml) *)
#use "../../tools/bevy_asset.ml";;

let () =
  Bevy_asset.fetch "assets/models/animated"
    [ ("MorphStressTest.gltf", 764797,
       "525ad48eef5b3b95b4c7470c31759818") ];
  print_endline "morph_targets: MorphStressTest.gltf ready (morphs Key 1..Key 8)"
