(* Generator for examples/gltf_custom_gltf_vertex_attribute:
   fetch the real barycentric asset pinned+verified
   (tools/bevy_asset.ml, gitignored) and bake the upstream
   Material2d shader result as 28x28 cells (hb_geometry
   boxes) in front of the real quad: cell colour is the
   exact triangle interpolation of the asset vertex colours
   (red (-1,-1), olive (1,-1)/(-1,1), green (1,1)) at the
   cell centre, linear milliunits; white where
   min barycentric < 0.0425 (shader t at sin(5t)=0).
   Scene/blocked register: .humanoc header.
   Run: (cd examples/gltf_custom_gltf_vertex_attribute && ocaml gen.ml) *)
#use "../../tools/bevy_asset.ml";;
#use "../../tools/hb_geometry.ml";;

let n = 28

(* linear vertex colour as neon mat colour directly:
   sRGB-encoding it double-brightens under neon emission
   (probed 2026-12-30, yellow wash) *)
let srgb c = c

let milli c = int_of_float (srgb c *. 1000.0 +. 0.5)

(* (r,g,b) milliunits for cell (i,j), i=x index, j=z index *)
let cell_colour i j =
  let x = -1.0 +. (float i +. 0.5) *. 2.0 /. float n in
  let z = -1.0 +. (float j +. 0.5) *. 2.0 /. float n in
  let (r, g, min_bary) =
    if x +. z <= 0.0 then
      let w0 = -. (x +. z) /. 2.0 in
      let w1 = (x +. 1.0) /. 2.0 and w2 = (z +. 1.0) /. 2.0 in
      (0.5 +. 0.5 *. w0, 0.5 -. 0.5 *. w0, min w0 (min w1 w2))
    else
      let c = (x +. z) /. 2.0 in
      let b = (x +. 1.0) /. 2.0 -. c in
      let a = 1.0 -. b -. c in
      (0.5 -. 0.5 *. c, 0.5 +. 0.5 *. c, min a (min b c))
  in
  if min_bary < 0.0425 then (1000, 1000, 1000)
  else (milli r, milli g, 0)

let () =
  Bevy_asset.fetch "assets/models/barycentric"
    [ ("barycentric.gltf", 1667, "cd4ed6fa098975b5aa8013bae25da214") ];
  let cell = 2.0 /. float n in
  for j = 0 to n - 1 do
    for i = 0 to n - 1 do
      let x = -1.0 +. (float i +. 0.5) *. cell in
      let z = -1.0 +. (float j +. 0.5) *. cell in
      Hb_geometry.box_scene
        (Printf.sprintf "cell_%d_%d.glb" i j)
        (x, -0.02, z) (cell, 0.04, cell) 0.
    done
  done;
  (* committed .humanoc is the equivalence baseline; rewrite
     it from the same formula so gen/main.rt cannot drift *)
  let oc = open_out "gltf_custom_gltf_vertex_attribute.humanoc" in
  output_string oc "# Bevy examples/gltf/custom_gltf_vertex_attribute.rs\n# semantic copy (MIT/Apache-2.0 bevy): GltfPlugin maps\n# __BARYCENTRIC to a MeshVertexAttribute; Material2d shader\n# (shaders/custom_gltf_2d.wesl) mixes white border\n# (min barycentric < 0.05*(0.85+sin(5t))) over vertex\n# colour on models/barycentric/barycentric.gltf scaled\n# 150x, Camera2d, GlobalAmbientLight white 1/5. Square\n# 2x2, vertex colours red (-1,-1), olive (1,-1)/(-1,1),\n# green (1,1), triangles (0,1,2)/(2,1,3).\n# 2026-12-30 gltf redo: real asset fetched pinned+verified,\n# node box via preset=gltf load(part=). bob has no custom-\n# attribute/vertex-colour/shader surface (probed: load\n# renders flat average colour), so the shader result is\n# baked as 28x28 neon cells in front of the real quad:\n# cell colour = exact triangle interpolation of the asset\n# vertex colours at the cell centre (linear, neon mat), white\n# where min barycentric < 0.0425 (t at sin=0). BLOCKED:\n# custom attribute registration, Material2d shader, border\n# thickness animation, Camera2d (2D excluded; shown as\n# 3D quad facing camera, 300px of 480 height as upstream\n# exposure=-1.5 tonemap compensation for neon cells\n# 150x scale). Licence MIT OR Apache-2.0 (mk_bary_gltf,\n# bevy CREDITS.md).\n# Regenerate: (cd examples/gltf_custom_gltf_vertex_attribute && ocaml gen.ml)\n# Run (480p, 5 s video):\n#   ocaml tools/humanoc.ml render --project examples/gltf_custom_gltf_vertex_attribute/gltf_custom_gltf_vertex_attribute.humanoc \\\n#     --out build/examples/gltf_custom_gltf_vertex_attribute --fast --size 854x480 \\\n#     --frames 150 --fps 30 --render gltf_custom_gltf_vertex_attribute.gif\n";
  let line s = output_string oc (s ^ "\n") in
  List.iter line
    [ "schema=humanoc-project/1";
      "character_id=610";
      "topology=bevy-gltf-custom-gltf-vertex-attribute/1";
      "params_hash=gltf_custom_gltf_vertex_attribute";
      "rig=none";
      "ground=false";
      "camera=0,-3.86,0:0,0,0:45";
      "light=sun:0,1,0:1,1,1:1";
      "background=0.169,0.173,0.184:6";
      "exposure=-1.5";
      "part=quad:barycentric.gltf@box:gltf:1,1,1" ];
  for j = 0 to n - 1 do
    for i = 0 to n - 1 do
      let (r, g, b) = cell_colour i j in
      line
        (Printf.sprintf "part=cell_%d_%d:cell_%d_%d.glb:neon:%.3f,%.3f,%.3f"
           i j i j
           (float r /. 1000.0) (float g /. 1000.0) (float b /. 1000.0))
    done
  done;
  close_out oc;
  print_endline "gltf_custom_gltf_vertex_attribute: asset + cells + humanoc written"
