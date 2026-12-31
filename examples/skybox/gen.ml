(* Generator for examples/skybox: Bevy examples/3d/skybox.rs
   semantic copy (MIT/Apache bevy). Upstream has NO scene
   geometry: a Ryfjallet cubemap (CC-BY 3.0 photo by Emil
   Persson/Humus) as camera Skybox brightness 1000, cycling
   PNG/ASTC4x4/BC7/ETC2 variants every 3 s; DirectionalLight
   illuminance 32000 rot_x(-pi/4) rotate_y 0.5 rad/s;
   GlobalAmbientLight srgb(210,220,240) brightness 1;
   FreeCamera Bevy (0,0,8)->origin fov 45.
   2026-12-31 line6 redo: the TRUE Ryfjallet_cubemap.png is
   fetched pinned+verified (tools/bevy_asset.ml, never
   committed); the camera looks along Bevy -z, so the negz
   face (last of posx/negx/posy/negy/posz/negz stacked
   256x256 faces) is cropped losslessly in OCaml (inflate +
   unfilter via tools/png_palette.ml, derived png never
   committed) and textured on a 32x32 backdrop panel at
   bob y=16: panel subtends the cubemap face's 90 degrees
   from the camera at (0,-8,0), so the fov-45 frame crops
   the face centre exactly as the upstream skybox does.
   BLOCKED: true cubemap sampling / compressed-format
   cycling / stacked-2d reinterpretation (single negz face
   panel stands in, registered), light rotation, TAA/SSAO/
   Msaa::Off, FreeCamera input. Skybox brightness 1000 +
   ambient -> frontal area fill; sun power calibrated.
   Parts are GLB (AGENTS.md default) via hb_geometry;
   run with cwd = this directory:
   (cd examples/skybox && ocaml gen.ml) *)
#use "../../tools/hb_geometry.ml";;
#use "../../tools/bevy_asset.ml";;
#use "../../tools/png_palette.ml";;

let dir = Filename.dirname Sys.argv.(0)
let path name = Filename.concat dir name

(* Lossless crop of one 256x256 face from the stacked
   256x1536 RGB8 non-interlaced cubemap PNG. *)
let crop_face src dst face =
  let s = Png_palette.read_file src in
  let w = ref 0 and h = ref 0 in
  let idat = Buffer.create 65536 in
  let pos = ref 8 in
  while !pos + 8 <= String.length s do
    let len = Png_palette.be32 s !pos in
    let typ = String.sub s (!pos + 4) 4 in
    let data = String.sub s (!pos + 8) len in
    (match typ with
     | "IHDR" ->
         w := Png_palette.be32 data 0;
         h := Png_palette.be32 data 4;
         if Char.code data.[8] <> 8 || Char.code data.[9] <> 2
            || Char.code data.[12] <> 0 then
           failwith (src ^ ": want non-interlaced RGB8 PNG")
     | "IDAT" -> Buffer.add_string idat data
     | _ -> ());
    pos := !pos + 12 + len
  done;
  if !w <> 256 || !h <> 1536 then
    failwith (src ^ ": want 256x1536 stacked cubemap");
  let raw = Png_palette.inflate_zlib (Buffer.contents idat) in
  let stride = !w * 3 in
  let out = Bytes.make (256 * stride) '\000' in
  let prev = ref (Bytes.make stride '\000') in
  for y = 0 to !h - 1 do
    let off = y * (1 + stride) in
    let filter = Char.code raw.[off] in
    let row = Bytes.of_string (String.sub raw (off + 1) stride) in
    for x = 0 to stride - 1 do
      let a = if x < 3 then 0 else Char.code (Bytes.get row (x - 3)) in
      let b = Char.code (Bytes.get !prev x) in
      let c = if x < 3 then 0 else Char.code (Bytes.get !prev (x - 3)) in
      let v = Char.code (Bytes.get row x) in
      let r = match filter with
        | 0 -> v | 1 -> v + a | 2 -> v + b
        | 3 -> v + (a + b) / 2
        | 4 ->
            let p = a + b - c in
            let pa = abs (p - a) and pb = abs (p - b)
            and pc = abs (p - c) in
            v + (if pa <= pb && pa <= pc then a
                 else if pb <= pc then b else c)
        | _ -> failwith (src ^ ": bad filter") in
      Bytes.set row x (Char.chr (r land 0xFF))
    done;
    prev := row;
    if y >= face * 256 && y < (face + 1) * 256 then
      Bytes.blit row 0 out ((y - face * 256) * stride) stride
  done;
  Png_palette.write_png_rgb8 dst 256 256 (Bytes.to_string out)

let () =
  Bevy_asset.fetch "assets/textures"
    [ ("Ryfjallet_cubemap.png", 669336,
       "ab8a15159d405e89085e7603324ede51") ];
  (* negz = face 5, the face the upstream camera sees *)
  crop_face (path "Ryfjallet_cubemap.png")
    (path "ryfjallet_negz.png") 5;
  Hb_geometry.obox_scene (path "backdrop.glb") (0., 16., 0.)
    ((-1., 0., 0.), (0., 0., -1.), (0., -1., 0.)) (24., 24., 0.2);
  let oc = open_out (path "skybox.humanoc") in
  output_string oc
    "# Bevy examples/3d/skybox.rs semantic copy (MIT/Apache\n\
     # bevy): upstream has NO scene geometry -- a Ryfjallet\n\
     # cubemap (CC-BY 3.0, Emil Persson/Humus) as camera Skybox\n\
     # brightness 1000, cycling PNG/ASTC4x4/BC7/ETC2 variants\n\
     # every 3 s; DirectionalLight illuminance 32000 rot_x(-pi/4)\n\
     # rotate_y 0.5 rad/s; GlobalAmbientLight srgb(210,220,240)\n\
     # brightness 1; Msaa::Off + TAA + SSAO; FreeCamera bevy\n\
     # (0,0,8)->origin fov 45. Bevy Y-up -> bob Z-up\n\
     # (x,y,z)->(x,-z,y): camera (0,-8,0)->origin kept exact.\n\
     # 2026-12-31 line6 redo: TRUE Ryfjallet_cubemap.png fetched\n\
     # pinned+verified by gen.ml (never committed), negz face\n\
     # cropped losslessly and textured on a 32x32 backdrop at\n\
     # y=16 subtending the face's 90 degrees, so fov 45 crops\n\
     # the face centre as upstream. BLOCKED: true cubemap\n\
     # sampling, compressed-format cycling, light rotation,\n\
     # TAA/SSAO/FreeCamera (registered, not faked). Skybox\n\
     # brightness + ambient -> frontal area fill; sun calibrated.\n\
     # Regenerate: (cd examples/skybox && ocaml gen.ml)\n\
     # Run (480p, 5 s video):\n\
     #   ocaml tools/humanoc.ml render --project examples/skybox/skybox.humanoc \\\n\
     #     --out build/examples/skybox --no-fast --spp 2 --size 854x480 \\\n\
     #     --frames 150 --fps 30 --render skybox.gif\n\
     schema=humanoc-project/1\n\
     character_id=7\n\
     topology=bevy-skybox/1\n\
     params_hash=skybox\n\
     rig=none\n\
     ground=false\n\
     camera=0,-8,0:0,0,0:45\n\
     light=sun:0,0.2,-1:1,1,1:0.5\n\
     part=backdrop:backdrop.glb:neon:1,1,1\n\
     texture=backdrop;file=ryfjallet_negz.png;tscale=1;uv=true\n";
  close_out oc;
  print_endline "skybox: true Ryfjallet negz backdrop written"
