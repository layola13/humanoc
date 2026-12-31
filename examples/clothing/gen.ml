(* Clothing wiring: mhclo garment fitting end to end, thin glue.

   All semantics live in hb_cli (Rattle): clothing-fit binds one
   fitted garment to slim body A with mhclo anchors
   (hb_plugins_clothing mhclo.rt + bake.rt, unchanged), then
   clothing-bake re-poses the same anchors onto heavier/muscled
   body B (transfer, not re-fit) and bakes body + garment GLB
   parts for examples/clothing/clothing.humanoc. Both bodies
   stand in one scene wearing the same garment, so the transfer
   is measurable in one frame: hb_cli prints bind-distance
   stats, the round-trip error on A, the signed garment-to-skin
   distance per bake (negative = skin poking through), the hem
   lowest point + ankle-band coverage (bake fails loudly on
   droop-to-foot / coverage hole), and the torso-width widening
   A -> B (--expect-widen fails loudly if the transferred
   garment did not widen).

   This file only locates hb_cli and the CC0 data tree, holds
   the A/B presets and the ease override, and spawns four hb_cli
   commands (clothing-fit, clothing-bake A, clothing-bake B,
   bake-box ground). No mhclo mirror, no GLB reader/writer, no
   macro solving in OCaml. hb_cli location: $HB_CLI, else
   ../../build/hb_cli relative to this directory (cwd when
   tools/humanoc.ml runs gen.ml); a missing/stale binary fails
   loudly, never falls back to a local reimplementation.

   Garment derivation (helper-tights shell morphed with A by
   shared topology, trouser hem clipped above the ankle),
   delete-verts recessing and garment solidification for bob
   Verify, and the registered approximations/blocked surfaces
   (no pattern drafting/seams/cloth simulation, rig=none) are
   documented in crates/hb_cli/src/clothing.rt, the authority
   now that the fit/bake path is wired into hb_cli.

   Data (CC0 only, read-only, never copied into this repo):
   $MPFB_DATA, default ~/workspace/refs/mpfb2/src/mpfb/data.
   GPL code: none read/copied.

   Parameters: A gender=0 age=0.5 muscle=0.15 weight=0.1
   height=0.42; B same except muscle=0.9 weight=0.9 (transfer
   isolates muscle+weight). Ease (stand-off added on apply,
   metres) defaults to 0.004; override HUMANOC_CLOTHING_EASE,
   validated in hb_cli (out-of-range fails loudly there).

   Run (cwd = this directory; tools/humanoc.ml does that on
   every build/render):  ocaml gen.ml
   Generated .glb parts are gitignored (examples/*/*.glb); the
   transient clothing.fit handoff is removed after both bakes. *)

let fail fmt =
  Printf.ksprintf (fun msg -> prerr_endline ("clothing gen: " ^ msg); exit 1) fmt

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

let run argv =
  let command = String.concat " " (List.map Filename.quote argv) in
  Printf.printf "+ %s\n%!" command;
  match Sys.command command with
  | 0 -> ()
  | code -> fail "hb_cli %s failed (exit %d)" (List.nth argv 1) code

let () =
  let hb_cli = hb_cli () in
  let data = data_dir () in
  let ease =
    match getenv_nonempty "HUMANOC_CLOTHING_EASE" with
    | Some value -> value
    | None -> "0.004"
  in
  (* A: bind body (slim). B: transfer target (heavy/muscled).
     Same gender/age/height so the garment delta is
     muscle+weight. *)
  let params_a = "gender=0,age=0.5,muscle=0.15,weight=0.1,height=0.42" in
  let params_b = "gender=0,age=0.5,muscle=0.9,weight=0.9,height=0.42" in
  run
    [ hb_cli; "clothing-fit"; "--data"; data; "--out"; "clothing.fit";
      "--params"; params_a; "--ease"; ease ];
  run
    [ hb_cli; "clothing-bake"; "--data"; data; "--fit"; "clothing.fit";
      "--out"; "body_a.glb"; "--garment-out"; "garment_a.glb";
      "--params"; params_a; "--offset-x"; "-0.65"; "--label"; "A" ];
  run
    [ hb_cli; "clothing-bake"; "--data"; data; "--fit"; "clothing.fit";
      "--out"; "body_b.glb"; "--garment-out"; "garment_b.glb";
      "--params"; params_b; "--offset-x"; "0.65"; "--label"; "B";
      "--expect-widen" ];
  (try Sys.remove "clothing.fit" with Sys_error _ -> ());
  run
    [ hb_cli; "bake-box"; "--out"; "ground.glb"; "--center"; "0,0,-0.01";
      "--box-size"; "40,40,0.02" ]
