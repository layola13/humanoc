(* Bevy examples/showcase/alien_cake_addict.rs (MIT/Apache
   upstream): 14x21 tile board, alien player, birthday cake
   bonus. 2026-12-30 asset audit C true-asset redo: tile /
   alien / cakeBirthday are the real upstream
   models/AlienCake/*.glb (Kenney Space/Food/Tower Defense
   kits, CC0 1.0; licence docs/ASSET_AUDIT.md), fetched
   pinned+verified (tools/bevy_asset.ml), never committed.
   Every primitive loads preset=gltf in main.rt (tile dirt+
   foliage per cell, alien 18 primitives, cake slice..
   slice_29); alien/cake at diagram scale 2.4/2.2 (upstream
   1), board heights deterministic formula in main.rt.
   BLOCKED/excluded: scoreboard/game-over UI text, keyboard
   movement, spawn/eat/score state machine, camera lerp.
   Run: (cd examples/showcase_alien_cake_addict && ocaml gen.ml) *)
#use "../../tools/bevy_asset.ml";;

let () =
  Bevy_asset.fetch "assets/models/AlienCake"
    [ ("tile.glb", 3108, "cfabca47936c53b11aa8a010f40810bb");
      ("alien.glb", 35852, "e00324449b120d683e26663fabd17055");
      ("cakeBirthday.glb", 99476, "1ff295d82f361e4ecb7e66aaae3e3035") ];
  print_endline "showcase_alien_cake_addict: tile/alien/cake true glTF ready"
