(* Bevy examples/3d/pcss.rs -> true PalmTree glTF (MIT/Apache
   upstream). Default PalmTree scene, directional soft
   shadows, Gaussian filtering, sky_skybox.ktx2.
   Asset audit B (3d i-p) flip: PalmTree.gltf mesh nodes
   BezierCurve (trunk) / Grid..Grid.006 (7 fronds, parent
   Empty transforms applied by bob load) / Landscape /
   Landscape_plane (StylizedWater texture) are TRUE upstream
   assets (pinned fetch size+md5 via tools/bevy_asset.ml,
   never committed; bevy MIT/Apache, CREDITS no independent
   PalmTree line), preset=gltf, retiring procedural palm +
   sand/water proxy. Derived PalmTree_ascii.gltf: node name
   BezierCurve with U+00E9 renamed ASCII (project form
   rejects non-ASCII @node), geometry/materials untouched,
   derived file never committed.
   Blocked: PCSS shadow-map filtering itself (bob path-traced
   soft penumbra stand-in), skybox ktx2 (background+area),
   alternate contact-hardening scene / point-spot states,
   TAA plumbing, UI excluded.
   Run with cwd = this directory; fetched assets gitignored. *)
#use "../../tools/bevy_asset.ml";;

let header = {|
# Bevy examples/3d/pcss.rs semantic copy (MIT/Apache):
# PalmTree glTF scene, DirectionalLight soft shadows,
# Gaussian filtering, sky_skybox.ktx2 brightness 500.
# TRUE asset (audit B flip): PalmTree.gltf trunk/fronds x7/
# Landscape/Landscape_plane preset=gltf, pinned fetch
# size+md5, never committed; derived PalmTree_ascii.gltf
# renames U+00E9 node to ASCII only. Procedural palm retired.
# Blocked: PCSS shadow-map filtering (bob soft penumbra
# stand-in), skybox ktx2, alternate scene/light states,
# TAA, UI excluded.
# Regenerate: (cd examples/pcss && ocaml gen.ml)
schema=humanoc-project/1
character_id=55
topology=bevy-pcss/1
params_hash=pcss
rig=none
ground=false
camera=-6,4.9,2.6:-1.4,0.3,1.25:45
light=sun:-0.869,-0.095,-0.486:1,0.97,0.9:6.5
light=area:-6,10,12:0,0,1:0.75,0.85,1:350:16,9
background=0.32,0.55,0.85:1.35
exposure=-0.25
asset=PalmTree.bin
asset=StylizedWater.png
part=trunk:PalmTree_ascii.gltf@BezierCurve:gltf:1,1,1
part=frond0:PalmTree_ascii.gltf@Grid:gltf:1,1,1
part=frond1:PalmTree_ascii.gltf@Grid.001:gltf:1,1,1
part=frond2:PalmTree_ascii.gltf@Grid.002:gltf:1,1,1
part=frond3:PalmTree_ascii.gltf@Grid.003:gltf:1,1,1
part=frond4:PalmTree_ascii.gltf@Grid.004:gltf:1,1,1
part=frond5:PalmTree_ascii.gltf@Grid.005:gltf:1,1,1
part=frond6:PalmTree_ascii.gltf@Grid.006:gltf:1,1,1
part=landscape:PalmTree_ascii.gltf@Landscape:gltf:1,1,1
part=water:PalmTree_ascii.gltf@Landscape_plane:gltf:1,1,1
|}

let rename_ascii_node () =
  let ic = open_in_bin "PalmTree.gltf" in
  let s = really_input_string ic (in_channel_length ic) in
  close_in ic;
  let needle = "B\\u00e9zierCurve" in
  let buf = Buffer.create (String.length s) in
  let n = String.length needle and count = ref 0 in
  let i = ref 0 in
  while !i < String.length s do
    if !i + n <= String.length s
       && String.sub s !i n = needle then begin
      Buffer.add_string buf "BezierCurve";
      incr count; i := !i + n
    end else begin
      Buffer.add_char buf s.[!i]; incr i
    end
  done;
  if !count = 0 then failwith "PalmTree.gltf: Bezier node not found";
  let oc = open_out_bin "PalmTree_ascii.gltf" in
  output_string oc (Buffer.contents buf);
  close_out oc;
  Printf.printf "pcss: PalmTree_ascii.gltf derived (%d renames)\n%!" !count

let () =
  Bevy_asset.fetch "assets/models/PalmTree"
    [ ("PalmTree.gltf", 15554, "6f37ec70aed07a98ec6b150043142f1d");
      ("PalmTree.bin", 239512, "149d586c77cd1d376d61364d947a6a25");
      ("StylizedWater.png", 553110,
       "a7eb7d8e69bd614e545dd03a4b22735e") ];
  rename_ascii_node ();
  let oc = open_out "pcss.humanoc" in
  output_string oc (String.sub header 1 (String.length header - 1));
  close_out oc;
  print_endline "pcss: PalmTree true asset ready"
