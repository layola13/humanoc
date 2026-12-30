(* Build hb_cli with the Rattle compiler, proofs skipped (--unproved).
   Helper language: OCaml 4.14.1 (AGENTS.md). Usage:
     ocaml tools/build.ml [output]
   Env: RATTLE (default ~/workspace/rattle/rattle),
        RATTLE_SRC (default ~/workspace/rattle-src/rattle). *)
let getenv_or k d = try Sys.getenv k with Not_found -> d
let home = getenv_or "HOME" ""
let rattle = getenv_or "RATTLE" (home ^ "/workspace/rattle/rattle")
let src = getenv_or "RATTLE_SRC" (home ^ "/workspace/rattle-src/rattle")
let lib = src ^ "/library"
let out = if Array.length Sys.argv > 1 then Sys.argv.(1) else "build/hb_cli"
(* crate name, root file, deps (hb crates after stdlib) *)
let crates = [
  ("hb_ecs", "crates/hb_ecs/src/lib.rt", ["core"; "std"]);
  ("hb_math", "crates/hb_math/src/lib.rt", ["core"; "std"]);
  ("hb_app", "crates/hb_app/src/lib.rt", ["core"; "std"; "hb_ecs"]);
  ("hb_asset", "crates/hb_asset/src/lib.rt", ["core"; "std"]);
  ("hb_anim", "crates/hb_anim/src/lib.rt", ["core"; "std"; "hb_math"]);
  ("hb_domain", "crates/hb_domain/src/lib.rt", ["core"; "std"]);
  ("hb_plugins_eye", "crates/hb_plugins_eye/src/lib.rt", ["core"; "std"; "hb_math"]);
  ("hb_plugins_hair", "crates/hb_plugins_hair/src/lib.rt", ["core"; "std"; "hb_math"]);
  ("hb_plugins_face", "crates/hb_plugins_face/src/lib.rt", ["core"; "std"; "hb_math"]);
  ("hb_plugins_clothing", "crates/hb_plugins_clothing/src/lib.rt", ["core"; "std"; "hb_math"]);
  ("hb_plugins_material", "crates/hb_plugins_material/src/lib.rt", ["core"; "std"; "hb_math"]);
  ("hb_plugins_bob", "crates/hb_plugins_bob/src/lib.rt", ["core"; "std"]);
  ("hb_tools", "crates/hb_tools/src/lib.rt", ["core"; "std"; "hb_domain"]);
  (* line 9 render interface: core+std only, snapshot types local so
     hb_cli can assemble hb_app/hb_plugins_bob/hb_render cycle-free *)
  ("hb_render", "crates/hb_render/src/lib.rt",
   ["core"; "std"; "hb_ecs"; "hb_app"]);
  (* Bevy 3D interface crates (lines 10-15): bob underlying *)
  ("hb_camera", "crates/hb_camera/src/lib.rt", ["core"; "std"]);
  ("hb_light", "crates/hb_light/src/lib.rt", ["core"; "std"]);
  ("hb_mesh", "crates/hb_mesh/src/lib.rt", ["core"; "std"]);
  ("hb_material", "crates/hb_material/src/lib.rt", ["core"; "std"]);
  ("hb_pbr", "crates/hb_pbr/src/lib.rt", ["core"; "std"; "hb_material"]);
  ("hb_core_pipeline", "crates/hb_core_pipeline/src/lib.rt", ["core"; "std"]);
  ("hb_post_process", "crates/hb_post_process/src/lib.rt",
   ["core"; "std"; "hb_core_pipeline"]);
  ("hb_scene", "crates/hb_scene/src/lib.rt", ["core"; "std"]);
  ("hb_gltf", "crates/hb_gltf/src/lib.rt", ["core"; "std"]);
  ("hb_image", "crates/hb_image/src/lib.rt", ["core"; "std"]);
  ("hb_color", "crates/hb_color/src/lib.rt", ["core"; "std"]);
  ("hb_shader", "crates/hb_shader/src/lib.rt", ["core"; "std"]);
  ("hb_shape", "crates/hb_shape/src/lib.rt", ["core"; "std"; "hb_math"]);
  ("hb_gizmos", "crates/hb_gizmos/src/lib.rt",
   ["core"; "std"; "hb_math"; "hb_shape"]);
  ("hb_picking", "crates/hb_picking/src/lib.rt",
   ["core"; "std"; "hb_ecs"; "hb_math"; "hb_shape"]);
  ("hb_audio", "crates/hb_audio/src/lib.rt", ["core"; "std"]);
  ("hb_input", "crates/hb_input/src/lib.rt", ["core"; "std"]);
  ("hb_cli", "crates/hb_cli/src/main.rt",
   ["core"; "std"; "hb_ecs"; "hb_math"; "hb_app"; "hb_asset"; "hb_anim";
    "hb_domain"; "hb_plugins_eye"; "hb_plugins_hair"; "hb_plugins_face";
    "hb_plugins_clothing";
    "hb_plugins_material"; "hb_plugins_bob"; "hb_tools"; "hb_render";
    "hb_camera"; "hb_light"; "hb_mesh"; "hb_material"; "hb_pbr";
    "hb_core_pipeline"; "hb_post_process"; "hb_scene"; "hb_gltf";
    "hb_image"; "hb_color"; "hb_shader"; "hb_shape"; "hb_gizmos";
    "hb_picking"; "hb_audio"; "hb_input"]);
]
let spec (name, path, deps) =
  name ^ "=" ^ path ^ (match deps with [] -> "" | _ -> "," ^ String.concat "," deps)
let () =
  ignore (Sys.command "mkdir -p build");
  let args =
    [ rattle; "build"; "--crate-name"; "hb_cli"; "--output"; out;
      "--unproved"; (* dev build, no -O3: O3 miscompiled hb_domain sha256 (odd state
         words truncated, verified 2026-12-29); rattle has no -j flag:
         one serial invocation = low concurrency *)
      "--library-crates"; "core,os,global,access,alloc,heap,std";
      "core=" ^ lib ^ "/core/src/lib.rt";
      "os=" ^ lib ^ "/os/src/lib.rt,core";
      "global=" ^ lib ^ "/global/src/lib.rt,core";
      "access=" ^ lib ^ "/access/src/lib.rt,core,os";
      "alloc=" ^ lib ^ "/alloc/src/lib.rt,core,global";
      "heap=" ^ lib ^ "/heap/src/lib.rt,core,access,os";
      "std=" ^ lib ^ "/std/src/lib.rt,core,access,alloc,global,heap,os" ]
    @ List.map spec crates
  in
  Printf.printf "+ %s\n%!" (String.concat " " args);
  exit (Sys.command (String.concat " " (List.map Filename.quote args)))
