(* Bevy examples/transforms/scale.rs semantic copy
   (MIT/Apache upstream): white Cuboid::default() (1x1x1)
   at origin with rotation Quat::from_rotation_y(PI/4);
   Scaling cycles scale_direction X->Y->Z (zxy rotation on
   hitting the floor), scale_speed 2.0, element size
   bounded [1,5] with floor/ceil snaps at the bounds;
   Camera3d (0,10,20) -> origin, DirectionalLight default
   at (3,3,3) -> origin. Bevy y-up -> bob z-up
   (x,y,z)->(x,-z,y): rotY(45 deg) becomes rotZ(+45 deg),
   camera/light in the .humanoc.

   Per-part transform form: the unit cube is hb_geometry's
   cuboid (hb_cli geometry, origin-centred, unrotated); the
   representative mid-cycle pose scale (3,1,1) + rotZ45 is
   NOT baked into the mesh any more -- it is the project
   transform=cube;rot=0,0,45;scale=3,1,1 line, emitted by
   pipe_writer as bob scale()|rot() on the loaded part.
   BLOCKED / approximation (registered, not faked): the
   cycling scale animation still cannot run (transform= is
   a static per-part TRS, no time surface), so the 5 s
   video holds the mid-cycle frame. Directional
   illuminance -> bob sun power 3.

   hb_cli location mirrors tools/humanoc.ml: $HB_CLI, else
   ../../build/hb_cli relative to this directory (cwd when
   tools/humanoc.ml runs gen.ml). Generated .glb is
   gitignored, regenerated every render. *)

let fail fmt =
  Printf.ksprintf
    (fun msg -> prerr_endline ("transforms_scale gen: " ^ msg); exit 1) fmt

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
  | 0 -> print_endline "transforms_scale: 1 glb part written"
  | code -> fail "hb_cli geometry cuboid failed (exit %d)" code
