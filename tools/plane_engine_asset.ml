(* Fetch the pinned upstream PlaneEngine glTF (OCaml glue).
   The pan_orbit_camera examples load
   PlaneEngine/scene.gltf from bevyengine/bevy_asset_files
   over the web; the 2026-12-30 asset audit C found local
   procedural radial-engine stand-ins in their place. The
   real asset is fetched at a pinned commit and verified
   size + MD5, never committed. No licence file was found
   in that repo root or PlaneEngine/ (checked 2026-12-30);
   registered in docs/ASSET_AUDIT.md, not redistributed.
   Cached files that match are kept (offline repeat runs).
   Usage (cwd = example dir):
     #use "../../tools/plane_engine_asset.ml";;
     Plane_engine_asset.fetch () *)

#load "unix.cma";;

module Plane_engine_asset = struct
  (* bevyengine/bevy_asset_files main, pinned 2026-12-30. *)
  let commit = "086f0304449817e55d93ca25aeaac10554d6b9d5"

  let files =
    [ ("scene.gltf", 55428, "c32160c746dbad96a837458e6504c790");
      ("scene.bin", 8414776, "ba3d500ba1f1763490cdbd47f2cf23f5");
      ("textures/AppC7_baseColor.jpeg", 78503,
       "3eef0820048e85a9a42ff1ee6cdeb833") ]

  let fail fmt =
    Printf.ksprintf
      (fun msg -> prerr_endline ("plane_engine_asset: " ^ msg); exit 1)
      fmt

  let md5_hex file =
    let digest = Digest.file file in
    let buf = Buffer.create 32 in
    String.iter
      (fun c -> Printf.bprintf buf "%02x" (Char.code c))
      digest;
    Buffer.contents buf

  let matches file size md5 =
    Sys.file_exists file
    && (Unix.stat file).Unix.st_size = size
    && md5_hex file = md5

  let fetch () =
    (try Unix.mkdir "textures" 0o755 with Unix.Unix_error _ -> ());
    List.iter
      (fun (name, size, md5) ->
         if matches name size md5 then
           Printf.printf "plane_engine_asset: %s cached (size+md5 ok)\n%!"
             name
         else begin
           let url =
             Printf.sprintf
               "https://raw.githubusercontent.com/bevyengine/bevy_asset_files/%s/PlaneEngine/%s"
               commit name
           in
           Printf.printf "plane_engine_asset: fetching %s\n%!" url;
           let tmp = name ^ ".tmp" in
           let code =
             Sys.command
               (Printf.sprintf "curl -fsSL -o %s %s"
                  (Filename.quote tmp) (Filename.quote url))
           in
           if code <> 0 then fail "curl failed (%d) for %s" code url;
           if not (matches tmp size md5) then begin
             let actual_size =
               if Sys.file_exists tmp then (Unix.stat tmp).Unix.st_size
               else -1
             in
             let actual_md5 =
               if Sys.file_exists tmp then md5_hex tmp else "<missing>"
             in
             (try Sys.remove tmp with _ -> ());
             fail "%s size/md5 mismatch (want %d bytes md5 %s, got %d bytes md5 %s)"
               name size md5 actual_size actual_md5
           end;
           Sys.rename tmp name
         end)
      files
end
