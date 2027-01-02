(* Bevy examples/3d/solari.rs -> true pica_pica assets
   (MIT/Apache upstream bevy; attribution retained).
   Semantics copied (default scene, no --many-lights):
   pica_pica mini_diorama_01.glb at scale 10 + robot_01.glb
   at scale 2, bevy (-2,0.05,-2.1) rotY PI/2, patrolling a
   rectangle; DirectionalLight FULL_DAYLIGHT with shadow
   maps OFF (Solari replaces them); camera bevy
   (0.219,2.576,6.972) looking into the diorama, black
   clear colour; robot "Lights" material emissive
   srgb(0.941,0.714,0.043) x 1e6 (on by default).

   2026-12-31 asset audit B (3d q-z): the real remote
   assets are fetched from bevyengine/bevy_asset_files at
   the exact commit upstream solari.rs pins
   (2a5950295a8b6d9d051d59c0df69e87abcda58c3), size+MD5
   verified, never committed, replacing the procedural
   diorama/robot rebuild. Licence: no licence file found
   in bevy_asset_files (docs/ASSET_AUDIT.md C-line check);
   registered unverified, not redistributed, local render
   fetch only. All 170 diorama mesh nodes + 20 robot mesh
   nodes spawn preset=gltf in main.rt (own materials/
   textures, ancestor transforms applied by bob load).
   The diorama has 24 duplicate mesh-node names; bob
   load(part=<name>) cannot address the later copies, so
   gen.ml writes a derived mini_diorama_01_unique.glb
   whose node names are made unique (__2/__3 suffixes in
   the JSON chunk only; geometry/materials/binary chunk
   byte-identical, palette-recode precedent). The derived
   file is gitignored like every fetched asset.
   Bevy y-up -> bob z-up: (x,y,z)->(x,-z,y): robot scene
   (-2,2.1,0.05), camera (0.219,-6.972,2.576) upstream,
   calibrated framing in main.rt. Run with cwd = this
   directory: (cd examples/solari && ocaml gen.ml) *)
#load "unix.cma";;

let fail fmt =
  Printf.ksprintf (fun m -> prerr_endline ("solari gen: " ^ m); exit 1) fmt

let md5_hex file =
  let d = Digest.file file in
  let buf = Buffer.create 32 in
  String.iter (fun c -> Printf.bprintf buf "%02x" (Char.code c)) d;
  Buffer.contents buf

let matches file size md5 =
  Sys.file_exists file
  && (Unix.stat file).Unix.st_size = size
  && md5_hex file = md5

(* Pinned fetch from bevy_asset_files at the commit
   upstream solari.rs itself references. *)
let fetch name size md5 =
  if matches name size md5 then
    Printf.printf "solari gen: %s cached (size+md5 ok)\n%!" name
  else begin
    let url =
      "https://raw.githubusercontent.com/bevyengine/bevy_asset_files/"
      ^ "2a5950295a8b6d9d051d59c0df69e87abcda58c3/pica_pica/" ^ name in
    Printf.printf "solari gen: fetching %s\n%!" url;
    let tmp = name ^ ".tmp" in
    let code =
      Sys.command (Printf.sprintf "curl -fsSL -o %s %s"
                     (Filename.quote tmp) (Filename.quote url)) in
    if code <> 0 then fail "curl failed (%d) for %s" code url;
    if not (matches tmp size md5) then begin
      (try Sys.remove tmp with _ -> ());
      fail "%s size/md5 mismatch (want %d %s)" name size md5
    end;
    Sys.rename tmp name
  end

let read_all file =
  let ic = open_in_bin file in
  let s = really_input_string ic (in_channel_length ic) in
  close_in ic; s

let le32 s i =
  Char.code s.[i] lor (Char.code s.[i + 1] lsl 8)
  lor (Char.code s.[i + 2] lsl 16) lor (Char.code s.[i + 3] lsl 24)

let put_le32 buf n =
  for i = 0 to 3 do
    Buffer.add_char buf (Char.chr ((n lsr (8 * i)) land 0xFF))
  done

let find_sub s sub start =
  let rec go i =
    if i + String.length sub > String.length s then
      fail "substring %S not found" sub
    else if String.sub s i (String.length sub) = sub then i
    else go (i + 1) in
  go start

(* Make node names unique inside the JSON "nodes" array:
   later duplicates get __2/__3 suffixes. Nothing else in
   the JSON changes. *)
let uniquify_nodes json =
  let nodes_at = find_sub json "\"nodes\":[" 0 in
  let scenes_at = find_sub json "\"scenes\"" nodes_at in
  let seen = Hashtbl.create 512 in
  let buf = Buffer.create (String.length json + 512) in
  Buffer.add_substring buf json 0 nodes_at;
  let key = "\"name\":\"" in
  let rec scan i =
    if i >= scenes_at then i
    else if i + String.length key <= scenes_at
            && String.sub json i (String.length key) = key then begin
      let name_start = i + String.length key in
      let name_end = String.index_from json name_start '"' in
      let name = String.sub json name_start (name_end - name_start) in
      let count = try Hashtbl.find seen name with Not_found -> 0 in
      Hashtbl.replace seen name (count + 1);
      Buffer.add_string buf key;
      Buffer.add_string buf name;
      if count > 0 then
        Buffer.add_string buf (Printf.sprintf "__%d" (count + 1));
      scan name_end
    end else begin
      Buffer.add_char buf json.[i];
      scan (i + 1)
    end in
  let rest = scan nodes_at in
  Buffer.add_substring buf json rest (String.length json - rest);
  Buffer.contents buf

let write_unique_glb src dst =
  let s = read_all src in
  if String.length s < 20 || String.sub s 0 4 <> "glTF" then
    fail "%s is not a GLB" src;
  let json_len = le32 s 12 in
  if String.sub s 16 4 <> "JSON" then fail "%s: first chunk not JSON" src;
  let json = String.sub s 20 json_len in
  let json' = uniquify_nodes json in
  let pad = (4 - String.length json' mod 4) mod 4 in
  let json'' = json' ^ String.make pad ' ' in
  let rest_at = 20 + json_len in
  let total = 12 + 8 + String.length json''
              + (String.length s - rest_at) in
  let buf = Buffer.create total in
  Buffer.add_string buf "glTF";
  put_le32 buf 2;
  put_le32 buf total;
  put_le32 buf (String.length json'');
  Buffer.add_string buf "JSON";
  Buffer.add_string buf json'';
  Buffer.add_substring buf s rest_at (String.length s - rest_at);
  let oc = open_out_bin dst in
  Buffer.output_buffer oc buf;
  close_out oc

let () =
  fetch "mini_diorama_01.glb" 5337268 "c76b954c9df6617a349f2636cd5f208a";
  fetch "robot_01.glb" 2666400 "3e5ea20a5ed0cfe3a33eab007c920b52";
  write_unique_glb "mini_diorama_01.glb" "mini_diorama_01_unique.glb";
  print_endline
    "solari: true pica_pica assets ready (diorama node names uniquified)"
