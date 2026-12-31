(* Generator for examples/playcanvas_car:
   PlayCanvas engine demos/car-showcase (MIT,
   playcanvas/engine c76b6ff) semantic copy; task name
   "car". Upstream assets: car-concept.glb (Draco +
   WebP, bob refuses Draco -- probed, docs/
   PLAYCANVAS_EVAL.md) and car-showroom.glb (WebP
   baked emissive, bob loads geometry + emissive).
   True-asset route: the car is the SAME model from its
   original source, Khronos glTF-Sample-Assets
   CarConcept glTF-Binary (uncompressed, CC BY 4.0,
   Eric Chadwick / Darmstadt Graphics Group GmbH),
   fetched pinned size+md5, never committed; the
   showroom is the PlayCanvas asset itself, pinned
   size+md5, never committed. No procedural proxy.
   Default configuration shown: Carmine Candy paint,
   default wheels/calipers/interior, doors/clamshells
   closed, studio + lights on, paint camera shot.
   BLOCKED: configurator UI (2D excluded, user
   2026-12-31), material sweep animation, door/clamshell
   hinge animation, cabin camera flight, idle orbit
   input, env-atlas box-projected IBL (area strip lights
   compensate), volumetric headlight beams (fog would
   haze the room; spot headlights only), iridescence /
   material variants switching (bob takes base variant).
   Run: (cd examples/playcanvas_car && ocaml gen.ml) *)
#load "unix.cma";;

let fail fmt =
  Printf.ksprintf
    (fun msg -> prerr_endline ("playcanvas_car gen: " ^ msg); exit 1)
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

(* Pinned fetch, same discipline as tools/bevy_asset.ml:
   cached file matching size+md5 is kept (offline reruns),
   anything else downloads and must match or fail loud. *)
let fetch url name size md5 =
  if matches name size md5 then
    Printf.printf "playcanvas_car: %s cached (size+md5 ok)\n%!" name
  else begin
    Printf.printf "playcanvas_car: fetching %s\n%!" url;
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
      fail "%s size/md5 mismatch (want %d md5 %s, got %d md5 %s)"
        name size md5 actual_size actual_md5
    end;
    Sys.rename tmp name
  end

(* The project form rejects spaces in part @node names;
   the car's "License Plate" node is renamed in place
   with an equal-length byte patch after the pinned
   md5 verification (geometry/materials untouched,
   deterministic). Already-patched cache is kept. *)
let patch_license_plate file =
  let ic = open_in_bin file in
  let data = really_input_string ic (in_channel_length ic) in
  close_in ic;
  let needle = "License Plate" and repl = "License_Plate" in
  let n = String.length needle and m = String.length data in
  let buf = Buffer.create m in
  let count = ref 0 in
  let rec go i =
    if i + n > m then Buffer.add_string buf (String.sub data i (m - i))
    else if String.sub data i n = needle then begin
      Buffer.add_string buf repl;
      incr count;
      go (i + n)
    end else begin
      Buffer.add_char buf data.[i];
      go (i + 1)
    end
  in
  go 0;
  if !count = 0 then
    Printf.printf "playcanvas_car: %s already patched\n%!" file
  else begin
    let oc = open_out_bin file in
    output_string oc (Buffer.contents buf);
    close_out oc;
    Printf.printf "playcanvas_car: patched %d node names in %s\n%!"
      !count file
  end

let () =
  (* Khronos original, uncompressed (PlayCanvas copy is
     Draco-compressed and bob refuses it, probed). *)
  if Sys.file_exists "CarConcept.glb"
     && (Unix.stat "CarConcept.glb").Unix.st_size = 11778688
     && not (matches "CarConcept.glb" 11778688
               "dee527d30d1989d6e5902e1c883b47b8")
  then
    Printf.printf "playcanvas_car: CarConcept.glb cached (patched)\n%!"
  else
    fetch
      "https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Assets/main/Models/CarConcept/glTF-Binary/CarConcept.glb"
      "CarConcept.glb" 11778688
      "dee527d30d1989d6e5902e1c883b47b8";
  patch_license_plate "CarConcept.glb";
  (* PlayCanvas showroom, as upstream ships it. *)
  fetch
    "https://raw.githubusercontent.com/playcanvas/engine/main/examples/assets/models/car-showroom.glb"
    "car-showroom.glb" 373764
    "86442e10bd196239e180123e993834ab";
  print_endline "playcanvas_car: CarConcept.glb + car-showroom.glb ready"
