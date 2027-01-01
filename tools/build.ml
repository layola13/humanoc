(* Compile the Rattle Bevy framework (hb_cli) and/or bob itself,
   proofs skipped (--unproved, AGENTS.md). Helper language:
   OCaml 4.14.1. OCaml is the direct compiler driver for both:
   no prebuilt hb_cli/bob is assumed by the example chain
   (tools/humanoc.ml example), which calls this script first.

   Usage:
     ocaml tools/build.ml              (* hb_cli -> build/hb_cli *)
     ocaml tools/build.ml <output>     (* hb_cli -> <output>, legacy *)
     ocaml tools/build.ml hb_cli [output]
     ocaml tools/build.ml bob [output] (* bob/ submodule -> build/bob *)
     ocaml tools/build.ml all [hb_cli_output] [bob_output]
   Unknown modes / extra arguments fail loudly.
   Env: RATTLE (default ~/workspace/rattle/rattle),
        RATTLE_SRC (default ~/workspace/rattle-src/rattle).
   The Rattle std is precompiled once into build/rattle-std/
   and called as .rti roots (tools/rattle_std.ml, user rule
   2026-12-31), never recompiled per build. Run from repo
   root, like every other path here. *)
#use "rattle_std.ml";;
let getenv_or k d = try Sys.getenv k with Not_found -> d
let home = getenv_or "HOME" ""
let rattle = getenv_or "RATTLE" (home ^ "/workspace/rattle/rattle")
let src = getenv_or "RATTLE_SRC" (home ^ "/workspace/rattle-src/rattle")
let lib = src ^ "/library"

let fail fmt =
  Printf.ksprintf
    (fun msg -> prerr_endline ("build: " ^ msg); exit 2)
    fmt

(* crate name, root file, deps (hb crates after stdlib).
   Deps must cover every `use hb_*` in the crate: hb_anim grew
   hb_ecs/hb_app uses and hb_render a hb_plugins_bob use in the
   concurrent lines; undeclared deps are a loud rattle error,
   so they are declared here, in the driver, not worked around. *)
let hb_crates = [
  ("hb_ecs", "crates/hb_ecs/src/lib.rt", ["core"; "std"]);
  ("hb_math", "crates/hb_math/src/lib.rt", ["core"; "std"]);
  ("hb_app", "crates/hb_app/src/lib.rt", ["core"; "std"; "hb_ecs"]);
  ("hb_asset", "crates/hb_asset/src/lib.rt", ["core"; "std"]);
  ("hb_anim", "crates/hb_anim/src/lib.rt",
   ["core"; "std"; "hb_math"; "hb_ecs"; "hb_app"]);
  ("hb_domain", "crates/hb_domain/src/lib.rt", ["core"; "std"]);
  ("hb_plugins_eye", "crates/hb_plugins_eye/src/lib.rt", ["core"; "std"; "hb_math"]);
  ("hb_plugins_hair", "crates/hb_plugins_hair/src/lib.rt", ["core"; "std"; "hb_math"]);
  ("hb_plugins_face", "crates/hb_plugins_face/src/lib.rt", ["core"; "std"; "hb_math"]);
  ("hb_plugins_clothing", "crates/hb_plugins_clothing/src/lib.rt", ["core"; "std"; "hb_math"]);
  ("hb_plugins_material", "crates/hb_plugins_material/src/lib.rt", ["core"; "std"; "hb_math"]);
  ("hb_plugins_bob", "crates/hb_plugins_bob/src/lib.rt", ["core"; "std"]);
  ("hb_tools", "crates/hb_tools/src/lib.rt", ["core"; "std"; "hb_domain"]);
  ("hb_scene", "crates/hb_scene/src/lib.rt", ["core"; "std"]);
  (* line 9 render interface: snapshot types local so hb_cli can
     assemble cycle-free; hb_scene feeds extract_transform *)
  ("hb_render", "crates/hb_render/src/lib.rt",
   ["core"; "std"; "hb_ecs"; "hb_app"; "hb_plugins_bob"; "hb_scene"]);
  (* Bevy 3D interface crates (lines 10-15): bob underlying *)
  ("hb_camera", "crates/hb_camera/src/lib.rt", ["core"; "std"]);
  ("hb_light", "crates/hb_light/src/lib.rt", ["core"; "std"]);
  ("hb_mesh", "crates/hb_mesh/src/lib.rt", ["core"; "std"]);
  ("hb_material", "crates/hb_material/src/lib.rt", ["core"; "std"]);
  ("hb_pbr", "crates/hb_pbr/src/lib.rt", ["core"; "std"; "hb_material"]);
  ("hb_core_pipeline", "crates/hb_core_pipeline/src/lib.rt", ["core"; "std"]);
  ("hb_post_process", "crates/hb_post_process/src/lib.rt",
   ["core"; "std"; "hb_core_pipeline"]);
  (* screen-space raymarched volumetric fog for the GPU
     realtime preview backend (GPU_EVAL scheme i); CPU
     reference + params only, no hb deps, no extern (hb_gpu
     extern isolation untouched); bob traced fog stays the
     sole acceptance truth, GPU frames never enter preview *)
  ("hb_volumetric_fog", "crates/hb_volumetric_fog/src/lib.rt",
   ["core"; "std"]);
  ("hb_gltf", "crates/hb_gltf/src/lib.rt", ["core"; "std"]);
  ("hb_image", "crates/hb_image/src/lib.rt", ["core"; "std"]);
  ("hb_color", "crates/hb_color/src/lib.rt", ["core"; "std"]);
  ("hb_shader", "crates/hb_shader/src/lib.rt", ["core"; "std"]);
  ("hb_shape", "crates/hb_shape/src/lib.rt", ["core"; "std"; "hb_math"]);
  ("hb_geometry", "crates/hb_geometry/src/lib.rt",
   ["core"; "std"; "hb_math"; "hb_shape"]);
  ("hb_gizmos", "crates/hb_gizmos/src/lib.rt",
   ["core"; "std"; "hb_math"; "hb_shape"]);
  ("hb_picking", "crates/hb_picking/src/lib.rt",
   ["core"; "std"; "hb_ecs"; "hb_math"; "hb_shape"]);
  ("hb_audio", "crates/hb_audio/src/lib.rt", ["core"; "std"]);
  ("hb_input", "crates/hb_input/src/lib.rt", ["core"; "std"]);
  ("hb_diagnostic", "crates/hb_diagnostic/src/lib.rt", ["core"; "std"]);
  ("hb_log", "crates/hb_log/src/lib.rt", ["core"; "std"]);
  ("hb_tasks", "crates/hb_tasks/src/lib.rt", ["core"; "std"]);
  (* PlayCanvas compat crates (playcanvas branch lines 1-7,
     docs/PC_*.md): organisation/registry surface only, bob
     traced stays sole acceptance; framework alone rides the
     existing hb_ecs/hb_app (no duplicate ECS), the rest are
     dependency-free core/std per their ledgers *)
  ("hb_pc_core", "crates/hb_pc_core/src/lib.rt", ["core"; "std"]);
  (* SPIR-V emitter + GLSL subset lowering core
     (docs/PC_SPIRV.md): registered before hb_pc_graphics,
     whose Shader.compile() lowers through its contract
     door (Shader.ready wiring); spirv itself is core/std
     only, no cycle. Subset lowering only: outside-subset
     GLSL and WGSL stay loud blocked, bob traced sole
     acceptance *)
  ("hb_pc_spirv", "crates/hb_pc_spirv/src/lib.rt", ["core"; "std"]);
  ("hb_pc_graphics", "crates/hb_pc_graphics/src/lib.rt",
   ["core"; "std"; "hb_pc_spirv"]);
  ("hb_pc_material", "crates/hb_pc_material/src/lib.rt", ["core"; "std"]);
  ("hb_pc_renderer", "crates/hb_pc_renderer/src/lib.rt", ["core"; "std"]);
  ("hb_pc_framework", "crates/hb_pc_framework/src/lib.rt",
   ["core"; "std"; "hb_ecs"; "hb_app"]);
  ("hb_pc_asset", "crates/hb_pc_asset/src/lib.rt", ["core"; "std"]);
  ("hb_pc_post", "crates/hb_pc_post/src/lib.rt", ["core"; "std"]);
  ("hb_pc_extras", "crates/hb_pc_extras/src/lib.rt", ["core"; "std"]);
  (* line5 second-half modules (framework/gsplat+input+
     lightmapper, scene/animation/batching/compress/features/
     gsplat/gsplat-unified/immediate/particle-system):
     core/std only, no hb deps; GPU/DOM/Worker execution
     faces loud blocked, bob traced sole acceptance *)
  ("hb_pc_scene_ext", "crates/hb_pc_scene_ext/src/lib.rt",
   ["core"; "std"]);
  (* Eevee compat crates (eevee branch lines 1-8,
     docs/EEVEE_LEDGER.md): semantic surface only,
     GPU pass execution loud blocked, bob traced sole
     acceptance; core/std only except hb_eevee_shader,
     whose own GLSL lit fragment lowers in-crate through
     hb_pc_spirv (strict gate + SwiftShader module load
     via crates/hb_eevee_shader/probe.ml; that is module
     creation for the own fragment, not an Eevee pass) *)
  ("hb_eevee_core", "crates/hb_eevee_core/src/lib.rt", ["core"; "std"]);
  ("hb_eevee_light", "crates/hb_eevee_light/src/lib.rt", ["core"; "std"]);
  ("hb_eevee_probe", "crates/hb_eevee_probe/src/lib.rt", ["core"; "std"]);
  ("hb_eevee_deferred", "crates/hb_eevee_deferred/src/lib.rt", ["core"; "std"]);
  ("hb_eevee_volume", "crates/hb_eevee_volume/src/lib.rt", ["core"; "std"]);
  ("hb_eevee_material", "crates/hb_eevee_material/src/lib.rt", ["core"; "std"]);
  ("hb_eevee_post", "crates/hb_eevee_post/src/lib.rt", ["core"; "std"]);
  ("hb_eevee_shader", "crates/hb_eevee_shader/src/lib.rt",
   ["core"; "std"; "hb_pc_spirv"]);
  ("hb_cli", "crates/hb_cli/src/main.rt",
   ["core"; "std"; "hb_ecs"; "hb_math"; "hb_app"; "hb_asset"; "hb_anim";
    "hb_domain"; "hb_plugins_eye"; "hb_plugins_hair"; "hb_plugins_face";
    "hb_plugins_clothing";
    "hb_plugins_material"; "hb_plugins_bob"; "hb_tools"; "hb_render";
    "hb_camera"; "hb_light"; "hb_mesh"; "hb_material"; "hb_pbr";
    "hb_core_pipeline"; "hb_post_process"; "hb_volumetric_fog";
    "hb_scene"; "hb_gltf";
    "hb_image"; "hb_color"; "hb_shader"; "hb_shape"; "hb_gizmos";
    "hb_picking"; "hb_audio"; "hb_input"; "hb_geometry";
    "hb_diagnostic"; "hb_log"; "hb_tasks";
    "hb_pc_core"; "hb_pc_graphics"; "hb_pc_material";
    "hb_pc_renderer"; "hb_pc_framework"; "hb_pc_asset";
    "hb_pc_post"; "hb_pc_extras"; "hb_pc_scene_ext"; "hb_pc_spirv";
    "hb_eevee_core"; "hb_eevee_light"; "hb_eevee_probe";
    "hb_eevee_deferred"; "hb_eevee_volume"; "hb_eevee_material";
    "hb_eevee_post"; "hb_eevee_shader"]);
]

(* bob is Rattle too (bob/ submodule, read-only): its BUILD.bazel
   declares deps //heap:pool + //kernel + std, root src/main.rt.
   The same graph is spelled here so OCaml compiles bob directly,
   no bazel, no prebuilt slabob binary. Crate name "pool" avoids
   colliding with the stdlib "heap" library crate. *)
let bob_crates = [
  ("pool", "bob/heap/src/lib.rt", ["core"; "access"; "os"]);
  ("kernel", "bob/kernel/src/lib.rt", ["core"; "std"]);
  ("bob", "bob/src/main.rt", ["core"; "std"; "pool"; "kernel"]);
]

(* Precompiled std specs (.rti roots), ensured once. *)
let stdlib_specs = Rattle_std.specs ~rattle ~lib

let spec (name, path, deps) =
  name ^ "=" ^ path ^ (match deps with [] -> "" | _ -> "," ^ String.concat "," deps)

let build crate_name crates out =
  let dir = Filename.dirname out in
  if dir <> "" && dir <> "." then
    ignore (Sys.command ("mkdir -p " ^ Filename.quote dir));
  let args =
    [ rattle; "build"; "--crate-name"; crate_name; "--output"; out;
      "--unproved"; (* dev build, no -O3: O3 miscompiled hb_domain sha256 (odd state
         words truncated, verified 2026-12-29); rattle has no -j flag:
         one serial invocation = low concurrency *)
      "--library-crates"; "core,os,global,access,alloc,heap,std" ]
    @ stdlib_specs @ List.map spec crates
  in
  Printf.printf "+ %s\n%!" (String.concat " " args);
  let code = Sys.command (String.concat " " (List.map Filename.quote args)) in
  if code <> 0 then begin
    prerr_endline
      (Printf.sprintf "build: %s compile failed (exit %d) -> %s"
         crate_name code out);
    exit code
  end;
  Printf.printf "build ok: %s -> %s\n%!" crate_name out

let () =
  let args = List.tl (Array.to_list Sys.argv) in
  match args with
  | [ "std" ] ->
      (* Only ensure the precompiled std cache (CI warm step);
         stdlib_specs above already ran ensure. *)
      Printf.printf "build ok: precompiled std -> %s\n%!"
        (Rattle_std.cache_dir ())
  | [] -> build "hb_cli" hb_crates "build/hb_cli"
  | [ "hb_cli" ] -> build "hb_cli" hb_crates "build/hb_cli"
  | [ "hb_cli"; out ] -> build "hb_cli" hb_crates out
  | [ "bob" ] -> build "bob" bob_crates "build/bob"
  | [ "bob"; out ] -> build "bob" bob_crates out
  | [ "all" ] ->
      build "hb_cli" hb_crates "build/hb_cli";
      build "bob" bob_crates "build/bob"
  | [ "all"; hb_out ] ->
      build "hb_cli" hb_crates hb_out;
      build "bob" bob_crates "build/bob"
  | [ "all"; hb_out; bob_out ] ->
      build "hb_cli" hb_crates hb_out;
      build "bob" bob_crates bob_out
  | [ out ] when not (String.length out > 0 && out.[0] = '-') ->
      (* legacy: ocaml tools/build.ml <output> *)
      build "hb_cli" hb_crates out
  | _ ->
      fail "usage: ocaml tools/build.ml [hb_cli [output] | bob [output] \
            | all [hb_cli_output] [bob_output] | <output>]"
