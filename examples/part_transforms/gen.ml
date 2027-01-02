(* Per-part transform acceptance example (humanoc, not a
   Bevy copy): ONE hb_geometry unit cuboid GLB, reused by
   four parts whose placement lives entirely in project
   transform= lines (pos/rot/scale), emitted by pipe_writer
   as bob scale()|rot()|move() after load(). No placement is
   baked into the mesh: gen.ml writes only cube.glb.

   hb_cli location mirrors tools/humanoc.ml: $HB_CLI, else
   ../../build/hb_cli relative to this directory (cwd when
   tools/humanoc.ml runs gen.ml). Generated .glb is
   gitignored, regenerated every render. *)

let fail fmt =
  Printf.ksprintf
    (fun msg -> prerr_endline ("part_transforms gen: " ^ msg); exit 1) fmt

let hb_cli () =
  match Sys.getenv_opt "HB_CLI" with
  | Some path when path <> "" -> path
  | _ ->
      let path = "../../build/hb_cli" in
      if Sys.file_exists path then path
      else
        fail "hb_cli not found at %s (build: ocaml tools/build.ml \
              from repo root, or set $HB_CLI)" path

let () =
  let argv =
    [ hb_cli (); "geometry"; "cuboid"; "--out"; "cube.glb";
      "--center"; "0,0,0"; "--rot-deg"; "0" ]
  in
  let command = String.concat " " (List.map Filename.quote argv) in
  Printf.printf "+ %s\n%!" command;
  match Sys.command command with
  | 0 -> print_endline "part_transforms: 1 glb part written"
  | code -> fail "hb_cli geometry cuboid failed (exit %d)" code
