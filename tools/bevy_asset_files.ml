(* Fetch pinned assets from bevyengine/bevy_asset_files
   (OCaml glue). Some upstream examples download their
   assets from that repo at runtime (PlaneEngine,
   GroundSand005); the 2026-12-30 asset audit C loads the
   real files instead of procedural proxies. Pinned commit,
   size + MD5 verified, never committed; cached matches
   kept for offline repeat runs. No licence file was found
   in that repo root (checked 2026-12-30); registered in
   docs/ASSET_AUDIT.md, not redistributed.
   Usage (cwd = example dir):
     #use "../../tools/bevy_asset_files.ml";;
     Bevy_asset_files.fetch "GroundSand005"
       [ ("GroundSand005_COL_2K.jpg", 5153365, "c127...") ] *)

#load "unix.cma";;

module Bevy_asset_files = struct
  (* bevyengine/bevy_asset_files main, pinned 2026-12-30. *)
  let commit = "086f0304449817e55d93ca25aeaac10554d6b9d5"

  let fail fmt =
    Printf.ksprintf
      (fun msg -> prerr_endline ("bevy_asset_files: " ^ msg); exit 1)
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
           Printf.printf "bevy_asset_files: %s cached (size+md5 ok)\n%!"
             name
         else begin
           let url =
             Printf.sprintf
               "https://raw.githubusercontent.com/bevyengine/bevy_asset_files/%s/%s/%s"
               commit dir name
           in
           Printf.printf "bevy_asset_files: fetching %s\n%!" url;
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
