(* Generator for examples/occlusion_culling: Bevy
   examples/3d/occlusion_culling.rs semantic copy
   (MIT/Apache-2.0 bevy). Upstream: a 2x2x2 white cube
   (branding/icon.png texture) at the origin spinning
   chaotically, occluding small 0.1 SILVER cubes placed
   at every vertex of an ico(5) sphere of radius 3
   (10242 cubes) whose parent rotates about Y; camera
   (0,0,9)->origin with DepthPrepass + OcclusionCulling;
   directional light; GPU indirect-parameter readback
   shows "X/Y meshes rendered"; radio UI toggles culling.
   Bevy Y-up (x,y,z) -> humanoc Z-up (x,-z,y).
   PIPELINE BLOCKED, not faked: bob has no GPU occlusion
   culling, depth prepass, indirect draws or readback,
   so no culled count and no ON/OFF toggle; every part
   is submitted and rear cubes are hidden only by
   ordinary depth/visibility in the path tracer, which
   is the same final image culling is meant to preserve.
   The ico(5) 10242 cubes are one merged GLB part
   declaring components=small_cubes:10242 (line6
   declared-components channel: Verify pieces == 10242
   exactly, watertight still fail-close; one part per
   cube hit the local disk quota at 4729 GLB files);
   icon.png TRUE texture (pinned fetch size+md5
   via tools/bevy_asset.ml, never committed, MIT/Apache
   bevy branding; audit B i-p flip); spin
   animation + status text + radio UI blocked/excluded,
   t=0 snapshot (large cube axis-aligned); dark backdrop
   sphere approximates the default clear colour.
   Run: (cd examples/occlusion_culling && ocaml gen.ml)
   Parts are GLB via hb_geometry primitives via tools/hb_geometry.ml (hb_cli geometry) (AGENTS.md default). *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/bevy_asset.ml";;

(* ico-sphere vertices (Bevy Sphere::ico), subdiv 2: placement
   math for the small cubes; meshes are hb_geometry cuboid /
   sphere-uv via the glue. *)
let ico_verts radius =
  let t = (1. +. sqrt 5.) /. 2. in
  let norm (x, y, z) =
    let l = sqrt (x *. x +. y *. y +. z *. z) in
    (x /. l, y /. l, z /. l) in
  let cap = ref 16384 in
  let verts = ref (Array.make !cap (0., 0., 0.)) in
  let nverts = ref 0 in
  let push_vert p =
    if !nverts >= !cap then begin
      let bigger = Array.make (!cap * 2) (0., 0., 0.) in
      Array.blit !verts 0 bigger 0 !nverts;
      verts := bigger; cap := !cap * 2
    end;
    (!verts).(!nverts) <- p;
    incr nverts;
    !nverts - 1 in
  List.iter
    (fun p -> ignore (push_vert (norm p)))
    [ (-1., t, 0.); (1., t, 0.); (-1., -.t, 0.); (1., -.t, 0.);
      (0., -1., t); (0., 1., t); (0., -1., -.t); (0., 1., -.t);
      (t, 0., -1.); (t, 0., 1.); (-.t, 0., -1.); (-.t, 0., 1.) ];
  let faces = ref
    [ (0, 11, 5); (0, 5, 1); (0, 1, 7); (0, 7, 10); (0, 10, 11);
      (1, 5, 9); (5, 11, 4); (11, 10, 2); (10, 7, 6); (7, 1, 8);
      (3, 9, 4); (3, 4, 2); (3, 2, 6); (3, 6, 8); (3, 8, 9);
      (4, 9, 5); (2, 4, 11); (6, 2, 10); (8, 6, 7); (9, 8, 1) ] in
  for _ = 1 to 5 do
    let cache = Hashtbl.create 1024 in
    let mid a b =
      let key = if a < b then (a, b) else (b, a) in
      match Hashtbl.find_opt cache key with
      | Some i -> i
      | None ->
          let (ax, ay, az) = (!verts).(a) and (bx, by, bz) = (!verts).(b) in
          let p = norm ((ax +. bx) /. 2., (ay +. by) /. 2., (az +. bz) /. 2.) in
          let i = push_vert p in
          Hashtbl.add cache key i;
          i in
    faces := List.concat_map (fun (a, b, c) ->
      let ab = mid a b and bc = mid b c and ca = mid c a in
      [ (a, ab, ca); (b, bc, ab); (c, ca, bc); (ab, bc, ca) ]) !faces
  done;
  Array.init !nverts
    (fun i ->
       let (x, y, z) = (!verts).(i) in
       (radius *. x, radius *. y, radius *. z))

let header = {|
# Bevy examples/3d/occlusion_culling.rs semantic copy
# (MIT/Apache-2.0 bevy): 2x2x2 white cube (icon.png
# texture) at origin spinning, small 0.1 SILVER cubes at
# ico(5) sphere r=3 vertices (10242) rotating about Y,
# camera bevy (0,0,9)->origin fov 45 + DepthPrepass +
# OcclusionCulling, directional light, GPU readback
# "X/Y meshes rendered", radio ON/OFF toggle.
# Bevy Y-up -> humanoc Z-up (x,-z,y); gen.ml bakes parts.
# PIPELINE BLOCKED: bob has no GPU occlusion culling,
# depth prepass, indirect draws or readback -- no culled
# count, no toggle; all parts submitted, rear cubes
# hidden by ordinary visibility, the same final image
# culling preserves. Not a claim of culling execution.
# Approximations: icon.png TRUE texture
# (pinned fetch size+md5, never committed); spin + status text + UI blocked/excluded,
# t=0 snapshot; backdrop sphere ~ default clear colour.
# - Detail pass line4 2026-12-31 (batch D): small cubes
#   SILVER-grey 0.85 plastic (upstream SILVER base colour,
#   metallic 0 default; steel preset probed near-black
#   without env and reverted). Present: true ico(5) 10242
#   cubes r=3, icon-textured large cube (hidden behind
#   the dense shell as upstream), camera/sun upstream.
#   Missing/blocked: GPU occlusion culling/readback,
#   spin, toggle UI.
# - Line6 2026-12-31 declared-components governance: the
#   10242 cubes are ONE merged GLB part declaring
#   components=small_cubes:10242; Verify requires bob
#   pieces == 10242 exactly (watertight/volume still
#   fail-close), instead of pieces!=1 fail or 10242
#   one-cube part files (local disk quota at 4729 GLBs).
# - Line7 2026-12-31 recheck: declared-components
#   channel (line6 a7134e8) re-verified -- Extract
#   equivalence ok (16 semantic lines), bob 854x480
#   --fast 2f/10f verify ok (small_cubes pieces=10242
#   exact, watertight, faces 122904), hb_cli selftest
#   ok; 10f wall 42-44s local incl. fixed overhead,
#   so 150f sits well under the 1800s single-example
#   Action timeout and needs no render-registry
#   change. 150f turn-ok still pending a complete
#   Action run containing a7134e8, not pre-counted.
# Regenerate: (cd examples/occlusion_culling && ocaml gen.ml)
# Run (480p, 5 s video):
#   ocaml tools/humanoc.ml render --project examples/occlusion_culling/occlusion_culling.humanoc \
#     --out build/examples/occlusion_culling --fast --size 854x480 \
#     --frames 150 --fps 30 --render occlusion_culling.gif
schema=humanoc-project/1
character_id=18
topology=bevy-occlusion-culling/1
params_hash=occlusion_culling
rig=none
ground=false
camera=0,-9,0:0,0,0:45
light=sun:-0.4,0.3,-0.85:1,1,1:5
light=area:0,-8,4:0,0,0:1,0.98,0.95:220:10,6
background=0.169,0.173,0.184:1.7
exposure=-0.1
|}


let () =
  let dir = Filename.dirname Sys.argv.(0) in
  let parts = ref [] in
  let emit name preset colour write =
    write (dir ^ "/" ^ name ^ ".glb");
    parts := Printf.sprintf "part=%s:%s.glb:%s:%s\n" name name preset colour
             :: !parts
  in
  Bevy_asset.fetch "assets/branding"
    [ ("icon.png", 15860, "45810e521ac1eee4c0c09b1d40cb7ecd") ];
  emit "large_cube" "plastic" "1,1,1" (fun path ->
    Hb_geometry.box_scene path (0., 0., 0.) (2., 2., 2.) 0.);
  (* line3 redo 2026-12-31: true ico(5) density -- all
     10242 small 0.1 cubes merged into ONE GLB part
     (Glb.write), instead of ico(2)=162 one-part-per-cube.
     Scene frame (x,-z,y) from bevy ico vertices. *)
  let vs = ico_verts 3. in
  if Array.length vs <> 10242 then
    failwith "occlusion ico(5) vertex count";
  emit "small_cubes" "plastic" "0.85,0.85,0.85" (fun path ->
    let h = 0.05 in
    let faces =
      [ ((1., 0., 0.), [ (1., -1., -1.); (1., 1., -1.);
                          (1., 1., 1.); (1., -1., 1.) ]);
        ((-1., 0., 0.), [ (-1., -1., 1.); (-1., 1., 1.);
                           (-1., 1., -1.); (-1., -1., -1.) ]);
        ((0., 1., 0.), [ (-1., 1., -1.); (-1., 1., 1.);
                          (1., 1., 1.); (1., 1., -1.) ]);
        ((0., -1., 0.), [ (-1., -1., 1.); (-1., -1., -1.);
                           (1., -1., -1.); (1., -1., 1.) ]);
        ((0., 0., 1.), [ (-1., -1., 1.); (1., -1., 1.);
                          (1., 1., 1.); (-1., 1., 1.) ]);
        ((0., 0., -1.), [ (1., -1., -1.); (-1., -1., -1.);
                           (-1., 1., -1.); (1., 1., -1.) ]) ] in
    (* Array/Buffer GLB writer (tools/glb.ml List.map stacks
       at 245k vertices); same container layout, scene
       (x,y,z) -> glTF (x,z,-y). *)
    let nc = Array.length vs in
    let nv = nc * 24 and ni = nc * 36 in
    let bin = Buffer.create (nv * 24 + ni * 4) in
    let add_f32 v =
      let bits = Int32.bits_of_float v in
      for i = 0 to 3 do
        Buffer.add_char bin
          (Char.chr
             (Int32.to_int
                (Int32.logand
                   (Int32.shift_right_logical bits (8 * i)) 0xffl)))
      done in
    let add_u32 v =
      for i = 0 to 3 do
        Buffer.add_char bin (Char.chr ((v lsr (8 * i)) land 0xff))
      done in
    Array.iter
      (fun (x, y, z) ->
         let (cx, cy, cz) = (x, -.z, y) in
         List.iter
           (fun (_, corners) ->
              List.iter
                (fun (dx, dy, dz) ->
                   let px = cx +. h *. dx
                   and py = cy +. h *. dy
                   and pz = cz +. h *. dz in
                   add_f32 px; add_f32 pz; add_f32 (-.py))
                corners)
           faces)
      vs;
    let pos_len = Buffer.length bin in
    Array.iter
      (fun _ ->
         List.iter
           (fun ((nx, ny, nz), corners) ->
              List.iter
                (fun _ -> add_f32 nx; add_f32 nz; add_f32 (-.ny))
                corners)
           faces)
      vs;
    let norm_len = Buffer.length bin - pos_len in
    for cube = 0 to nc - 1 do
      for face = 0 to 5 do
        let b = cube * 24 + face * 4 in
        List.iter add_u32 [ b; b + 1; b + 2; b; b + 2; b + 3 ]
      done
    done;
    let idx_len = Buffer.length bin - pos_len - norm_len in
    while Buffer.length bin mod 4 <> 0 do
      Buffer.add_char bin '\000'
    done;
    let bin_len = Buffer.length bin in
    let json =
      Printf.sprintf
        "{\"asset\":{\"version\":\"2.0\",\"generator\":\"humanoc occlusion gen\"},\
         \"scene\":0,\"scenes\":[{\"nodes\":[0]}],\
         \"nodes\":[{\"name\":\"small_cubes\",\"mesh\":0}],\
         \"meshes\":[{\"name\":\"small_cubes\",\"primitives\":[{\"attributes\":\
         {\"POSITION\":0,\"NORMAL\":1},\"indices\":2,\"material\":0}]}],\
         \"materials\":[{\"name\":\"default\",\"pbrMetallicRoughness\":\
         {\"baseColorFactor\":[0.8,0.8,0.8,1],\"metallicFactor\":0,\
         \"roughnessFactor\":0.5}}],\
         \"accessors\":[\
         {\"bufferView\":0,\"componentType\":5126,\"count\":%d,\"type\":\"VEC3\",\
         \"min\":[-3.05,-3.05,-3.05],\"max\":[3.05,3.05,3.05]},\
         {\"bufferView\":1,\"componentType\":5126,\"count\":%d,\"type\":\"VEC3\"},\
         {\"bufferView\":2,\"componentType\":5125,\"count\":%d,\"type\":\"SCALAR\"}],\
         \"bufferViews\":[\
         {\"buffer\":0,\"byteOffset\":0,\"byteLength\":%d,\"target\":34962},\
         {\"buffer\":0,\"byteOffset\":%d,\"byteLength\":%d,\"target\":34962},\
         {\"buffer\":0,\"byteOffset\":%d,\"byteLength\":%d,\"target\":34963}],\
         \"buffers\":[{\"byteLength\":%d}]}"
        nv nv ni pos_len pos_len norm_len
        (pos_len + norm_len) idx_len bin_len in
    let json_buf = Buffer.create (String.length json + 4) in
    Buffer.add_string json_buf json;
    while Buffer.length json_buf mod 4 <> 0 do
      Buffer.add_char json_buf ' '
    done;
    let total = 12 + 8 + Buffer.length json_buf + 8 + bin_len in
    let oc = open_out_bin path in
    let out = Buffer.create total in
    Buffer.add_string out "glTF";
    let add_u32_out v =
      for i = 0 to 3 do
        Buffer.add_char out (Char.chr ((v lsr (8 * i)) land 0xff))
      done in
    add_u32_out 2;
    add_u32_out total;
    add_u32_out (Buffer.length json_buf);
    Buffer.add_string out "JSON";
    Buffer.add_buffer out json_buf;
    add_u32_out bin_len;
    Buffer.add_string out "BIN\000";
    Buffer.add_buffer out bin;
    output_string oc (Buffer.contents out);
    close_out oc);
  parts := "components=small_cubes:10242\n" :: !parts;
  parts := "transform=large_cube;rot=18,24,12\n" :: !parts;
  parts := "texture=large_cube;file=icon.png;tscale=1;uv=true\n" :: !parts;
  (* backdrop sphere, matte dark (see header) *)
  let oc = open_out (dir ^ "/occlusion_culling.humanoc") in
  output_string oc (String.sub header 1 (String.length header - 1));
  List.iter (output_string oc) (List.rev !parts);
  close_out oc;
  Printf.printf "occlusion_culling: 2 parts (%d small cubes, declared components) + .humanoc written\n"
    (Array.length vs)
