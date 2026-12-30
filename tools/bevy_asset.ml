(* Fetch pinned upstream Bevy example assets (OCaml glue).
   The 2026-12-30 GLB audit found examples substituting
   procedural proxies for external glTF assets that were never
   vendored; the fix is to load the real asset. Assets are not
   committed (generated/fetched artifacts stay out of the repo,
   AGENTS.md): gen.ml downloads them at a pinned bevy commit
   and verifies size + MD5 before bob ever sees them, so a
   changed or truncated download fails loudly instead of
   rendering a different model. Cached files that already
   match are kept, so repeat runs are offline.

   Usage from an example gen.ml (cwd = example dir):
     #use "../../tools/bevy_asset.ml";;
     Bevy_asset.fetch "assets/models/FlightHelmet"
       [ ("FlightHelmet.gltf", 18511, "4c28..."); ... ] *)

#load "unix.cma";;

module Bevy_asset = struct
  (* bevyengine/bevy main, pinned 2026-12-30. *)
  let commit = "dcba42879860faf8513a4b53c1cc2b8b04567c04"

  let fail fmt =
    Printf.ksprintf
      (fun msg -> prerr_endline ("bevy_asset: " ^ msg); exit 1)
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

  let fetch dir files =
    List.iter
      (fun (name, size, md5) ->
         if matches name size md5 then
           Printf.printf "bevy_asset: %s cached (size+md5 ok)\n%!" name
         else begin
           let url =
             Printf.sprintf
               "https://raw.githubusercontent.com/bevyengine/bevy/%s/%s/%s"
               commit dir name
           in
           Printf.printf "bevy_asset: fetching %s\n%!" url;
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
