(* human_skin: thin driver glue for hb_cli solve-human --morph
   --uv --skin-out (line 6 whole-body single skin). A/B presets
   carry macro params + facial skin morphs (nose/lips/jaw/
   eyelids/ears on the skin, AGENTS.md no cut/CSG/parts);
   skin.png is baked by hb_cli and mapped via skin UVs in bob
   mat(texture="skin.png", uv=true). Env overrides:
   HUMANOC_SKIN_A/B (macro), HUMANOC_SKIN_MORPH_A/B (morph),
   merged over presets; out-of-range fails loudly in hb_cli.
   CC0 data read-only: $MPFB_DATA or ~/workspace/refs/mpfb2/
   src/mpfb/data. Generated .glb/.png gitignored. *)
#use "../../tools/hb_geometry.ml";;

let fail fmt =
  Printf.ksprintf (fun msg -> prerr_endline ("human_skin gen: " ^ msg); exit 1) fmt

let getenv_nonempty key =
  match Sys.getenv_opt key with
  | Some value when value <> "" -> Some value
  | _ -> None

let hb_cli () =
  match getenv_nonempty "HB_CLI" with
  | Some path -> path
  | None ->
      let path = "../../build/hb_cli" in
      if Sys.file_exists path then path
      else
        fail "hb_cli not found at %s (build: ocaml tools/build.ml \
              from repo root, or set $HB_CLI)" path

let data_dir () =
  match getenv_nonempty "MPFB_DATA" with
  | Some dir -> dir
  | None ->
      (match getenv_nonempty "HOME" with
       | Some home -> home ^ "/workspace/refs/mpfb2/src/mpfb/data"
       | None -> fail "set $MPFB_DATA to the mpfb2 CC0 data directory")

(* Spawn one hb_cli command, inheriting stdout/stderr so its
   stats and loud errors reach the caller unedited. *)
let run argv =
  let command = String.concat " " (List.map Filename.quote argv) in
  Printf.printf "+ %s\n%!" command;
  match Sys.command command with
  | 0 -> ()
  | code -> fail "hb_cli %s failed (exit %d)" (List.nth argv 1) code

let merge preset env =
  match Sys.getenv_opt env with
  | None -> preset
  | Some override -> preset ^ "," ^ override

let solve_variant hb_cli data label preset env morph morph_env offset_x out skin =
  let base =
    [ hb_cli; "solve-human"; "--data"; data; "--out"; out;
      "--params"; merge preset env; "--morph"; merge morph morph_env;
      "--uv"; "--offset-x"; offset_x; "--label"; label ]
  in
  run (match skin with None -> base | Some s -> base @ [ "--skin-out"; s ])

let () =
  let hb_cli = hb_cli () in
  let data = data_dir () in
  solve_variant hb_cli data "A"
    "gender=0,age=0.5,muscle=0.15,weight=0.1,height=0.42"
    "HUMANOC_SKIN_A"
    "nose/nose-scale-vert-incr=0.8,mouth/mouth-lowerlip-volume-incr=0.7,\
     chin/chin-jaw-drop-incr=0.4,eyes/l-eye-eyefold-up=0.6,\
     eyes/r-eye-eyefold-up=0.6,ears/l-ear-scale-incr=0.5,\
     ears/r-ear-scale-incr=0.5"
    "HUMANOC_SKIN_MORPH_A" "-0.65" "human_a.glb" (Some "skin.png");
  solve_variant hb_cli data "B"
    "gender=1,age=0.5,muscle=0.9,weight=0.9,height=0.62"
    "HUMANOC_SKIN_B"
    "nose/nose-width1-incr=0.9,mouth/mouth-upperlip-volume-incr=0.6,\
     chin/chin-prominent-incr=0.8,eyes/l-eye-bag-incr=0.5,\
     eyes/r-eye-bag-incr=0.5,ears/l-ear-flap-incr=0.7,\
     ears/r-ear-flap-incr=0.7"
    "HUMANOC_SKIN_MORPH_B" "0.65" "human_b.glb" None;
  run
    [ hb_cli; "geometry"; "cuboid"; "--out"; "ground.glb";
      "--params"; "size=6:0.02:6"; "--center"; "0,-0.01,0" ];
  (* Studio detail: plinth disc under each body + shared
     height ruler (post + 0.5/1.0/1.5 m ticks) between them. *)
  Hb_geometry.disc_scene "plinth_a.glb" (-0.65, 0., 0.0015) 0.52 0.003 48;
  Hb_geometry.disc_scene "plinth_b.glb" (0.65, 0., 0.0015) 0.52 0.003 48;
  Hb_geometry.box_scene "ruler_post.glb" (0., 0.4, 0.95)
    (0.025, 0.025, 1.9) 0.;
  List.iter
    (fun (name, z) ->
       Hb_geometry.box_scene (name ^ ".glb") (0.06, 0.4, z)
         (0.14, 0.02, 0.015) 0.)
    [ ("ruler_tick_050", 0.5); ("ruler_tick_100", 1.0);
      ("ruler_tick_150", 1.5) ]
