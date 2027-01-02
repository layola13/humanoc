(* Bevy examples/3d/lightmaps.rs -> true CornellBox glTF
   (MIT/Apache upstream). CornellBox.glb scene, camera bevy
   (-278,273,800) looking -Z, GlobalAmbientLight::NONE,
   lightmaps CornellBox-{Box,Large,Small}.zstd.ktx2
   exposure 250 on large_box/small_box/cornell_box meshes.
   Asset audit B (3d i-p) flip: CornellBox.glb nodes Light /
   large.box / small.box / cornell.box are TRUE upstream
   geometry (pinned fetch size+md5 via tools/bevy_asset.ml,
   never committed), preset=gltf at 0.001 scale (bob light
   size/power limits), retiring rebuilt Cornell + baked
   lightmap PNG proxy. Derived split container: cornell_box
   3 primitives (white/red/green) split into 3 nodes for
   bob first-primitive load; geometry/materials untouched.
   Blocked: .zstd.ktx2 lightmaps + UV1 lightmap slot +
   bicubic (bob area/point lights stand in for baked
   illumination, emitter material emissive), deferred args.
   Run cwd = this directory; fetched assets gitignored. *)
#use "../../tools/bevy_asset.ml";;

let header = {|
# Bevy examples/3d/lightmaps.rs semantic copy (MIT/Apache):
# CornellBox.glb, camera bevy (-278,273,800) looking -Z,
# ambient NONE, ktx2 lightmaps exposure 250.
# TRUE asset (audit B flip): CornellBox.glb Light/large.box/
# small.box/cornell.box preset=gltf scale 0.001, pinned
# fetch size+md5, never committed, derived split container
# for cornell_box 3 primitives; rebuilt proxy retired.
# Blocked: zstd.ktx2 lightmaps/UV1/bicubic (area+point
# stand in for baked light), deferred args.
# Regenerate: (cd examples/lightmaps && ocaml gen.ml)
schema=humanoc-project/1
character_id=19
topology=bevy-lightmaps/1
params_hash=lightmaps
rig=none
ground=false
camera=-0.278,-0.8,0.273:-0.278,0,0.273:45
light=area:-0.278,0.279,0.535:-0.278,0.279,0:1,0.99,0.96:3:0.13,0.105
light=area:-0.278,-0.6,0.4:-0.278,0.28,0.25:1,0.98,0.94:1.2:0.4,0.3
background=0.169,0.173,0.184:1
exposure=-0.25
asset=CornellBox.bin
part=emitter:CornellBox_split.gltf@Light:gltf:1,1,1
transform=emitter;pos=0,0,-0.005;scale=0.001,0.001,0.001
part=large_box:CornellBox_split.gltf@large.box:gltf:1,1,1
transform=large_box;scale=0.001,0.001,0.001
part=small_box:CornellBox_split.gltf@small.box:gltf:1,1,1
transform=small_box;scale=0.001,0.001,0.001
part=cornell_white:CornellBox_split.gltf@cornell_box_0:gltf:1,1,1
transform=cornell_white;scale=0.001,0.001,0.001
part=cornell_red:CornellBox_split.gltf@cornell_box_1:gltf:1,1,1
transform=cornell_red;scale=0.001,0.001,0.001
part=cornell_green:CornellBox_split.gltf@cornell_box_2:gltf:1,1,1
transform=cornell_green;scale=0.001,0.001,0.001
|}

let split_cornell () =
  let ic = open_in_bin "CornellBox.glb" in
  let s = really_input_string ic (in_channel_length ic) in
  close_in ic;
  let u32 i =
    Char.code s.[i] lor (Char.code s.[i + 1] lsl 8)
    lor (Char.code s.[i + 2] lsl 16)
    lor (Char.code s.[i + 3] lsl 24) in
  let json_len = u32 12 in
  let json = String.sub s 20 json_len in
  let bin_off = 20 + json_len + 8 in
  let bin_len = u32 (20 + json_len) in
  let oc = open_out_bin "CornellBox.bin" in
  output_string oc (String.sub s bin_off bin_len);
  close_out oc;
  let find json sub =
    let n = String.length sub in
    let rec go i =
      if i + n > String.length json then
        failwith ("split: not found " ^ sub)
      else if String.sub json i n = sub then i else go (i + 1) in
    go 0 in
  let replace json needle repl =
    let i = find json needle in
    String.sub json 0 i ^ repl
    ^ String.sub json (i + String.length needle)
        (String.length json - i - String.length needle) in
  (* cornell_box mesh: split 3 primitives *)
  let mstart = find json "{\"name\":\"cornell_box\",\"primitives\":[" in
  let pstart = mstart + String.length
      "{\"name\":\"cornell_box\",\"primitives\":[" in
  let pend =
    let sub = "]}]" in
    let n = String.length sub in
    let rec go i =
      if i + n > String.length json then failwith "split: mesh end"
      else if String.sub json i n = sub then i else go (i + 1) in
    go pstart in
  let prims = String.sub json pstart (pend - pstart) in
  let sep = "},{\"attributes\"" in
  let rec split acc from =
    let n = String.length sep in
    let rec go i =
      if i + n > String.length prims then None
      else if String.sub prims i n = sep then Some i
      else go (i + 1) in
    match go from with
    | None -> List.rev (String.sub prims from
                          (String.length prims - from) :: acc)
    | Some i ->
        split (String.sub prims from (i + 1 - from) :: acc) (i + 2) in
  let prim_list = split [] 0 in
  if List.length prim_list <> 3 then
    failwith "split: want 3 primitives";
  let meshes =
    String.concat ","
      (List.mapi
         (fun i p ->
            Printf.sprintf
              "{\"name\":\"cornell_box_%d\",\"primitives\":[%s]}" i p)
         prim_list) in
  let json =
    String.sub json 0 mstart ^ meshes
    ^ String.sub json (pend + 2) (String.length json - pend - 2) in
  let json = replace json "\"nodes\":[0,1,2,3]" "\"nodes\":[0,1,2,3,4,5]" in
  let trans = "\"translation\":[-276.800048828125,274.4000244140625,-279.5999450683594]" in
  let json =
    replace json
      ("{\"mesh\":3,\"name\":\"cornell.box\"," ^ trans ^ "}")
      (String.concat ","
         (List.init 3 (fun i ->
              Printf.sprintf
                "{\"mesh\":%d,\"name\":\"cornell_box_%d\",%s}"
                (3 + i) i trans))) in
  let json =
    replace json "\"buffers\":[{\"byteLength\":"
      "\"buffers\":[{\"uri\":\"CornellBox.bin\",\"byteLength\":" in
  let oc = open_out_bin "CornellBox_split.gltf" in
  output_string oc json;
  close_out oc;
  print_endline "lightmaps: split gltf derived (cornell 3 nodes)"

let () =
  Bevy_asset.fetch "assets/models/CornellBox"
    [ ("CornellBox.glb", 10212, "4fc5d785a6b2902240220c8f3bab5c92") ];
  split_cornell ();
  let oc = open_out "lightmaps.humanoc" in
  output_string oc (String.sub header 1 (String.length header - 1));
  close_out oc;
  print_endline "lightmaps: CornellBox true asset ready"
